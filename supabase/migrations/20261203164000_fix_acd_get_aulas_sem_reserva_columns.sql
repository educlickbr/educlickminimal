-- ============================================================
-- RPC: acd_get_aulas_sem_reserva
-- Data: 2026-12-03
-- Descrição: Corrige nomes de colunas do contrato atual de ciclo e componente.
--
-- A assinatura e o formato do JSON são preservados. A alteração corrige
-- somente as referências ciclo.nome -> ciclo.descricao e comp.nome ->
-- comp.nome_componente, além de manter o hardening de search_path/grants.
-- ============================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.acd_get_aulas_sem_reserva(
    p_id_entidade uuid,
    p_data_inicio date,
    p_data_fim date
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_result jsonb;
BEGIN
    SELECT jsonb_agg(
        jsonb_build_object(
            'id', ac.id,
            'dt_hora_ini', ac.dt_hora_ini::text,
            'dt_hora_fim', ac.dt_hora_fim::text,
            'observacao', ac.observacao,
            'status', ac.status,
            'data', (ac.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::date,
            'hora_ini', (ac.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::time,
            'hora_fim', (ac.dt_hora_fim AT TIME ZONE 'America/Sao_Paulo')::time,
            'id_ciclo', ac.id_ciclo,
            'id_atribuicao_docente', ac.id_atribuicao_docente,
            'id_programa', prog.id,
            'programa_nome', prog.descricao,
            'id_docente', d.id,
            'docente_nome', ue.nome_completo,
            'ciclo_nome', ciclo.descricao,
            'componente_nome', comp.nome_componente
        )
    )
    INTO v_result
    FROM public.aca_calendario ac
    JOIN public.aca_ciclo ciclo ON ciclo.id = ac.id_ciclo
    JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = ciclo.id
    JOIN public.aca_programa prog ON prog.id = cp.id_programa
    LEFT JOIN public.aca_docente_modulo_componente_ciclo admc
        ON admc.id = ac.id_atribuicao_docente
    LEFT JOIN public.aca_docente d ON d.id = admc.id_docente
    LEFT JOIN public.user_expandido ue ON ue.id = d.id_user_expandido
    LEFT JOIN public.aca_modulo_componente mc ON mc.id = admc.id_modulo_componente
    LEFT JOIN public.aca_componente comp ON comp.id = mc.id_componente
    WHERE ac.id_entidade = p_id_entidade
      AND (ac.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::date >= p_data_inicio
      AND (ac.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::date <= p_data_fim
      AND ac.status = 'agendada'
      AND NOT EXISTS (
          SELECT 1
          FROM public.acd_reserva_sala r
          WHERE r.id_aula = ac.id
            AND r.status = 'reservado'
      )
    ORDER BY ac.dt_hora_ini;

    RETURN COALESCE(v_result, '[]'::jsonb);
END;
$function$;

REVOKE ALL ON FUNCTION public.acd_get_aulas_sem_reserva(uuid, date, date)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_aulas_sem_reserva(uuid, date, date)
    TO authenticated;

COMMIT;
