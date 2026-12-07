-- ============================================================
-- RPC: acd_get_salas_dashboard
-- Data: 2026-12-03
-- Descrição: Retorna indicadores de ocupação do Calendário de
--            Salas (reservas na semana/período, salas ativas,
--            horários/intervalos, ocupação por sala e turno e
--            listas detalhadas para exportação PDF).
-- ============================================================

CREATE OR REPLACE FUNCTION public.acd_get_salas_dashboard(
    p_id_entidade UUID,
    p_data_inicio DATE DEFAULT NULL,
    p_data_fim DATE DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_today DATE := (NOW() AT TIME ZONE 'America/Sao_Paulo')::date;
    v_start DATE := COALESCE(p_data_inicio, date_trunc('week', v_today)::date);
    v_end DATE := COALESCE(p_data_fim, (date_trunc('week', v_today)::date + 6));
    v_dias INT := GREATEST(1, (v_end - v_start + 1));
    v_total_salas INT := 0;
    v_salas_ativas INT := 0;
    v_horarios_ativos INT := 0;
    v_intervalos INT := 0;
    v_capacidade_slots INT := 0;
    v_total_reservas INT := 0;
    v_reservas_aula INT := 0;
    v_reservas_evento INT := 0;
    v_taxa_ocupacao NUMERIC := 0;
    v_por_sala JSONB := '[]'::jsonb;
    v_por_turno JSONB := '[]'::jsonb;
    v_lista_salas JSONB := '[]'::jsonb;
    v_lista_reservas JSONB := '[]'::jsonb;
BEGIN
    IF v_end < v_start THEN
        v_end := v_start;
        v_dias := 1;
    END IF;

    -- Infraestrutura de salas e horários
    SELECT
        COUNT(*)::int,
        COUNT(*) FILTER (WHERE COALESCE(s.ativo, false))::int
    INTO v_total_salas, v_salas_ativas
    FROM public.acd_sala s
    WHERE s.id_entidade = p_id_entidade;

    SELECT
        COUNT(*) FILTER (WHERE COALESCE(h.ativo, false) AND NOT COALESCE(h.is_intervalo, false))::int,
        COUNT(*) FILTER (WHERE COALESCE(h.ativo, false) AND COALESCE(h.is_intervalo, false))::int
    INTO v_horarios_ativos, v_intervalos
    FROM public.acd_horario h
    WHERE h.id_entidade = p_id_entidade;

    v_capacidade_slots := v_salas_ativas * v_horarios_ativos * v_dias;

    -- Reservas no período
    SELECT
        COUNT(*)::int,
        COUNT(*) FILTER (WHERE r.tipo = 'aula')::int,
        COUNT(*) FILTER (WHERE r.tipo = 'evento')::int
    INTO v_total_reservas, v_reservas_aula, v_reservas_evento
    FROM public.acd_reserva_sala r
    WHERE r.id_entidade = p_id_entidade
      AND r.data >= v_start
      AND r.data <= v_end
      AND r.status = 'reservado';

    IF v_capacidade_slots > 0 THEN
        v_taxa_ocupacao := ROUND((v_total_reservas::numeric / v_capacidade_slots::numeric) * 100.0, 1);
    END IF;

    -- Ocupação por sala
    WITH sala_agg AS (
        SELECT
            s.id AS id_sala,
            s.nome AS nome_sala,
            s.capacidade,
            s.cor,
            COALESCE(s.ativo, false) AS ativo,
            COUNT(r.id)::int AS total_reservas,
            COUNT(r.id) FILTER (WHERE r.tipo = 'aula')::int AS reservas_aula,
            COUNT(r.id) FILTER (WHERE r.tipo = 'evento')::int AS reservas_evento
        FROM public.acd_sala s
        LEFT JOIN public.acd_reserva_sala r
            ON r.id_sala = s.id
           AND r.id_entidade = p_id_entidade
           AND r.data >= v_start
           AND r.data <= v_end
           AND r.status = 'reservado'
        WHERE s.id_entidade = p_id_entidade
          AND COALESCE(s.ativo, false) = true
        GROUP BY s.id, s.nome, s.capacidade, s.cor, s.ativo
        ORDER BY total_reservas DESC, s.nome ASC
    )
    SELECT
        COALESCE(
            jsonb_agg(
                jsonb_build_object(
                    'id_sala', sa.id_sala,
                    'nome_sala', sa.nome_sala,
                    'capacidade', sa.capacidade,
                    'cor', COALESCE(sa.cor, '#8b5cf6'),
                    'total_reservas', sa.total_reservas,
                    'reservas_aula', sa.reservas_aula,
                    'reservas_evento', sa.reservas_evento
                )
                ORDER BY sa.total_reservas DESC, sa.nome_sala ASC
            ),
            '[]'::jsonb
        ),
        COALESCE(
            jsonb_agg(
                jsonb_build_object(
                    'id_sala', sa.id_sala,
                    'nome', sa.nome_sala,
                    'capacidade', sa.capacidade,
                    'ativo', sa.ativo,
                    'total_reservas', sa.total_reservas
                )
                ORDER BY sa.nome_sala ASC
            ),
            '[]'::jsonb
        )
    INTO v_por_sala, v_lista_salas
    FROM sala_agg sa;

    -- Distribuição por turno
    WITH turno_agg AS (
        SELECT
            COALESCE(h.nome_turno, 'Sem turno') AS turno,
            COUNT(DISTINCT h.id) FILTER (WHERE NOT COALESCE(h.is_intervalo, false))::int AS total_horarios,
            COUNT(r.id)::int AS total_reservas
        FROM public.acd_horario h
        LEFT JOIN public.acd_reserva_sala r
            ON r.id_horario = h.id
           AND r.id_entidade = p_id_entidade
           AND r.data >= v_start
           AND r.data <= v_end
           AND r.status = 'reservado'
        WHERE h.id_entidade = p_id_entidade
          AND COALESCE(h.ativo, false) = true
        GROUP BY COALESCE(h.nome_turno, 'Sem turno')
        ORDER BY total_reservas DESC, turno ASC
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'turno', ta.turno,
                'total_horarios', ta.total_horarios,
                'total_reservas', ta.total_reservas
            )
            ORDER BY ta.total_reservas DESC, ta.turno ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_turno
    FROM turno_agg ta;

    -- Lista de reservas no período para exportação PDF
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'data', r.data::text,
                'hora_ini', to_char(h.hora_ini, 'HH24:MI'),
                'hora_fim', to_char(h.hora_fim, 'HH24:MI'),
                'turno_nome', COALESCE(h.nome_turno, ''),
                'sala_nome', s.nome,
                'tipo', COALESCE(r.tipo, 'aula'),
                'titulo', COALESCE(
                    NULLIF(TRIM(ac.observacao), ''),
                    NULLIF(TRIM(ev.nome_evento), ''),
                    NULLIF(TRIM(prog.descricao), ''),
                    NULLIF(TRIM(r.observacoes), ''),
                    CASE WHEN r.tipo = 'evento' THEN 'Evento' ELSE 'Aula reservada' END
                ),
                'docente_nome', COALESCE(ue.nome_completo, ''),
                'observacoes', COALESCE(r.observacoes, '')
            )
            ORDER BY r.data ASC, h.indice ASC, s.nome ASC
        ),
        '[]'::jsonb
    )
    INTO v_lista_reservas
    FROM public.acd_reserva_sala r
    JOIN public.acd_sala s ON s.id = r.id_sala
    JOIN public.acd_horario h ON h.id = r.id_horario
    LEFT JOIN public.aca_calendario ac ON ac.id = r.id_aula
    LEFT JOIN public.aca_programa prog ON prog.id = COALESCE(
        r.id_programa,
        (
            SELECT cp.id_programa
            FROM public.aca_ciclo_programa cp
            WHERE cp.id_ciclo = ac.id_ciclo
            LIMIT 1
        )
    )
    LEFT JOIN public.aca_evento ev ON ev.id = r.id_evento
    LEFT JOIN public.aca_docente_modulo_componente_ciclo admc ON admc.id = ac.id_atribuicao_docente
    LEFT JOIN public.aca_docente d ON d.id = admc.id_docente
    LEFT JOIN public.user_expandido ue ON ue.id = d.id_user_expandido
    WHERE r.id_entidade = p_id_entidade
      AND r.data >= v_start
      AND r.data <= v_end
      AND r.status = 'reservado';

    RETURN jsonb_build_object(
        'success', true,
        'resumo', jsonb_build_object(
            'data_inicio', v_start::text,
            'data_fim', v_end::text,
            'total_salas', v_total_salas,
            'salas_ativas', v_salas_ativas,
            'horarios_ativos', v_horarios_ativos,
            'intervalos', v_intervalos,
            'capacidade_slots', v_capacidade_slots,
            'total_reservas', v_total_reservas,
            'reservas_aula', v_reservas_aula,
            'reservas_evento', v_reservas_evento,
            'taxa_ocupacao', v_taxa_ocupacao
        ),
        'por_sala', v_por_sala,
        'por_turno', v_por_turno,
        'lista_salas', v_lista_salas,
        'lista_reservas', v_lista_reservas
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object(
        'success', false,
        'message', SQLERRM
    );
END;
$$;

REVOKE ALL ON FUNCTION public.acd_get_salas_dashboard(UUID, DATE, DATE)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_salas_dashboard(UUID, DATE, DATE)
    TO authenticated;
