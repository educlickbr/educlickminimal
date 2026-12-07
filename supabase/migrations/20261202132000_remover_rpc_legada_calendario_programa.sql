-- ============================================================
-- Calendário acadêmico — remoção da RPC pública legada
-- Data: 2026-12-02
--
-- Inventário fechado em 2026-12-02:
--   * o único caller local era server/api/programas/calendario.get.ts;
--   * esse caller foi migrado para aca_get_calendario_programa_auth;
--   * pg_depend não encontrou funções/views/objetos internos dependentes.
--
-- A RPC antiga era SECURITY DEFINER e executável por PUBLIC/anon/
-- authenticated/service_role. Ela não é usada pelo novo fluxo autenticado.
-- ============================================================

DROP FUNCTION IF EXISTS public.aca_get_calendario_programa(uuid, uuid);
