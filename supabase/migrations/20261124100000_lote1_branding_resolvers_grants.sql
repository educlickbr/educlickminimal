-- ============================================================
-- Lote 1A — neutralizado por compatibilidade
-- Data: 2026-11-24
--
-- A versão original reescrevia os resolvers legados de domínio/branding e
-- reduzia seu retorno. O catálogo remoto mostrou que esses resolvers são
-- contratos compartilhados e ainda retornam campos expandidos, inclusive
-- produtos[].
--
-- O arquivo permanece na sequência local, mas não executa alteração. O
-- contrato legado é preservado. Os resolvers autenticados aditivos estão em:
--   20261125110000_lote1_resolvers_auth_aditivo.sql
-- ============================================================

SELECT 1;
