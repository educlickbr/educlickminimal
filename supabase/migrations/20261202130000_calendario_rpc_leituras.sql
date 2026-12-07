-- ============================================================
-- Calendário acadêmico — RPCs de leitura autenticada
-- Data: 2026-12-02
--
-- Substitui a leitura administrativa da RPC pública legada por funções
-- SECURITY INVOKER. O acesso efetivo continua sendo decidido pelas RLS das
-- tabelas; não há SECURITY DEFINER nem execução para anon/service_role.
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_get_calendario_programa_auth(
    p_id_programa uuid,
    p_id_entidade uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_ciclo_ids uuid[];
    v_min_ano int;
    v_max_ano int;
    v_min_date date;
    v_max_date date;
    v_aulas jsonb;
    v_feriados jsonb;
    v_eventos jsonb;
BEGIN
    SELECT array_agg(cp.id_ciclo)
    INTO v_ciclo_ids
    FROM public.aca_ciclo_programa cp
    WHERE cp.id_programa = p_id_programa
      AND cp.id_entidade = p_id_entidade;

    IF v_ciclo_ids IS NULL OR array_length(v_ciclo_ids, 1) = 0 THEN
        RETURN jsonb_build_object('success', true, 'itens', '[]'::jsonb);
    END IF;

    SELECT jsonb_agg(
        jsonb_build_object(
            '_tipo', 'aula',
            'id', c.id,
            'data', to_char(c.dt_hora_ini AT TIME ZONE 'UTC', 'YYYY-MM-DD'),
            'hora_ini', to_char(c.dt_hora_ini AT TIME ZONE 'UTC', 'HH24:MI'),
            'hora_fim', to_char(c.dt_hora_fim AT TIME ZONE 'UTC', 'HH24:MI'),
            'dt_hora_ini', c.dt_hora_ini,
            'dt_hora_fim', c.dt_hora_fim,
            'observacao', c.observacao,
            'status', COALESCE(c.status, 'agendada'),
            'id_ciclo', c.id_ciclo,
            'ciclo_desc', COALESCE(ci.descricao, 'Ciclo'),
            'id_componente', COALESCE(c.id_componente, d_atrib.id_comp_atrib),
            'nome_componente', COALESCE(comp.nome_componente, d_atrib.nome_comp_atrib),
            'sub_turma', c.sub_turma,
            'id_aula_parceira', c.id_aula_parceira,
            'id_docente', COALESCE(c.id_docente_override, d_atrib.id_docente),
            'nome_docente', COALESCE(u_override.nome_completo, u_atrib.nome_completo),
            'is_docente_override', (c.id_docente_override IS NOT NULL)
        )
        ORDER BY c.dt_hora_ini
    )
    INTO v_aulas
    FROM public.aca_calendario c
    LEFT JOIN public.aca_ciclo ci ON ci.id = c.id_ciclo
    LEFT JOIN public.aca_componente comp ON comp.id = c.id_componente
    LEFT JOIN public.aca_docente d_override ON d_override.id = c.id_docente_override
    LEFT JOIN public.user_expandido u_override ON u_override.id = d_override.id_user_expandido
    LEFT JOIN LATERAL (
        SELECT
            admc.id_docente,
            mc.id_componente AS id_comp_atrib,
            comp_atrib.nome_componente AS nome_comp_atrib
        FROM public.aca_docente_modulo_componente_ciclo admc
        JOIN public.aca_modulo_componente mc ON mc.id = admc.id_modulo_componente
        JOIN public.aca_componente comp_atrib ON comp_atrib.id = mc.id_componente
        WHERE admc.id_ciclo = c.id_ciclo
        LIMIT 1
    ) d_atrib ON true
    LEFT JOIN public.aca_docente d_atrib_obj ON d_atrib_obj.id = d_atrib.id_docente
    LEFT JOIN public.user_expandido u_atrib ON u_atrib.id = d_atrib_obj.id_user_expandido
    WHERE c.id_entidade = p_id_entidade
      AND c.id_ciclo = ANY(v_ciclo_ids);

    SELECT
        EXTRACT(YEAR FROM MIN(c.dt_hora_ini AT TIME ZONE 'UTC'))::int,
        EXTRACT(YEAR FROM MAX(c.dt_hora_ini AT TIME ZONE 'UTC'))::int,
        MIN(c.dt_hora_ini AT TIME ZONE 'UTC')::date,
        MAX(c.dt_hora_ini AT TIME ZONE 'UTC')::date
    INTO v_min_ano, v_max_ano, v_min_date, v_max_date
    FROM public.aca_calendario c
    WHERE c.id_entidade = p_id_entidade
      AND c.id_ciclo = ANY(v_ciclo_ids);

    IF v_min_ano IS NULL THEN
        v_min_ano := EXTRACT(YEAR FROM now())::int;
        v_max_ano := v_min_ano;
        v_min_date := make_date(v_min_ano, 1, 1);
        v_max_date := make_date(v_max_ano, 12, 31);
    END IF;

    SELECT jsonb_agg(sub ORDER BY sub_data)
    INTO v_feriados
    FROM (
        SELECT
            jsonb_build_object(
                '_tipo', 'feriado',
                'id', f.id,
                'data', to_char(f.data, 'YYYY-MM-DD'),
                'nome', f.nome,
                'recorrente_anual', f.recorrente_anual,
                'is_global', COALESCE(f.is_global, false)
            ) AS sub,
            f.data AS sub_data
        FROM public.aca_feriado f
        WHERE (f.id_entidade = p_id_entidade OR f.id_entidade IS NULL OR COALESCE(f.is_global, false))
          AND f.recorrente_anual = false
          AND f.data >= make_date(v_min_ano, 1, 1)
          AND f.data <= make_date(v_max_ano, 12, 31)

        UNION ALL

        SELECT
            jsonb_build_object(
                '_tipo', 'feriado',
                'id', f.id || '_' || yr,
                'data', to_char(make_date(yr, EXTRACT(MONTH FROM f.data)::int, EXTRACT(DAY FROM f.data)::int), 'YYYY-MM-DD'),
                'nome', f.nome,
                'recorrente_anual', true,
                'is_global', COALESCE(f.is_global, false)
            ) AS sub,
            make_date(yr, EXTRACT(MONTH FROM f.data)::int, EXTRACT(DAY FROM f.data)::int) AS sub_data
        FROM public.aca_feriado f
        CROSS JOIN generate_series(v_min_ano, v_max_ano) AS yr
        WHERE (f.id_entidade = p_id_entidade OR f.id_entidade IS NULL OR COALESCE(f.is_global, false))
          AND f.recorrente_anual = true
    ) sub_q;

    SELECT jsonb_agg(
        jsonb_build_object(
            '_tipo', 'evento',
            'id', e.id,
            'nome_evento', e.nome_evento,
            'data_inicio', to_char(e.data_inicio, 'YYYY-MM-DD'),
            'data_fim', to_char(e.data_fim, 'YYYY-MM-DD'),
            'descricao', e.descricao
        )
        ORDER BY e.data_inicio
    )
    INTO v_eventos
    FROM public.aca_evento e
    WHERE e.id_entidade = p_id_entidade
      AND e.data_fim >= v_min_date
      AND e.data_inicio <= v_max_date;

    RETURN jsonb_build_object(
        'success', true,
        'itens', COALESCE(v_aulas, '[]'::jsonb)
              || COALESCE(v_feriados, '[]'::jsonb)
              || COALESCE(v_eventos, '[]'::jsonb)
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.aca_get_feriados_calendario(
    p_id_entidade uuid,
    p_ano integer DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_itens jsonb;
BEGIN
    SELECT COALESCE(jsonb_agg(to_jsonb(f) ORDER BY f.data), '[]'::jsonb)
    INTO v_itens
    FROM public.aca_feriado f
    WHERE (f.id_entidade = p_id_entidade OR f.id_entidade IS NULL OR COALESCE(f.is_global, false))
      AND (
          p_ano IS NULL
          OR f.recorrente_anual = true
          OR (f.data >= make_date(p_ano, 1, 1) AND f.data <= make_date(p_ano, 12, 31))
      );

    RETURN jsonb_build_object('success', true, 'itens', v_itens);
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.aca_get_eventos_calendario(
    p_id_entidade uuid,
    p_ano integer DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_itens jsonb;
BEGIN
    SELECT COALESCE(jsonb_agg(to_jsonb(e) ORDER BY e.data_inicio), '[]'::jsonb)
    INTO v_itens
    FROM public.aca_evento e
    WHERE e.id_entidade = p_id_entidade
      AND (
          p_ano IS NULL
          OR (e.data_inicio <= make_date(p_ano, 12, 31) AND e.data_fim >= make_date(p_ano, 1, 1))
      );

    RETURN jsonb_build_object('success', true, 'itens', v_itens);
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.aca_get_opcoes_aula(
    p_id_entidade uuid,
    p_id_ciclo uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_id_modulo uuid;
    v_componentes jsonb := '[]'::jsonb;
    v_atribuicoes jsonb := '[]'::jsonb;
    v_docentes jsonb := '[]'::jsonb;
BEGIN
    IF p_id_ciclo IS NOT NULL THEN
        SELECT c.id_modulo
        INTO v_id_modulo
        FROM public.aca_ciclo c
        WHERE c.id = p_id_ciclo
          AND c.id_entidade = p_id_entidade;

        IF v_id_modulo IS NOT NULL THEN
            SELECT COALESCE(jsonb_agg(
                jsonb_build_object(
                    'id', c.id,
                    'id_modulo_componente', mc.id,
                    'nome_componente', c.nome_componente,
                    'carga_horaria', mc.carga_horaria,
                    'label_enriquecido', CASE
                        WHEN mc.carga_horaria IS NOT NULL
                            THEN c.nome_componente || ' (' || mc.carga_horaria || 'h)'
                        ELSE c.nome_componente
                    END
                ) ORDER BY c.nome_componente
            ), '[]'::jsonb)
            INTO v_componentes
            FROM public.aca_modulo_componente mc
            JOIN public.aca_componente c ON c.id = mc.id_componente
            WHERE mc.id_modulo = v_id_modulo
              AND mc.id_entidade = p_id_entidade;
        END IF;

        SELECT COALESCE(jsonb_agg(
            jsonb_build_object(
                'id', admc.id,
                'id_ciclo', admc.id_ciclo,
                'id_modulo_componente', admc.id_modulo_componente,
                'id_componente', mc.id_componente,
                'id_docente', admc.id_docente,
                'tipo', admc.tipo
            ) ORDER BY admc.id
        ), '[]'::jsonb)
        INTO v_atribuicoes
        FROM public.aca_docente_modulo_componente_ciclo admc
        JOIN public.aca_modulo_componente mc ON mc.id = admc.id_modulo_componente
        WHERE admc.id_ciclo = p_id_ciclo
          AND mc.id_entidade = p_id_entidade;
    END IF;

    IF jsonb_array_length(v_componentes) = 0 THEN
        SELECT COALESCE(jsonb_agg(
            jsonb_build_object(
                'id', c.id,
                'nome_componente', c.nome_componente,
                'label_enriquecido', c.nome_componente
            ) ORDER BY c.nome_componente
        ), '[]'::jsonb)
        INTO v_componentes
        FROM public.aca_componente c
        WHERE c.id_entidade = p_id_entidade;
    END IF;

    SELECT COALESCE(jsonb_agg(
        jsonb_build_object(
            'id', d.id,
            'nome', COALESCE(u.nome_completo, 'Docente'),
            'email', COALESCE(u.email, '')
        ) ORDER BY COALESCE(u.nome_completo, 'Docente'), d.id
    ), '[]'::jsonb)
    INTO v_docentes
    FROM public.aca_docente d
    LEFT JOIN public.user_expandido u ON u.id = d.id_user_expandido
    WHERE d.id_entidade = p_id_entidade;

    RETURN jsonb_build_object(
        'success', true,
        'componentes', v_componentes,
        'docentes', v_docentes,
        'atribuicoes', v_atribuicoes
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

REVOKE ALL ON FUNCTION public.aca_get_calendario_programa_auth(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_calendario_programa_auth(uuid, uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.aca_get_feriados_calendario(uuid, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_feriados_calendario(uuid, integer) TO authenticated;

REVOKE ALL ON FUNCTION public.aca_get_eventos_calendario(uuid, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_eventos_calendario(uuid, integer) TO authenticated;

REVOKE ALL ON FUNCTION public.aca_get_opcoes_aula(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_opcoes_aula(uuid, uuid) TO authenticated;
