-- ============================================================
-- Calendário de salas: endurecimento do contrato RPC
-- Data: 2026-12-02
--
-- Preserva todas as assinaturas existentes para não quebrar os
-- sistemas que compartilham o banco. A alteração só normaliza
-- invoker/search_path/grants; não remove função nem tabela.
-- ============================================================

BEGIN;

ALTER FUNCTION public.acd_get_salas_horarios(uuid)
    SECURITY INVOKER SET search_path = public, pg_temp;
ALTER FUNCTION public.acd_get_reservas_range(uuid, date, date)
    SECURITY INVOKER SET search_path = public, pg_temp;
ALTER FUNCTION public.acd_upsert_reserva_batch(jsonb, uuid)
    SECURITY INVOKER SET search_path = public, pg_temp;
ALTER FUNCTION public.acd_delete_reserva_sala(uuid)
    SECURITY INVOKER SET search_path = public, pg_temp;
ALTER FUNCTION public.acd_get_aulas_sem_reserva(uuid, date, date)
    SECURITY INVOKER SET search_path = public, pg_temp;
ALTER FUNCTION public.acd_get_salas_simples(uuid)
    SECURITY INVOKER SET search_path = public, pg_temp;
ALTER FUNCTION public.acd_get_horarios(uuid)
    SECURITY INVOKER SET search_path = public, pg_temp;
ALTER FUNCTION public.acd_upsert_sala(uuid, uuid, text, text, integer, boolean, uuid)
    SECURITY INVOKER SET search_path = public, pg_temp;
ALTER FUNCTION public.acd_delete_sala(uuid)
    SECURITY INVOKER SET search_path = public, pg_temp;
ALTER FUNCTION public.acd_delete_horario(uuid)
    SECURITY INVOKER SET search_path = public, pg_temp;
ALTER FUNCTION public.acd_get_eventos_range(uuid, date, date)
    SECURITY INVOKER SET search_path = public, pg_temp;

-- As duas sobrecargas existem remotamente e ambas eram executáveis por
-- PUBLIC/anon/service_role. Mantemos as assinaturas, mas fechamos o acesso
-- para o papel autenticado, como nas demais RPCs do domínio.
ALTER FUNCTION public.acd_upsert_horario(
    uuid, uuid, integer, text, time, time, boolean
)
    SECURITY INVOKER SET search_path = public, pg_temp;
ALTER FUNCTION public.acd_upsert_horario(
    uuid, uuid, integer, text, time, time, boolean, boolean
)
    SECURITY INVOKER SET search_path = public, pg_temp;

REVOKE EXECUTE ON FUNCTION public.acd_get_salas_horarios(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_salas_horarios(uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_get_reservas_range(uuid, date, date) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_reservas_range(uuid, date, date) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_upsert_reserva_batch(jsonb, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_upsert_reserva_batch(jsonb, uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_delete_reserva_sala(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_delete_reserva_sala(uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_get_aulas_sem_reserva(uuid, date, date) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_aulas_sem_reserva(uuid, date, date) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_get_salas_simples(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_salas_simples(uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_get_horarios(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_horarios(uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_upsert_sala(uuid, uuid, text, text, integer, boolean, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_upsert_sala(uuid, uuid, text, text, integer, boolean, uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_delete_sala(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_delete_sala(uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_delete_horario(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_delete_horario(uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_get_eventos_range(uuid, date, date) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_eventos_range(uuid, date, date) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_upsert_horario(uuid, uuid, integer, text, time, time, boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_upsert_horario(uuid, uuid, integer, text, time, time, boolean) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.acd_upsert_horario(uuid, uuid, integer, text, time, time, boolean, boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_upsert_horario(uuid, uuid, integer, text, time, time, boolean, boolean) TO authenticated;

COMMIT;
