-- ============================================================
-- Docentes — fechar ACLs administrativas e onboarding
-- Data: 2026-12-03
--
-- Escopo:
--   * aca_get_docentes passa a INVOKER;
--   * RPCs administrativas deixam de aceitar anon/service_role;
--   * funções públicas de onboarding/proposta mantêm apenas o acesso
--     público estritamente necessário, sem service_role;
--   * cadastro completo continua DEFINER somente porque atravessa várias
--     tabelas com RLS incompatíveis entre si, mas valida sessão, papel e
--     entidade antes de qualquer escrita.
--
-- Nenhuma assinatura, tabela, policy ou retorno é removido.
-- ============================================================

-- ============================================================
-- Listagem administrativa: RLS deve ser a autoridade de leitura
-- ============================================================
ALTER FUNCTION public.aca_get_docentes(uuid, text, integer, integer)
    SECURITY INVOKER;
ALTER FUNCTION public.aca_get_docentes(uuid, text, integer, integer)
    SET search_path = public, pg_temp;

REVOKE ALL ON FUNCTION public.aca_get_docentes(uuid, text, integer, integer)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_docentes(uuid, text, integer, integer)
    TO authenticated;

-- ============================================================
-- Cadastro completo: exceção DEFINER limitada e autorizada
-- ============================================================
-- A operação cria/atualiza user_expandido, respostas, docente, relação de
-- entidade e papel. A RLS atual permite a sequência completa somente para
-- admin; membros aca_* precisam da operação transacional controlada. Por isso
-- a função permanece DEFINER, mas com guarda explícita de sessão, papel e
-- entidade e sem qualquer grant para anon/service_role.
CREATE OR REPLACE FUNCTION public.aca_criar_docente_completo(
    p_id_entidade uuid,
    p_nome text,
    p_email text,
    p_respostas jsonb DEFAULT '{}'::jsonb,
    p_valor_hora_aula integer DEFAULT NULL,
    p_criado_por uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_expandido_id UUID;
    v_docente_id UUID;
    v_pergunta_id UUID;
    v_resposta TEXT;
    v_papel_docente_id UUID;
    v_auth_user_id UUID;
    v_papel TEXT := COALESCE(auth.jwt() ->> 'papel', '');
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Usuário não autenticado.');
    END IF;

    IF v_papel <> 'admin'
       AND NOT (
           v_papel LIKE 'aca_%'
           AND EXISTS (
               SELECT 1
               FROM jsonb_array_elements_text(
                   COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)
               ) entidade(entidade_id)
               WHERE entidade.entidade_id = p_id_entidade::text
           )
       ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Sem permissão para esta entidade.');
    END IF;

    SELECT id, id_user INTO v_user_expandido_id, v_auth_user_id
    FROM public.user_expandido
    WHERE email = p_email
    LIMIT 1;

    IF v_user_expandido_id IS NULL THEN
        INSERT INTO public.user_expandido (nome_completo, email)
        VALUES (p_nome, p_email)
        RETURNING id INTO v_user_expandido_id;
    ELSE
        UPDATE public.user_expandido
        SET nome_completo = p_nome
        WHERE id = v_user_expandido_id;
    END IF;

    FOR v_pergunta_id, v_resposta IN
        SELECT key::UUID, value::TEXT
        FROM jsonb_each_text(p_respostas)
    LOOP
        INSERT INTO public.aca_resposta_form (
            id_entidade, id_user_expandido, id_pergunta,
            resposta, criado_por, modificado_por, modificado_em
        )
        VALUES (
            p_id_entidade, v_user_expandido_id, v_pergunta_id,
            v_resposta, p_criado_por, p_criado_por, NOW()
        )
        ON CONFLICT (id_user_expandido, id_pergunta) DO UPDATE SET
            resposta = EXCLUDED.resposta,
            modificado_por = p_criado_por,
            modificado_em = NOW();
    END LOOP;

    INSERT INTO public.aca_docente (id_entidade, id_user_expandido, ativo, valor_hora_aula, criado_por)
    VALUES (p_id_entidade, v_user_expandido_id, true, p_valor_hora_aula, p_criado_por)
    ON CONFLICT (id_entidade, id_user_expandido) DO UPDATE SET
        ativo = true,
        valor_hora_aula = COALESCE(p_valor_hora_aula, aca_docente.valor_hora_aula),
        modificado_por = p_criado_por,
        modificado_em = NOW()
    RETURNING id INTO v_docente_id;

    INSERT INTO public.user_entidade_user (id_entidade, id_user)
    VALUES (p_id_entidade, v_user_expandido_id)
    ON CONFLICT DO NOTHING;

    IF v_auth_user_id IS NOT NULL THEN
        SELECT id INTO v_papel_docente_id
        FROM public.user_papeis
        WHERE nome = 'aca_docente';

        IF v_papel_docente_id IS NOT NULL THEN
            INSERT INTO public.user_papeis_auth (id_user, id_papel)
            VALUES (v_auth_user_id, v_papel_docente_id)
            ON CONFLICT DO NOTHING;
        END IF;
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'id_user_expandido', v_user_expandido_id,
        'id_docente', v_docente_id
    );
