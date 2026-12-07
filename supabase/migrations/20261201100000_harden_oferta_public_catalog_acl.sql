-- ============================================================
-- Lote /oferta — ACL e search_path das RPCs da vitrine
-- Data: 2026-12-01
--
-- Migration aplicada ao banco remoto e conferida por leitura somente.
-- Preserva assinaturas, retornos, corpos, tabelas, policies e callers.
-- Não remove funções nem altera qualquer RPC de checkout/pagamento.
-- ============================================================

-- Exceção controlada: estas três leituras são chamadas antes do login.
-- SECURITY DEFINER permanece necessário porque as tabelas do catálogo têm
-- RLS para usuários internos e a vitrine pública precisa retornar somente o
-- payload filtrado pela própria RPC. O acesso é limitado a anon/authenticated;
-- service_role não é um caller necessário para a página.
ALTER FUNCTION public.aca_get_programas_publicos(uuid)
    SECURITY DEFINER
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_get_areas_publicas(uuid)
    SECURITY DEFINER
    SET search_path = public, pg_temp;
ALTER FUNCTION public.com_get_ofertas_publicas(uuid, uuid)
    SECURITY DEFINER
    SET search_path = public, pg_temp;

REVOKE ALL ON FUNCTION public.aca_get_programas_publicos(uuid)
    FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_programas_publicos(uuid)
    TO anon, authenticated;

REVOKE ALL ON FUNCTION public.aca_get_areas_publicas(uuid)
    FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_areas_publicas(uuid)
    TO anon, authenticated;

REVOKE ALL ON FUNCTION public.com_get_ofertas_publicas(uuid, uuid)
    FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.com_get_ofertas_publicas(uuid, uuid)
    TO anon, authenticated;

-- A checagem de inscrições é pós-login. A RPC deriva o sujeito de auth.uid()
-- e user_expandido. As policies existentes de user_expandido e inscrições
-- já restringem a leitura à própria pessoa; portanto, não é necessário
-- SECURITY DEFINER para atravessar RLS.
ALTER FUNCTION public.aca_verificar_inscricoes_lote(uuid[])
    SECURITY INVOKER
    SET search_path = public, pg_temp;

REVOKE ALL ON FUNCTION public.aca_verificar_inscricoes_lote(uuid[])
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_verificar_inscricoes_lote(uuid[])
    TO authenticated;

COMMENT ON FUNCTION public.aca_get_programas_publicos(uuid) IS
    'Catálogo público filtrado por entidade. Exceção SECURITY DEFINER pré-login; ACL limitada a anon/authenticated e search_path fixo.';
COMMENT ON FUNCTION public.aca_get_areas_publicas(uuid) IS
    'Áreas públicas filtradas por entidade. Exceção SECURITY DEFINER pré-login; ACL limitada a anon/authenticated e search_path fixo.';
COMMENT ON FUNCTION public.com_get_ofertas_publicas(uuid, uuid) IS
    'Ofertas públicas filtradas por entidade/status/janela. Exceção SECURITY DEFINER pré-login; ACL limitada a anon/authenticated e search_path fixo.';
COMMENT ON FUNCTION public.aca_verificar_inscricoes_lote(uuid[]) IS
    'Inscrições próprias do usuário autenticado. SECURITY INVOKER com RLS de user_expandido/inscrições; ACL somente authenticated.';
