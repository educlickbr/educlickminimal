-- ============================================================
-- RPC: com_get_pedidos — proteção de search_path da página Meus Cursos
-- Data: 2026-12-02
--
-- A página usa a assinatura com p_id_usuario. A função já é INVOKER.
-- Os grants não são alterados nesta migration: com_get_pedidos pertence à
-- camada comercial e pode ter callers fora deste workspace; essa decisão
-- exige inventário cross-system antes de revogar anon/service_role.
-- ============================================================

ALTER FUNCTION public.com_get_pedidos(uuid, uuid, text, integer, integer)
  SET search_path = public, pg_temp;
