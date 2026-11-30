-- ============================================================
-- Lote 1 — resolvers autenticados aditivos
-- Data: 2026-11-25
--
-- Cria/atualiza somente os dois nomes novos *_auth usados pelo BFF:
-- - app_resolver_entidade_por_dominio_auth(text)
-- - app_resolver_entidade_por_id_auth(uuid)
--
-- Não toca nos resolvers legados sem o sufixo _auth, não altera RLS ou
-- policies e não modifica qualquer assinatura antiga, overload ou ACL
-- de outra função. A execução ocorre no contexto do chamador por
-- SECURITY INVOKER; user_entidades, entidade_produto e produto continuam
-- sujeitos à RLS do papel authenticated.
--
-- O retorno preserva o contrato consumido pelo BFF, inclusive produtos[].
-- O acesso remoto ainda depende de validação read-only da existência das
-- funções, proconfig e policies efetivas. Esta migration é apenas draft
-- local e não deve ser aplicada no banco compartilhado nesta etapa.
-- ============================================================

-- Resolver autenticado por domínio.
CREATE OR REPLACE FUNCTION public.app_resolver_entidade_por_dominio_auth(
    p_dominio pg_catalog.text
)
RETURNS pg_catalog.jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_result pg_catalog.jsonb;
BEGIN
    SELECT pg_catalog.jsonb_build_object(
        'success', true,
        'id', e.id,
        'nome', e.nome_entidade,
        'nome_entidade', e.nome_entidade,
        'tipo', e.tipo,
        'url', e.url,
        'dominios', COALESCE(e.dominios, pg_catalog.jsonb_build_array()),
        'rota_inicial', COALESCE(e.rota_inicial, '/'),
        'tema', COALESCE(e.tema, 'dark'),
        'branding', pg_catalog.jsonb_build_object(
            'logo_aberto', e.logo_aberto,
            'logo_fechado', e.logo_fechado,
            'cor_principal', e.cor_principal,
            'cor_principal_hover', e.cor_principal_hover,
            'cor_secundaria', e.cor_secundaria,
            'cor_secundaria_hover', e.cor_secundaria_hover
        ),
        'produtos', (
            SELECT COALESCE(
                pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
                    'id', p.id,
                    'nome', p.nome,
                    'slug', p.slug,
                    'url_acesso', ep.url_acesso,
                    'ativo', ep.ativo
                )),
                pg_catalog.jsonb_build_array()
            )
            FROM public.entidade_produto AS ep
            JOIN public.produto AS p ON p.id = ep.id_produto
            WHERE ep.id_entidade = e.id
              AND ep.ativo = TRUE
        )
    )
    INTO v_result
    FROM public.user_entidades AS e
    WHERE p_dominio IS NOT NULL
      AND (
          e.dominios @> pg_catalog.to_jsonb(p_dominio)
          OR e.url = p_dominio
      )
    LIMIT 1;

    IF v_result IS NULL THEN
        RETURN pg_catalog.jsonb_build_object(
            'success', false,
            'message', 'Entidade não encontrada para o domínio'
        );
    END IF;

    RETURN v_result;
END;
$$;

COMMENT ON FUNCTION public.app_resolver_entidade_por_dominio_auth(pg_catalog.text) IS
    'Resolver autenticado aditivo e INVOKER. Preserva o contrato do BFF, inclusive produtos[], e deixa user_entidades, entidade_produto e produto sob RLS do authenticated. Não altera o resolver legado por domínio.';

REVOKE ALL ON FUNCTION public.app_resolver_entidade_por_dominio_auth(pg_catalog.text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.app_resolver_entidade_por_dominio_auth(pg_catalog.text)
    TO authenticated;

-- Resolver autenticado por ID para o fallback do BFF.
CREATE OR REPLACE FUNCTION public.app_resolver_entidade_por_id_auth(
    p_id pg_catalog.uuid
)
RETURNS pg_catalog.jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_result pg_catalog.jsonb;
BEGIN
    SELECT pg_catalog.jsonb_build_object(
        'success', true,
        'id', e.id,
        'nome', e.nome_entidade,
        'nome_entidade', e.nome_entidade,
        'tipo', e.tipo,
        'url', e.url,
        'dominios', COALESCE(e.dominios, pg_catalog.jsonb_build_array()),
        'rota_inicial', COALESCE(e.rota_inicial, '/'),
        'tema', COALESCE(e.tema, 'dark'),
        'branding', pg_catalog.jsonb_build_object(
            'logo_aberto', e.logo_aberto,
            'logo_fechado', e.logo_fechado,
            'cor_principal', e.cor_principal,
            'cor_principal_hover', e.cor_principal_hover,
            'cor_secundaria', e.cor_secundaria,
            'cor_secundaria_hover', e.cor_secundaria_hover
        ),
        'produtos', (
            SELECT COALESCE(
                pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
                    'id', p.id,
                    'nome', p.nome,
                    'slug', p.slug,
                    'url_acesso', ep.url_acesso,
                    'ativo', ep.ativo
                )),
                pg_catalog.jsonb_build_array()
            )
            FROM public.entidade_produto AS ep
            JOIN public.produto AS p ON p.id = ep.id_produto
            WHERE ep.id_entidade = e.id
              AND ep.ativo = TRUE
        )
    )
    INTO v_result
    FROM public.user_entidades AS e
    WHERE e.id = p_id
    LIMIT 1;

    IF v_result IS NULL THEN
        RETURN pg_catalog.jsonb_build_object(
            'success', false,
            'message', 'Entidade não encontrada'
        );
    END IF;

    RETURN v_result;
END;
$$;

COMMENT ON FUNCTION public.app_resolver_entidade_por_id_auth(pg_catalog.uuid) IS
    'Resolver autenticado aditivo e INVOKER para fallback. Preserva o contrato do BFF, inclusive produtos[], respeita RLS e não altera o resolver legado por ID.';

REVOKE ALL ON FUNCTION public.app_resolver_entidade_por_id_auth(pg_catalog.uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.app_resolver_entidade_por_id_auth(pg_catalog.uuid)
    TO authenticated;
