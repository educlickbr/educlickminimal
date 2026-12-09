-- ============================================================
-- Fix: código de verificação no onboarding público
-- Data: 2026-12-09
--
-- A função precisa continuar como SECURITY DEFINER porque atualiza
-- user_expandido antes da autenticação. O hardening administrativo
-- havia revogado o EXECUTE de anon, quebrando o onboarding da tela
-- de login.
-- ============================================================

ALTER FUNCTION public.aca_gerar_codigo_verificacao(uuid, integer)
    SET search_path = public, pg_temp;

REVOKE ALL ON FUNCTION public.aca_gerar_codigo_verificacao(uuid, integer)
    FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.aca_gerar_codigo_verificacao(uuid, integer)
    TO anon, authenticated;
