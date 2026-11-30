-- ============================================================
-- Lote 1 — sessão autenticada versionada
-- Data: 2026-11-25
--
-- Cria/atualiza somente a nova RPC:
--   public.nxt_get_user_session_v2(uuid)
--
-- A v1 e as demais RPCs legadas não são tocadas. A v2 é um contrato
-- aditivo para o BFF, com identidade derivada de:
--   auth.uid() -> public.user_expandido.id_user
--                       -> public.user_expandido.id
--
-- Não consulta auth.users, não altera RLS/policies, não altera
-- user_expandido.id e não concede execução a anon/service_role.
-- Esta migration é draft local; antes de qualquer db push, uma consulta
-- read-only deve confirmar que a assinatura v2 está ausente ou corresponde
-- exatamente a este contrato.
-- ============================================================

CREATE OR REPLACE FUNCTION public.nxt_get_user_session_v2(
    p_auth_id pg_catalog.uuid
)
RETURNS pg_catalog.jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_auth_id           pg_catalog.uuid;
    v_user_data         pg_catalog.jsonb;
    v_entidades         pg_catalog.jsonb;
    v_user_expandido_id pg_catalog.uuid;
BEGIN
    v_auth_id := auth.uid();

    IF v_auth_id IS NULL
       OR p_auth_id IS NULL
       OR p_auth_id IS DISTINCT FROM v_auth_id THEN
        RETURN pg_catalog.jsonb_build_object(
            'success', false,
            'message', 'Não autorizado'
        );
    END IF;

    SELECT pg_catalog.jsonb_build_object(
        'id', ue.id,
        'id_user', ue.id_user,
        'email', ue.email,
        'nome_completo', ue.nome_completo,
        'criado_em', ue.criado_em
    ), ue.id
    INTO v_user_data, v_user_expandido_id
    FROM public.user_expandido AS ue
    WHERE ue.id_user = v_auth_id
    LIMIT 1;

    IF v_user_data IS NULL THEN
        RETURN pg_catalog.jsonb_build_object(
            'success', false,
            'message', 'Usuário não encontrado'
        );
    END IF;

    SELECT pg_catalog.jsonb_agg(
        pg_catalog.jsonb_build_object(
            'id', e.id,
            'nome_entidade', e.nome_entidade,
            'tipo', e.tipo,
            'url', e.url,
            'branding', pg_catalog.jsonb_build_object(
                'logo_aberto', e.logo_aberto,
                'logo_fechado', e.logo_fechado,
                'cor_principal', e.cor_principal,
                'cor_secundaria', e.cor_secundaria
            ),
            'produtos', (
                SELECT COALESCE(
                    pg_catalog.jsonb_agg(
                        pg_catalog.jsonb_build_object(
                            'id', p.id,
                            'nome', p.nome,
                            'slug', p.slug,
                            'url_acesso', ep.url_acesso,
                            'ativo', ep.ativo
                        )
                    ),
                    '[]'::pg_catalog.jsonb
                )
                FROM public.entidade_produto AS ep
                JOIN public.produto AS p ON p.id = ep.id_produto
                WHERE ep.id_entidade = e.id
                  AND ep.ativo = TRUE
            )
        )
    )
    INTO v_entidades
    FROM public.user_entidade_user AS ueu
    JOIN public.user_entidades AS e ON e.id = ueu.id_entidade
    WHERE ueu.id_user = v_user_expandido_id;

    RETURN pg_catalog.jsonb_build_object(
        'success', true,
        'usuario', v_user_data,
        'entidades', COALESCE(v_entidades, '[]'::pg_catalog.jsonb)
    );
END;
$$;

COMMENT ON FUNCTION public.nxt_get_user_session_v2(pg_catalog.uuid) IS
    'Sessão autenticada versionada e INVOKER. Resolve auth.uid() para user_expandido.id_user e user_expandido.id, rejeita p_auth_id divergente e preserva o contrato usuario/entidades/produtos[] do BFF. Não consulta auth.users.';

REVOKE ALL ON FUNCTION public.nxt_get_user_session_v2(pg_catalog.uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.nxt_get_user_session_v2(pg_catalog.uuid)
    TO authenticated;
