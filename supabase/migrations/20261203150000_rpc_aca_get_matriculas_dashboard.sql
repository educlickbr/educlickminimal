-- ============================================================
-- RPC: aca_get_matriculas_dashboard
-- Data: 2026-12-03
-- Descrição: Retorna indicadores agregados (KPIs) das matrículas
--            de uma entidade, com quebra por status e por área,
--            para alimentar o painel lateral da página /matriculas.
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_get_matriculas_dashboard(
    p_id_entidade UUID,
    p_ano_semestre TEXT DEFAULT NULL,
    p_id_turma UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_total INTEGER := 0;
    v_ativas INTEGER := 0;
    v_inativas INTEGER := 0;
    v_canceladas INTEGER := 0;
    v_ultimos_30_dias INTEGER := 0;
    v_total_turmas INTEGER := 0;
    v_percentual_ativas NUMERIC := 0;
    v_semestre_ref TEXT := NULL;
    v_por_area JSONB := '[]'::jsonb;
BEGIN
    IF p_id_entidade IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Entidade não informada'
        );
    END IF;

    -- Totais gerais (respeitando filtros opcionais de semestre e turma)
    WITH base AS (
        SELECT
            m.id,
            m.status,
            m.criado_em,
            prog.id AS id_programa,
            prog.id_area,
            COALESCE(a.nome_area, 'Sem área') AS nome_area
        FROM public.aca_matricula m
        JOIN public.aca_programa prog
            ON prog.id = m.id_programa
           AND prog.id_entidade = p_id_entidade
        LEFT JOIN public.aca_area a
            ON a.id = prog.id_area
        WHERE m.id_entidade = p_id_entidade
          AND (
              p_ano_semestre IS NULL
              OR EXISTS (
                  SELECT 1
                  FROM public.aca_ciclo_programa cp
                  JOIN public.aca_ciclo c ON c.id = cp.id_ciclo
                  WHERE cp.id_programa = prog.id
                    AND c.ano_semestre = p_ano_semestre
              )
          )
          AND (
              p_id_turma IS NULL
              OR EXISTS (
                  SELECT 1
                  FROM public.aca_ciclo_programa cp
                  WHERE cp.id_programa = prog.id
                    AND cp.id_ciclo = p_id_turma
              )
          )
    )
    SELECT
        COUNT(*)::INTEGER,
        COUNT(*) FILTER (WHERE status = 'ativa')::INTEGER,
        COUNT(*) FILTER (WHERE status = 'inativa')::INTEGER,
        COUNT(*) FILTER (WHERE status = 'cancelada')::INTEGER,
        COUNT(*) FILTER (WHERE criado_em >= NOW() - INTERVAL '30 days')::INTEGER
    INTO
        v_total,
        v_ativas,
        v_inativas,
        v_canceladas,
        v_ultimos_30_dias
    FROM base;

    IF v_total > 0 THEN
        v_percentual_ativas := ROUND((v_ativas::NUMERIC / v_total::NUMERIC) * 100, 1);
    END IF;

    -- Total de turmas distintas com matrículas no escopo
    SELECT COUNT(DISTINCT cp.id_ciclo)::INTEGER
    INTO v_total_turmas
    FROM public.aca_matricula m
    JOIN public.aca_programa prog
        ON prog.id = m.id_programa
       AND prog.id_entidade = p_id_entidade
    JOIN public.aca_ciclo_programa cp
        ON cp.id_programa = prog.id
    JOIN public.aca_ciclo c
        ON c.id = cp.id_ciclo
    WHERE m.id_entidade = p_id_entidade
      AND (p_ano_semestre IS NULL OR c.ano_semestre = p_ano_semestre)
      AND (p_id_turma IS NULL OR cp.id_ciclo = p_id_turma);

    -- Semestre de referência para o cabeçalho do painel
    IF p_ano_semestre IS NOT NULL THEN
        v_semestre_ref := p_ano_semestre;
    ELSE
        SELECT c.ano_semestre
        INTO v_semestre_ref
        FROM public.aca_ciclo c
        WHERE c.id_entidade = p_id_entidade
          AND c.ano_semestre IS NOT NULL
        ORDER BY c.data_ini DESC NULLS LAST, c.ano_semestre DESC
        LIMIT 1;
    END IF;

    -- Quebra por área acadêmica
    WITH area_stats AS (
        SELECT
            a.id AS id_area,
            COALESCE(a.nome_area, 'Sem área') AS nome_area,
            COUNT(m.id)::INTEGER AS total_matriculas,
            COUNT(m.id) FILTER (WHERE m.status = 'ativa')::INTEGER AS total_ativas,
            (
                SELECT COUNT(DISTINCT cp.id_ciclo)::INTEGER
                FROM public.aca_programa p2
                JOIN public.aca_ciclo_programa cp ON cp.id_programa = p2.id
                JOIN public.aca_ciclo c2 ON c2.id = cp.id_ciclo
                WHERE p2.id_entidade = p_id_entidade
                  AND (
                      (a.id IS NOT NULL AND p2.id_area = a.id)
                      OR (a.id IS NULL AND p2.id_area IS NULL)
                  )
                  AND (p_ano_semestre IS NULL OR c2.ano_semestre = p_ano_semestre)
                  AND (p_id_turma IS NULL OR cp.id_ciclo = p_id_turma)
            ) AS total_turmas
        FROM public.aca_matricula m
        JOIN public.aca_programa prog
            ON prog.id = m.id_programa
           AND prog.id_entidade = p_id_entidade
        LEFT JOIN public.aca_area a
            ON a.id = prog.id_area
        WHERE m.id_entidade = p_id_entidade
          AND (
              p_ano_semestre IS NULL
              OR EXISTS (
                  SELECT 1
                  FROM public.aca_ciclo_programa cp
                  JOIN public.aca_ciclo c ON c.id = cp.id_ciclo
                  WHERE cp.id_programa = prog.id
                    AND c.ano_semestre = p_ano_semestre
              )
          )
          AND (
              p_id_turma IS NULL
              OR EXISTS (
                  SELECT 1
                  FROM public.aca_ciclo_programa cp
                  WHERE cp.id_programa = prog.id
                    AND cp.id_ciclo = p_id_turma
              )
          )
        GROUP BY a.id, a.nome_area
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_area', s.id_area,
                'nome_area', s.nome_area,
                'total_matriculas', s.total_matriculas,
                'total_ativas', s.total_ativas,
                'total_turmas', s.total_turmas
            )
            ORDER BY s.total_matriculas DESC, s.nome_area ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_area
    FROM area_stats s;

    RETURN jsonb_build_object(
        'success', true,
        'semestre_referencia', v_semestre_ref,
        'resumo', jsonb_build_object(
            'total_matriculas', v_total,
            'total_ativas', v_ativas,
            'total_inativas', v_inativas,
            'total_canceladas', v_canceladas,
            'percentual_ativas', v_percentual_ativas,
            'ultimos_30_dias', v_ultimos_30_dias,
            'total_turmas', v_total_turmas
        ),
        'por_area', v_por_area
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object(
        'success', false,
        'message', SQLERRM
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_get_matriculas_dashboard(UUID, TEXT, UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_matriculas_dashboard(UUID, TEXT, UUID)
    TO authenticated;
