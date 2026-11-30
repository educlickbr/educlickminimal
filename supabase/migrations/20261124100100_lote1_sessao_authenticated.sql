-- ============================================================
-- Lote 1B — neutralizado por compatibilidade
-- Data: 2026-11-24
--
-- A versão original alterava ACLs compartilhadas e recriava a
-- nxt_get_user_session_v1. A v1 e app_get_minha_sessao continuam contratos
-- legados do banco compartilhado e não serão reescritas por este lote.
--
-- A sessão autenticada aditiva do EduClick está em:
--   20261125120000_lote1_session_v2_aditivo.sql
-- ============================================================

SELECT 1;