END;
$$;

CREATE OR REPLACE FUNCTION public.aca_criar_docente_completo(
    p_id_entidade uuid,
    p_nome text,
    p_email text,
    p_respostas jsonb,
    p_criado_por uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_expandido_id UUID;
    v_docente_id UUID;
    v_pergunta_id UUID;
    v_resposta TEXT;
    v_papel TEXT := COALESCE(auth.jwt() ->> 'papel', '');
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Usuário não autenticado.');
    END IF;

    IF v_papel <> 'admin'
       AND NOT (
           v_papel LIKE 'aca_%'
           AND EXISTS (
               SELECT 1
               FROM jsonb_array_elements_text(
                   COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)
               ) entidade(entidade_id)
               WHERE entidade.entidade_id = p_id_entidade::text
           )
       ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Sem permissão para esta entidade.');
    END IF;

    SELECT id INTO v_user_expandido_id
    FROM public.user_expandido
    WHERE email = p_email
    LIMIT 1;

    IF v_user_expandido_id IS NULL THEN
        INSERT INTO public.user_expandido (nome_completo, email)
        VALUES (p_nome, p_email)
        RETURNING id INTO v_user_expandido_id;
    ELSE
        UPDATE public.user_expandido
        SET nome_completo = p_nome
        WHERE id = v_user_expandido_id;
    END IF;

    FOR v_pergunta_id, v_resposta IN
        SELECT key::UUID, value::TEXT
        FROM jsonb_each_text(p_respostas)
    LOOP
        INSERT INTO public.aca_resposta_form (
            id_entidade, id_user_expandido, id_pergunta,
            resposta, criado_por, modificado_por, modificado_em
        )
        VALUES (
            p_id_entidade, v_user_expandido_id, v_pergunta_id,
            v_resposta, p_criado_por, p_criado_por, NOW()
        )
        ON CONFLICT (id_user_expandido, id_pergunta) DO UPDATE SET
            resposta = EXCLUDED.resposta,
            modificado_por = p_criado_por,
            modificado_em = NOW();
    END LOOP;

    INSERT INTO public.aca_docente (id_entidade, id_user_expandido, ativo, criado_por)
    VALUES (p_id_entidade, v_user_expandido_id, true, p_criado_por)
    ON CONFLICT (id_entidade, id_user_expandido) DO UPDATE SET
        ativo = true,
        modificado_por = p_criado_por,
        modificado_em = NOW()
    RETURNING id INTO v_docente_id;

    RETURN jsonb_build_object(
        'success', true,
        'id_user_expandido', v_user_expandido_id,
        'id_docente', v_docente_id
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_criar_docente_completo(uuid, text, text, jsonb, integer, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_criar_docente_completo(uuid, text, text, jsonb, integer, uuid)
    TO authenticated;
REVOKE ALL ON FUNCTION public.aca_criar_docente_completo(uuid, text, text, jsonb, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_criar_docente_completo(uuid, text, text, jsonb, uuid)
    TO authenticated;

-- Código só é gerado pelo painel autenticado.
ALTER FUNCTION public.aca_gerar_codigo_verificacao(uuid, integer)
    SET search_path = public, pg_temp;
REVOKE ALL ON FUNCTION public.aca_gerar_codigo_verificacao(uuid, integer)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_gerar_codigo_verificacao(uuid, integer)
    TO authenticated;

-- Verificação é pública por fazer parte do onboarding do convidado.
ALTER FUNCTION public.aca_verificar_codigo(uuid, text)
    SET search_path = public, pg_temp;
REVOKE ALL ON FUNCTION public.aca_verificar_codigo(uuid, text)
    FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.aca_verificar_codigo(uuid, text)
    TO anon, authenticated;

-- Envio público de currículo permanece isolado e mínimo.
ALTER FUNCTION public.aca_inserir_proposta_publica(uuid, text, text, text, text, uuid, uuid)
    SET search_path = public, pg_temp;
REVOKE ALL ON FUNCTION public.aca_inserir_proposta_publica(uuid, text, text, text, text, uuid, uuid)
    FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.aca_inserir_proposta_publica(uuid, text, text, text, text, uuid, uuid)
    TO anon, authenticated;
