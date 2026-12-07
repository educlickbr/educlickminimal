-- ============================================================
-- RPCs administrativas do gateway comercial
-- Data: 2026-12-03
--
-- Escopo: substituir o acesso direto dos BFFs autenticados à tabela
-- com_config_gateway por helpers INVOKER. A sessão e a entidade são
-- validadas no BFF; a identidade de auditoria é derivada de auth.uid()
-- dentro da RPC. Nenhuma instrução foi aplicada remotamente.
--
-- A policy existente de com_config_gateway permanece responsável por
-- autorizar admin/aca_* nas entidades presentes nos claims. Não revogamos
-- privilégios compartilhados nem alteramos a tabela, pois CRM e financeiro
-- usam o mesmo banco e seus callers ainda precisam ser inventariados.
-- ============================================================

-- ============================================================
-- RPC: com_get_config_gateway_admin
-- Leitura autenticada da configuração completa da entidade ativa.
-- SECURITY INVOKER mantém RLS/policies do chamador.
-- ============================================================
CREATE OR REPLACE FUNCTION public.com_get_config_gateway_admin(
    p_id_entidade uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_data jsonb;
BEGIN
    SELECT to_jsonb(cg)
    INTO v_data
    FROM public.com_config_gateway AS cg
    WHERE cg.id_entidade = p_id_entidade;

    RETURN jsonb_build_object(
        'success', true,
        'data', v_data
    );
END;
$$;

REVOKE ALL ON FUNCTION public.com_get_config_gateway_admin(uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.com_get_config_gateway_admin(uuid)
    TO authenticated;

COMMENT ON FUNCTION public.com_get_config_gateway_admin(uuid) IS
    'Leitura administrativa autenticada de com_config_gateway; SECURITY INVOKER, search_path fixo e RLS preservado.';

-- ============================================================
-- RPC: com_upsert_config_gateway_admin
-- Cria/atualiza somente a configuração Stripe da entidade autorizada.
-- p_id_entidade é uma asserção já validada pelo BFF; a policy/RLS continua
-- sendo a autorização final. criado_por/modificado_por nunca vêm do cliente.
-- ============================================================
CREATE OR REPLACE FUNCTION public.com_upsert_config_gateway_admin(
    p_id_entidade uuid,
    p_is_sandbox boolean DEFAULT true,
    p_stripe_account_id text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user_expandido_id uuid;
    v_data jsonb;
BEGIN
    SELECT ue.id
    INTO v_user_expandido_id
    FROM public.user_expandido AS ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;

    IF v_user_expandido_id IS NULL THEN
        RAISE EXCEPTION 'Identidade user_expandido não encontrada para esta sessão';
    END IF;

    INSERT INTO public.com_config_gateway (
        id_entidade,
        gateway_name,
        is_sandbox,
        stripe_account_id,
        criado_por,
        modificado_por,
        criado_em,
        modificado_em
    )
    VALUES (
        p_id_entidade,
        'stripe',
        COALESCE(p_is_sandbox, true),
        NULLIF(BTRIM(p_stripe_account_id), ''),
        v_user_expandido_id,
        v_user_expandido_id,
        NOW(),
        NOW()
    )
    ON CONFLICT (id_entidade) DO UPDATE
    SET gateway_name = 'stripe',
        is_sandbox = COALESCE(EXCLUDED.is_sandbox, true),
        stripe_account_id = EXCLUDED.stripe_account_id,
        modificado_por = v_user_expandido_id,
        modificado_em = NOW();

    SELECT to_jsonb(cg)
    INTO v_data
    FROM public.com_config_gateway AS cg
    WHERE cg.id_entidade = p_id_entidade;

    IF v_data IS NULL THEN
        RAISE EXCEPTION 'Configuração de gateway não autorizada para esta entidade';
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'data', v_data
    );
END;
$$;

REVOKE ALL ON FUNCTION public.com_upsert_config_gateway_admin(uuid, boolean, text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.com_upsert_config_gateway_admin(uuid, boolean, text)
    TO authenticated;

COMMENT ON FUNCTION public.com_upsert_config_gateway_admin(uuid, boolean, text) IS
    'Upsert administrativo autenticado da configuração Stripe; deriva user_expandido por auth.uid(), usa SECURITY INVOKER e preserva RLS.';
