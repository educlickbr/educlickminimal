-- ============================================================
-- RPC: aca_get_calendario_dashboard
-- Data: 2026-12-03
-- Descrição: Retorna indicadores consolidados do Calendário
--            Acadêmico (aulas programadas, próximos 7 dias,
--            feriados/eventos no ano, distribuição por programa,
--            próximos marcos e listas para exportação PDF).
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_get_calendario_dashboard(
    p_id_entidade UUID,
    p_ano INTEGER DEFAULT NULL,
    p_id_programa UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_today DATE := (NOW() AT TIME ZONE 'America/Sao_Paulo')::date;
    v_ano INTEGER := COALESCE(p_ano, EXTRACT(YEAR FROM v_today)::int);
    v_total_aulas INT := 0;
    v_aulas_proximos_7d INT := 0;
    v_programas_com_aulas INT := 0;
    v_total_feriados INT := 0;
    v_feriados_recorrentes INT := 0;
    v_total_eventos INT := 0;
    v_eventos_sobrescrevem INT := 0;
    v_por_programa JSONB := '[]'::jsonb;
    v_proximos_marcos JSONB := '[]'::jsonb;
    v_lista_feriados JSONB := '[]'::jsonb;
    v_lista_eventos JSONB := '[]'::jsonb;
BEGIN
    -- KPIs de Aulas (aca_calendario) no ano/programa selecionado
    SELECT
        COUNT(DISTINCT c.id)::int,
        COUNT(DISTINCT c.id) FILTER (
            WHERE (c.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::date >= v_today
              AND (c.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::date <= (v_today + 7)
        )::int,
        COUNT(DISTINCT cp.id_programa)::int
    INTO
        v_total_aulas,
        v_aulas_proximos_7d,
        v_programas_com_aulas
    FROM public.aca_calendario c
    LEFT JOIN public.aca_ciclo_programa cp
        ON cp.id_ciclo = c.id_ciclo
       AND cp.id_entidade = p_id_entidade
    WHERE c.id_entidade = p_id_entidade
      AND EXTRACT(YEAR FROM (c.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo'))::int = v_ano
      AND (p_id_programa IS NULL OR cp.id_programa = p_id_programa);

    -- Feriados do ano (incluindo recorrentes e globais)
    WITH feriados_ano AS (
        SELECT
            f.id,
            f.nome,
            CASE
                WHEN COALESCE(f.recorrente_anual, false) THEN
                    make_date(
                        v_ano,
                        EXTRACT(MONTH FROM f.data)::int,
                        LEAST(
                            EXTRACT(DAY FROM f.data)::int,
                            EXTRACT(
                                DAY FROM (
                                    date_trunc('month', make_date(v_ano, EXTRACT(MONTH FROM f.data)::int, 1))
                                    + INTERVAL '1 month - 1 day'
                                )
                            )::int
                        )
                    )
                ELSE f.data
            END AS data_efetiva,
            COALESCE(f.recorrente_anual, false) AS recorrente_anual,
            COALESCE(f.is_global, false) AS is_global
        FROM public.aca_feriado f
        WHERE (f.id_entidade = p_id_entidade OR f.id_entidade IS NULL OR COALESCE(f.is_global, false))
          AND (
              COALESCE(f.recorrente_anual, false) = true
              OR EXTRACT(YEAR FROM f.data)::int = v_ano
          )
    )
    SELECT
        COUNT(*)::int,
        COUNT(*) FILTER (WHERE fa.recorrente_anual)::int,
        COALESCE(
            jsonb_agg(
                jsonb_build_object(
                    'id', fa.id,
                    'nome', fa.nome,
                    'data', to_char(fa.data_efetiva, 'YYYY-MM-DD'),
                    'recorrente_anual', fa.recorrente_anual,
                    'is_global', fa.is_global
                )
                ORDER BY fa.data_efetiva ASC, fa.nome ASC
            ),
            '[]'::jsonb
        )
    INTO v_total_feriados, v_feriados_recorrentes, v_lista_feriados
    FROM feriados_ano fa;

    -- Eventos acadêmicos que intersectam o ano
    SELECT
        COUNT(*)::int,
        COUNT(*) FILTER (WHERE COALESCE(e.sobrescrever_calendario, false))::int,
        COALESCE(
            jsonb_agg(
                jsonb_build_object(
                    'id', e.id,
                    'nome_evento', e.nome_evento,
                    'data_inicio', to_char(e.data_inicio, 'YYYY-MM-DD'),
                    'data_fim', to_char(e.data_fim, 'YYYY-MM-DD'),
                    'descricao', COALESCE(e.descricao, ''),
                    'sobrescrever_calendario', COALESCE(e.sobrescrever_calendario, false)
                )
                ORDER BY e.data_inicio ASC, e.nome_evento ASC
            ),
            '[]'::jsonb
        )
    INTO v_total_eventos, v_eventos_sobrescrevem, v_lista_eventos
    FROM public.aca_evento e
    WHERE e.id_entidade = p_id_entidade
      AND e.data_inicio <= make_date(v_ano, 12, 31)
      AND e.data_fim >= make_date(v_ano, 1, 1);

    -- Distribuição de aulas por programa no ano
    WITH prog_agg AS (
        SELECT
            p.id AS id_programa,
            p.descricao AS programa_descricao,
            COUNT(DISTINCT c.id)::int AS total_aulas,
            COUNT(DISTINCT c.id) FILTER (
                WHERE (c.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::date >= v_today
            )::int AS aulas_futuras,
            COUNT(DISTINCT c.id_ciclo)::int AS total_ciclos
        FROM public.aca_calendario c
        JOIN public.aca_ciclo_programa cp
            ON cp.id_ciclo = c.id_ciclo
           AND cp.id_entidade = p_id_entidade
        JOIN public.aca_programa p ON p.id = cp.id_programa
        WHERE c.id_entidade = p_id_entidade
          AND EXTRACT(YEAR FROM (c.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo'))::int = v_ano
        GROUP BY p.id, p.descricao
        ORDER BY total_aulas DESC, p.descricao ASC
        LIMIT 8
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_programa', pa.id_programa,
                'programa_descricao', pa.programa_descricao,
                'total_aulas', pa.total_aulas,
                'aulas_futuras', pa.aulas_futuras,
                'total_ciclos', pa.total_ciclos
            )
            ORDER BY pa.total_aulas DESC, pa.programa_descricao ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_programa
    FROM prog_agg pa;

    -- Próximos feriados e eventos (a partir de hoje)
    WITH marcos AS (
        SELECT
            'feriado'::text AS tipo,
            f.nome AS titulo,
            CASE
                WHEN COALESCE(f.recorrente_anual, false) THEN
                    make_date(
                        v_ano,
                        EXTRACT(MONTH FROM f.data)::int,
                        LEAST(
                            EXTRACT(DAY FROM f.data)::int,
                            EXTRACT(
                                DAY FROM (
                                    date_trunc('month', make_date(v_ano, EXTRACT(MONTH FROM f.data)::int, 1))
                                    + INTERVAL '1 month - 1 day'
                                )
                            )::int
                        )
                    )
                ELSE f.data
            END AS data_inicio,
            NULL::date AS data_fim,
            COALESCE(f.recorrente_anual, false) AS flag
        FROM public.aca_feriado f
        WHERE (f.id_entidade = p_id_entidade OR f.id_entidade IS NULL OR COALESCE(f.is_global, false))
          AND (
              COALESCE(f.recorrente_anual, false) = true
              OR EXTRACT(YEAR FROM f.data)::int = v_ano
          )

        UNION ALL

        SELECT
            'evento'::text AS tipo,
            e.nome_evento AS titulo,
            e.data_inicio,
            e.data_fim,
            COALESCE(e.sobrescrever_calendario, false) AS flag
        FROM public.aca_evento e
        WHERE e.id_entidade = p_id_entidade
          AND e.data_inicio <= make_date(v_ano, 12, 31)
          AND e.data_fim >= make_date(v_ano, 1, 1)
    ),
    marcos_futuros AS (
        SELECT *
        FROM marcos m
        WHERE COALESCE(m.data_fim, m.data_inicio) >= v_today
        ORDER BY m.data_inicio ASC, m.titulo ASC
        LIMIT 6
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'tipo', mf.tipo,
                'titulo', mf.titulo,
                'data_inicio', to_char(mf.data_inicio, 'YYYY-MM-DD'),
                'data_fim', CASE WHEN mf.data_fim IS NOT NULL THEN to_char(mf.data_fim, 'YYYY-MM-DD') ELSE NULL END,
                'flag', mf.flag
            )
            ORDER BY mf.data_inicio ASC, mf.titulo ASC
        ),
        '[]'::jsonb
    )
    INTO v_proximos_marcos
    FROM marcos_futuros mf;

    RETURN jsonb_build_object(
        'success', true,
        'resumo', jsonb_build_object(
            'ano', v_ano,
            'total_aulas', v_total_aulas,
            'aulas_proximos_7d', v_aulas_proximos_7d,
            'programas_com_aulas', v_programas_com_aulas,
            'total_feriados', v_total_feriados,
            'feriados_recorrentes', v_feriados_recorrentes,
            'total_eventos', v_total_eventos,
            'eventos_sobrescrevem', v_eventos_sobrescrevem
        ),
        'por_programa', v_por_programa,
        'proximos_marcos', v_proximos_marcos,
        'lista_feriados', v_lista_feriados,
        'lista_eventos', v_lista_eventos
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object(
        'success', false,
        'message', SQLERRM
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_get_calendario_dashboard(UUID, INTEGER, UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_calendario_dashboard(UUID, INTEGER, UUID)
    TO authenticated;
