-- ============================================================
-- Calendário acadêmico — hardening de RPCs administrativas
-- Data: 2026-12-02
--
-- Esta migration é local nesta etapa. Não altera a RPC pública
-- aca_get_calendario_programa: seus callers anon/legados ainda precisam ser
-- confirmados antes de remover SECURITY DEFINER ou grants públicos.
-- ============================================================

-- As funções abaixo já são SECURITY INVOKER e concedidas somente a
-- authenticated. O patch fixa o search_path sem alterar assinaturas, payloads
-- ou comportamento de negócio.

ALTER FUNCTION public.aca_get_programas_paginado(uuid, integer, integer, text)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_mover_aula(uuid, date, uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_cancelar_aula(uuid, uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_reagendar_aula_cancelada(uuid, date, uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_atualizar_aula_detalhes(uuid, uuid, uuid, uuid, text, text)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_swap_aulas(uuid, uuid, uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_dividir_aula(uuid, uuid, uuid, uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_calcular_cronograma_aulas(uuid, uuid, date, jsonb, jsonb)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_gerar_calendario_ciclo(uuid, uuid, uuid)
    SET search_path = public, pg_temp;

REVOKE EXECUTE ON FUNCTION public.aca_get_programas_paginado(uuid, integer, integer, text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_programas_paginado(uuid, integer, integer, text)
    TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_mover_aula(uuid, date, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_mover_aula(uuid, date, uuid)
    TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_cancelar_aula(uuid, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_cancelar_aula(uuid, uuid)
    TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_reagendar_aula_cancelada(uuid, date, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_reagendar_aula_cancelada(uuid, date, uuid)
    TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_atualizar_aula_detalhes(uuid, uuid, uuid, uuid, text, text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_atualizar_aula_detalhes(uuid, uuid, uuid, uuid, text, text)
    TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_swap_aulas(uuid, uuid, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_swap_aulas(uuid, uuid, uuid)
    TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_dividir_aula(uuid, uuid, uuid, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_dividir_aula(uuid, uuid, uuid, uuid)
    TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_calcular_cronograma_aulas(uuid, uuid, date, jsonb, jsonb)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_calcular_cronograma_aulas(uuid, uuid, date, jsonb, jsonb)
    TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_gerar_calendario_ciclo(uuid, uuid, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_gerar_calendario_ciclo(uuid, uuid, uuid)
    TO authenticated;
