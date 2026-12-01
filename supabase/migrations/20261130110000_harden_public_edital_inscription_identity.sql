-- ============================================================
-- Migration: 20261130110000 — hardening da inscrição pública em edital
-- ============================================================
-- A overload de seis argumentos é a entrada atualmente usada pelo BFF
-- /api/public/inscrever-edital. As overloads de três e cinco argumentos
-- permanecem intocadas para não quebrar callers externos desconhecidos.
--
-- SECURITY DEFINER é mantido somente porque a entrada anônima precisa
-- criar/relacionar user_expandido e gravar a inscrição sob RLS. A função
-- valida entidade, edital, período, perguntas e identidade do auditor;
-- não concede execução a service_role e não confia em p_criado_por.
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_inscrever_edital_publico(
    p_id_edital UUID,
    p_id_entidade UUID,
    p_nome TEXT,
    p_email TEXT,
    p_respostas JSONB DEFAULT '{}',
    p_criado_por UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_respostas JSONB := COALESCE(p_respostas, '{}'::JSONB);
    v_nome TEXT := btrim(COALESCE(p_nome, ''));
    v_email TEXT := lower(btrim(COALESCE(p_email, '')));
    v_auth_id UUID := auth.uid();
    v_auditor_id UUID;
    v_candidato_id UUID;
    v_inscricao_id UUID;
    v_pergunta_id UUID;
    v_resposta TEXT;
    v_cpf_pergunta_id UUID;
    v_cpf_value TEXT;
    v_cpf_existente UUID;
    v_candidato_count INTEGER;
    v_edital public.aca_edital_docente%ROWTYPE;
BEGIN
    IF p_id_edital IS NULL OR p_id_entidade IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Edital e entidade são obrigatórios.'
        );
    END IF;

    IF v_nome = '' OR v_email = '' THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Nome e email são obrigatórios.'
        );
    END IF;

    IF v_email !~* '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$' THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Email inválido.'
        );
    END IF;

    IF jsonb_typeof(v_respostas) IS DISTINCT FROM 'object' THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'As respostas devem ser um objeto JSON.'
        );
    END IF;

    -- A auditoria não é uma identidade de Auth. Para sessão autenticada,
    -- derive sempre user_expandido.id pela sessão; para anon, permaneça NULL.
    IF v_auth_id IS NULL THEN
        IF p_criado_por IS NOT NULL THEN
            RETURN jsonb_build_object(
                'success', false,
                'message', 'Uma inscrição anônima não pode informar criado_por.'
            );
        END IF;
        v_auditor_id := NULL;
    ELSE
        SELECT ue.id
        INTO v_auditor_id
        FROM public.user_expandido AS ue
        WHERE ue.id_user = v_auth_id
        LIMIT 1;

        IF v_auditor_id IS NULL THEN
            RETURN jsonb_build_object(
                'success', false,
                'message', 'A sessão autenticada não está vinculada a um usuário expandido.'
            );
        END IF;

        IF EXISTS (
            SELECT 1
            FROM public.user_expandido AS ue
            WHERE ue.id_user = v_auth_id
              AND ue.id <> v_auditor_id
        ) THEN
            RETURN jsonb_build_object(
                'success', false,
                'message', 'A sessão autenticada está vinculada a mais de um usuário expandido.'
            );
        END IF;

        IF p_criado_por IS NOT NULL AND p_criado_por <> v_auditor_id THEN
            RETURN jsonb_build_object(
                'success', false,
                'message', 'criado_por não corresponde ao usuário expandido da sessão.'
            );
        END IF;
    END IF;

    -- O edital precisa pertencer à entidade informada e estar aberto hoje.
    SELECT e.*
    INTO v_edital
    FROM public.aca_edital_docente AS e
    WHERE e.id = p_id_edital
      AND e.id_entidade = p_id_entidade
      AND e.status = 'ativo';

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Edital não encontrado para a entidade informada.'
        );
    END IF;

    IF CURRENT_DATE < v_edital.data_ini OR CURRENT_DATE > v_edital.data_fim THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'O período de inscrição deste edital está encerrado ou ainda não começou.'
        );
    END IF;

    -- Rejeita chaves de perguntas que não sejam UUID antes de fazer casts.
    IF EXISTS (
        SELECT 1
        FROM jsonb_object_keys(v_respostas) AS resposta(chave)
        WHERE resposta.chave NOT LIKE 'sys-%'
          AND resposta.chave !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    ) THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Existe uma pergunta inválida nas respostas.'
        );
    END IF;

    -- Aceita apenas perguntas configuradas para o formulário docente global
    -- da entidade, além das chaves sistêmicas sys-nome/sys-email.
    IF EXISTS (
        SELECT 1
        FROM jsonb_object_keys(v_respostas) AS resposta(chave)
        WHERE resposta.chave NOT LIKE 'sys-%'
          AND NOT EXISTS (
              SELECT 1
              FROM public.aca_form_config AS fc
              JOIN public.cmct_pergunta_form AS p
                ON p.id = fc.pergunta_id
              WHERE fc.id_entidade = p_id_entidade
                AND fc.tipo_proc::TEXT = 'seletivo'
                AND fc.tipo_cand::TEXT = 'docente'
                AND fc.escopo = 'global'
                AND fc.pergunta_id = resposta.chave::UUID
                AND (p.id_entidade = p_id_entidade OR p.global IS TRUE)
          )
    ) THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Uma ou mais perguntas não pertencem ao formulário deste edital.'
        );
    END IF;

    -- Validação de CPF preservada, agora limitada à pergunta da entidade ou
    -- global. A comparação mantém o contrato existente do formulário.
    SELECT p.id
    INTO v_cpf_pergunta_id
    FROM public.cmct_pergunta_form AS p
    WHERE p.nome_interno = 'cpf'
      AND (p.id_entidade = p_id_entidade OR p.global IS TRUE)
    ORDER BY p.global DESC, p.id
    LIMIT 1;

    IF v_cpf_pergunta_id IS NOT NULL THEN
        v_cpf_value := NULLIF(btrim(v_respostas ->> v_cpf_pergunta_id::TEXT), '');

        IF v_cpf_value IS NOT NULL THEN
            SELECT arf.id_user_expandido
            INTO v_cpf_existente
            FROM public.aca_resposta_form AS arf
            WHERE arf.id_pergunta = v_cpf_pergunta_id
              AND arf.resposta = v_cpf_value
            LIMIT 1;

            IF v_cpf_existente IS NOT NULL THEN
                RETURN jsonb_build_object(
                    'success', false,
                    'message', 'Este CPF já foi cadastrado em uma inscrição anterior.'
                );
            END IF;
        END IF;
    END IF;

    -- Resolve o candidato por email normalizado. Email duplicado não é
    -- escolhido arbitrariamente, pois user_expandido é a identidade de negócio.
    SELECT count(*)::INTEGER
    INTO v_candidato_count
    FROM public.user_expandido AS ue
    WHERE lower(btrim(ue.email)) = v_email;

    IF v_candidato_count > 1 THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'O email corresponde a mais de um usuário expandido.'
        );
    ELSIF v_candidato_count = 1 THEN
        SELECT ue.id
        INTO v_candidato_id
        FROM public.user_expandido AS ue
        WHERE lower(btrim(ue.email)) = v_email
        LIMIT 1;

        UPDATE public.user_expandido
        SET nome_completo = v_nome
        WHERE id = v_candidato_id;
    ELSE
        INSERT INTO public.user_expandido (nome_completo, email)
        VALUES (v_nome, v_email)
        RETURNING id INTO v_candidato_id;
    END IF;

    INSERT INTO public.user_entidade_user (id_entidade, id_user)
    VALUES (p_id_entidade, v_candidato_id)
    ON CONFLICT DO NOTHING;

    FOR v_pergunta_id, v_resposta IN
        SELECT resposta.chave::UUID, resposta.valor
        FROM jsonb_each_text(v_respostas) AS resposta(chave, valor)
        WHERE resposta.chave NOT LIKE 'sys-%'
    LOOP
        INSERT INTO public.aca_resposta_form (
            id_entidade,
            id_user_expandido,
            id_pergunta,
            resposta,
            criado_em
        )
        VALUES (
            p_id_entidade,
            v_candidato_id,
            v_pergunta_id,
            v_resposta,
            NOW()
        );
    END LOOP;

    INSERT INTO public.aca_edital_docente_inscricao
        (id_edital, id_candidato, status, criado_por)
    VALUES
        (p_id_edital, v_candidato_id, 'aguardando', v_auditor_id)
    RETURNING id INTO v_inscricao_id;

    RETURN jsonb_build_object(
        'success', true,
        'id_inscricao', v_inscricao_id,
        'id_user_expandido', v_candidato_id
    );
END;
$$;

COMMENT ON FUNCTION public.aca_inscrever_edital_publico(UUID, UUID, TEXT, TEXT, JSONB, UUID) IS
    'Inscrição pública de docente. SECURITY DEFINER é exceção controlada para o caminho anônimo; valida edital, entidade, período e perguntas, deriva criado_por de auth.uid() para user_expandido e nunca aceita auth.users.id como auditoria.';

-- Evidência para esta overload: o estado remoto observado concedia execução
-- ampla. A entrada pública continua disponível para anon/authenticated, mas
-- PUBLIC e service_role não recebem execução explícita. As outras overloads
-- não são tocadas nesta migration.
REVOKE ALL ON FUNCTION public.aca_inscrever_edital_publico(UUID, UUID, TEXT, TEXT, JSONB, UUID)
    FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.aca_inscrever_edital_publico(UUID, UUID, TEXT, TEXT, JSONB, UUID)
    TO anon, authenticated;
