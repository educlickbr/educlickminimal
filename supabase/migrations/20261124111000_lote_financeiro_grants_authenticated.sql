-- ============================================================
-- Lote Financeiro — privilégios para authenticated
-- Data: 2026-11-24
-- STATUS: DRAFT PENDENTE — NÃO APLICAR
--
-- As 17 assinaturas abaixo não têm caller runtime confirmado no
-- artefato 11. Este arquivo é somente uma proposta de ACL para
-- revisão; nenhum REVOKE/GRANT está aprovado para aplicação.
--
-- Escopo:
--   - Somente ACL/EXECUTE das assinaturas financeiras atuais.
--   - Não recria funções, não altera corpos e não altera
--     SECURITY INVOKER/SECURITY DEFINER.
--   - O acesso aos dados continua dependendo de INVOKER + RLS.
--
-- Autoridade das assinaturas:
--   - 10-inventario-acl-remoto-20261122.md.
--   - Overloads históricos presentes apenas em migrations locais
--     foram deliberadamente excluídos.
-- ============================================================

-- Proposta futura, condicionada à aprovação: após a reconciliação de
-- callers, RLS/helpers e testes, o acesso pretendido seria somente de
-- usuários autenticados. Este não é o estado atual do banco.
REVOKE EXECUTE ON FUNCTION public.delete_categoria_segura(uuid, boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.delete_categoria_segura(uuid, boolean) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.delete_conta_segura(uuid, boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.delete_conta_segura(uuid, boolean) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.fin_delete_lancamento(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.fin_delete_lancamento(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.fin_get_dashboard_calendario(uuid, date) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.fin_get_dashboard_calendario(uuid, date) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.fin_get_dashboard_categorias(uuid, date, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.fin_get_dashboard_categorias(uuid, date, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.fin_get_lancamentos(uuid, uuid, uuid, uuid, date, date, boolean, boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.fin_get_lancamentos(uuid, uuid, uuid, uuid, date, date, boolean, boolean) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.fin_get_top_categorias(uuid, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.fin_get_top_categorias(uuid, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.fin_get_top_categorias_periodo(uuid, text, text, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.fin_get_top_categorias_periodo(uuid, text, text, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.fin_get_top_contas(uuid, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.fin_get_top_contas(uuid, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.fin_get_top_contas_periodo(uuid, text, text, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.fin_get_top_contas_periodo(uuid, text, text, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.fin_get_top_locais(uuid, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.fin_get_top_locais(uuid, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.fin_get_top_locais_periodo(uuid, text, text, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.fin_get_top_locais_periodo(uuid, text, text, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.fin_upsert_lancamento(uuid, uuid, uuid, uuid, uuid, text, numeric, text, date, boolean, integer, boolean, uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.fin_upsert_lancamento(uuid, uuid, uuid, uuid, uuid, text, numeric, text, date, boolean, integer, boolean, uuid, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.get_categorias_hierarquicas(uuid, integer, integer, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.get_categorias_hierarquicas(uuid, integer, integer, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.get_contas_hierarquicas(uuid, integer, integer, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.get_contas_hierarquicas(uuid, integer, integer, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.upsert_categoria_nome(uuid, text, text, uuid, integer, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.upsert_categoria_nome(uuid, text, text, uuid, integer, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.upsert_conta_nome(uuid, text, public.fin_tipo_conta, uuid, integer, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.upsert_conta_nome(uuid, text, public.fin_tipo_conta, uuid, integer, uuid) TO authenticated;
