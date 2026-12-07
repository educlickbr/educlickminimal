-- ============================================================
-- Comercial / produtos — endurecimento das RPCs administrativas
-- Data: 2026-12-03
--
-- Escopo: produtos, ofertas e elegibilidade usados por /produtos.
-- Os contratos de assinatura e os corpos das funções permanecem intactos.
-- ============================================================

-- Todas estas RPCs são pós-login e continuam SECURITY INVOKER. A autorização
-- efetiva permanece nas policies RLS das tabelas comerciais.
ALTER FUNCTION public.com_get_produtos(uuid, integer, integer, uuid)
  SECURITY INVOKER
  SET search_path = public, pg_temp;

ALTER FUNCTION public.com_upsert_produto(uuid, uuid, uuid, text, text, boolean, uuid)
  SECURITY INVOKER
  SET search_path = public, pg_temp;

ALTER FUNCTION public.com_delete_produto(uuid, uuid)
  SECURITY INVOKER
  SET search_path = public, pg_temp;

ALTER FUNCTION public.com_get_ofertas(uuid, uuid, integer, integer)
  SECURITY INVOKER
  SET search_path = public, pg_temp;

ALTER FUNCTION public.com_upsert_oferta(
  uuid, uuid, uuid, text, text, integer, text, smallint, text, smallint,
  timestamptz, timestamptz, text, boolean, boolean, uuid
)
  SECURITY INVOKER
  SET search_path = public, pg_temp;

ALTER FUNCTION public.com_delete_oferta(uuid, uuid)
  SECURITY INVOKER
  SET search_path = public, pg_temp;

ALTER FUNCTION public.com_get_elegiveis(uuid, uuid)
  SECURITY INVOKER
  SET search_path = public, pg_temp;

ALTER FUNCTION public.com_upsert_elegivel(
  uuid, uuid, uuid, text, text, timestamptz, uuid
)
  SECURITY INVOKER
  SET search_path = public, pg_temp;

ALTER FUNCTION public.com_delete_elegivel(uuid, uuid)
  SECURITY INVOKER
  SET search_path = public, pg_temp;

-- Não há REVOKE/GRANT nesta migration: o ACL remoto é compartilhado com
-- sistemas externos (CRM/financeiro) e esses callers ainda não foram
-- inventariados neste workspace. Os BFFs desta página nunca usam service_role;
-- uma redução de ACL fica registrada como follow-up controlado.
