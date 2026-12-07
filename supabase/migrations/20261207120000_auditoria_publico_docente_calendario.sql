-- Auditoria do lote público: cadastro docente, trabalhe conosco e calendários.
--
-- Mantemos as assinaturas existentes das RPCs. O cadastro docente continua
-- DEFINER porque é um onboarding pré-RLS por convite; as RPCs de calendário e
-- de currículo continuam públicas apenas no que é necessário ao fluxo.

CREATE OR REPLACE FUNCTION public.aca_completar_cadastro_docente(
    p_token uuid,
    p_nome text,
    p_respostas jsonb DEFAULT '{}'::jsonb,
    p_id_user_expandido uuid DEFAULT NULL::uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_auth_id uuid := auth.uid();
    v_convite record;
    v_user_expandido_id uuid;
    v_user_auth_id uuid;
    v_docente_id uuid;
    v_papel_docente_id uuid;
    v_pergunta_id uuid;
    v_resposta text;
BEGIN
    IF v_auth_id IS NULL THEN
        RAISE EXCEPTION 'Autenticação necessária';
    END IF;

    -- O quarto argumento é legado e não é uma autoridade de identidade.
    IF p_id_user_expandido IS NOT NULL AND p_id_user_expandido <> v_auth_id THEN
        RAISE EXCEPTION 'Identidade do cadastro não corresponde à sessão';
    END IF;

    SELECT * INTO v_convite
    FROM public.aca_docente_convite
    WHERE token = p_token
      AND usado = false
    FOR UPDATE;

    IF v_convite.id IS NULL THEN
        RAISE EXCEPTION 'Link inválido ou já utilizado';
    END IF;

    IF v_convite.email IS NULL
       OR lower(v_convite.email) <> lower(coalesce(auth.jwt() ->> 'email', '')) THEN
        RAISE EXCEPTION 'O email da sessão não corresponde ao convite';
    END IF;

    -- A conta autenticada é vinculada ao usuário expandido; nunca aceitamos
    -- um UUID arbitrário enviado pelo navegador para ocupar este vínculo.
    SELECT id, id_user
      INTO v_user_expandido_id, v_user_auth_id
    FROM public.user_expandido
    WHERE id_user = v_auth_id
       OR lower(email) = lower(v_convite.email)
    ORDER BY (id_user = v_auth_id) DESC
    LIMIT 1
    FOR UPDATE;

    IF v_user_expandido_id IS NOT NULL AND v_user_auth_id IS NOT NULL
       AND v_user_auth_id <> v_auth_id THEN
        RAISE EXCEPTION 'O email do convite já está vinculado a outra conta';
    END IF;

    IF v_user_expandido_id IS NULL THEN
        INSERT INTO public.user_expandido (id_user, nome_completo, email)
        VALUES (v_auth_id, p_nome, lower(v_convite.email))
        RETURNING id INTO v_user_expandido_id;
    ELSE
        UPDATE public.user_expandido
        SET id_user = v_auth_id,
            nome_completo = coalesce(nullif(trim(p_nome), ''), nome_completo),
            email = lower(v_convite.email)
        WHERE id = v_user_expandido_id;
    END IF;

    FOR v_pergunta_id, v_resposta IN
        SELECT key::uuid, value::text
        FROM jsonb_each_text(coalesce(p_respostas, '{}'::jsonb))
    LOOP
        INSERT INTO public.aca_resposta_form (
            id_entidade, id_user_expandido, id_pergunta, resposta,
            criado_em, modificado_em
        )
        VALUES (
            v_convite.id_entidade, v_user_expandido_id, v_pergunta_id,
            v_resposta, now(), now()
        )
        ON CONFLICT (id_user_expandido, id_pergunta) DO UPDATE
        SET resposta = excluded.resposta,
            modificado_em = now();
    END LOOP;

    INSERT INTO public.aca_docente (id_entidade, id_user_expandido, ativo)
    VALUES (v_convite.id_entidade, v_user_expandido_id, true)
    ON CONFLICT (id_entidade, id_user_expandido) DO UPDATE
    SET ativo = true,
        modificado_em = now()
    RETURNING id INTO v_docente_id;

    INSERT INTO public.user_entidade_user (id_entidade, id_user)
    VALUES (v_convite.id_entidade, v_user_expandido_id)
    ON CONFLICT DO NOTHING;

    SELECT id INTO v_papel_docente_id
    FROM public.user_papeis
    WHERE nome = 'aca_docente'
    LIMIT 1;

    IF v_papel_docente_id IS NOT NULL THEN
        INSERT INTO public.user_papeis_auth (id_user, id_papel)
        VALUES (v_auth_id, v_papel_docente_id)
        ON CONFLICT DO NOTHING;
    END IF;

    UPDATE public.aca_docente_convite
    SET usado = true
    WHERE id = v_convite.id;

    RETURN jsonb_build_object(
        'success', true,
        'id_user_expandido', v_user_expandido_id,
        'id_docente', v_docente_id
    );
END;
$function$;

CREATE OR REPLACE FUNCTION public.aca_inserir_proposta_publica(
    p_id_entidade uuid,
    p_nome text,
    p_email text,
    p_telefone text DEFAULT NULL::text,
    p_minibio text DEFAULT NULL::text,
    p_id_curriculo uuid DEFAULT NULL::uuid,
    p_id_edital uuid DEFAULT NULL::uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_id uuid;
BEGIN
    IF p_id_entidade IS NULL
       OR NOT EXISTS (SELECT 1 FROM public.user_entidades WHERE id = p_id_entidade) THEN
        RAISE EXCEPTION 'Entidade inválida';
    END IF;

    IF nullif(trim(p_nome), '') IS NULL
       OR nullif(trim(p_email), '') IS NULL THEN
        RAISE EXCEPTION 'Nome e email são obrigatórios';
    END IF;

    IF p_id_edital IS NOT NULL AND NOT EXISTS (
        SELECT 1
        FROM public.aca_edital_docente e
        WHERE e.id = p_id_edital
          AND e.id_entidade = p_id_entidade
          AND e.status = 'ativo'
          AND e.data_fim >= current_date
    ) THEN
        RAISE EXCEPTION 'Edital inválido ou encerrado';
    END IF;

    IF p_id_curriculo IS NOT NULL AND NOT EXISTS (
        SELECT 1
        FROM public.global_arquivos a
        WHERE a.id = p_id_curriculo
          AND a.id_entidade = p_id_entidade
          AND a.escopo = 'curriculos_publicos'
    ) THEN
        RAISE EXCEPTION 'Currículo inválido para a entidade';
    END IF;

    INSERT INTO public.aca_docente_proposta (
        id_entidade, nome, telefone, email, minibio, id_curriculo, id_edital
    )
    VALUES (
        p_id_entidade, trim(p_nome), nullif(trim(p_telefone), ''),
        lower(trim(p_email)), p_minibio, p_id_curriculo, p_id_edital
    )
    RETURNING id INTO v_id;

    RETURN jsonb_build_object('success', true, 'id', v_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.aca_registrar_arquivo_publico(
    p_id_entidade uuid,
    p_path text,
    p_tamanho_bytes bigint,
    p_mimetype text,
    p_nome_original text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_id uuid;
BEGIN
    IF p_id_entidade IS NULL
       OR NOT EXISTS (SELECT 1 FROM public.user_entidades WHERE id = p_id_entidade) THEN
        RAISE EXCEPTION 'Entidade inválida';
    END IF;

    IF nullif(trim(p_path), '') IS NULL
       OR p_tamanho_bytes IS NULL OR p_tamanho_bytes < 1
       OR p_tamanho_bytes > 10 * 1024 * 1024
       OR p_mimetype NOT IN (
           'application/pdf',
           'application/msword',
           'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
       ) THEN
        RAISE EXCEPTION 'Arquivo de currículo inválido';
    END IF;

    INSERT INTO public.global_arquivos (
        path, tamanho_bytes, mimetype, nome_original, escopo, id_entidade
    )
    VALUES (
        p_path, p_tamanho_bytes, p_mimetype, p_nome_original,
        'curriculos_publicos', p_id_entidade
    )
    RETURNING id INTO v_id;

    RETURN v_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.aca_get_minhas_inscricoes_publicas()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_user_expandido_id uuid;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Autenticação necessária';
    END IF;

    SELECT id INTO v_user_expandido_id
    FROM public.user_expandido
    WHERE id_user = auth.uid()
    LIMIT 1;

    IF v_user_expandido_id IS NULL THEN
        RETURN jsonb_build_object('success', true, 'ids', '[]'::jsonb, 'inscricoes', '{}'::jsonb);
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'ids', coalesce((
            SELECT jsonb_agg(i.id_edital ORDER BY i.criado_em DESC)
            FROM public.aca_edital_docente_inscricao i
            WHERE i.id_candidato = v_user_expandido_id
        ), '[]'::jsonb),
        'inscricoes', coalesce((
            SELECT jsonb_object_agg(i.id_edital::text, i.criado_em)
            FROM public.aca_edital_docente_inscricao i
            WHERE i.id_candidato = v_user_expandido_id
        ), '{}'::jsonb)
    );
END;
$function$;

CREATE OR REPLACE FUNCTION public.aca_get_calendario_docente_publico(p_id_docente uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_result jsonb;
BEGIN
    SELECT jsonb_build_object(
        'success', true,
        'docente', (
            SELECT jsonb_build_object('id', d.id, 'nome', u.nome_completo)
            FROM public.aca_docente d
            JOIN public.user_expandido u ON u.id = d.id_user_expandido
            WHERE d.id = p_id_docente
        ),
        'aulas', coalesce((
            SELECT jsonb_agg(jsonb_build_object(
                'id', c.id,
                'data', to_char(c.dt_hora_ini AT TIME ZONE 'UTC', 'YYYY-MM-DD'),
                'hora_ini', to_char(c.dt_hora_ini AT TIME ZONE 'UTC', 'HH24:MI'),
                'hora_fim', to_char(c.dt_hora_fim AT TIME ZONE 'UTC', 'HH24:MI'),
                'ciclo', ci.descricao,
                'componente', comp.nome_componente,
                'sub_turma', c.sub_turma,
                'status', c.status
            ) ORDER BY c.dt_hora_ini)
            FROM public.aca_calendario c
            LEFT JOIN public.aca_ciclo ci ON ci.id = c.id_ciclo
            LEFT JOIN public.aca_componente comp ON comp.id = c.id_componente
            WHERE c.id_docente_override = p_id_docente
               OR c.id_ciclo IN (
                   SELECT id_ciclo
                   FROM public.aca_docente_modulo_componente_ciclo
                   WHERE id_docente = p_id_docente
               )
        ), '[]'::jsonb)
    ) INTO v_result;

    RETURN v_result;
END;
$function$;

-- Os três calendários públicos e o catálogo público não são consumidores de
-- service_role. O currículo é uma exceção pública controlada: não exige login.
REVOKE EXECUTE ON FUNCTION public.aca_completar_cadastro_docente(uuid, text, jsonb, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_completar_cadastro_docente(uuid, text, jsonb, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_inserir_proposta_publica(uuid, text, text, text, text, uuid, uuid) FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.aca_inserir_proposta_publica(uuid, text, text, text, text, uuid, uuid) TO anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_registrar_arquivo_publico(uuid, text, bigint, text, text) FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.aca_registrar_arquivo_publico(uuid, text, bigint, text, text) TO anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_minhas_inscricoes_publicas() FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_minhas_inscricoes_publicas() TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_calendario_docente_publico(uuid) FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_calendario_docente_publico(uuid) TO anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_calendario_ciclo_publico(uuid) FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_calendario_ciclo_publico(uuid) TO anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_editais_publicos(uuid) FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_editais_publicos(uuid) TO anon, authenticated;
