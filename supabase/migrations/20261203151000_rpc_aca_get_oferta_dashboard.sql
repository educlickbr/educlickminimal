-- ============================================================
-- RPC: aca_get_oferta_dashboard
-- Data: 2026-12-03
-- Descrição: Retorna panorama agregado da Oferta Acadêmica
--            (totais estruturais, alunos/programas por área,
--             alunos/ciclos por programa e processos abertos)
--            para o dashboard lateral e relatório PDF.
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_get_oferta_dashboard(
    p_id_entidade UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_areas INTEGER := 0;
    v_componentes INTEGER := 0;
    v_modulos INTEGER := 0;
    v_cursos INTEGER := 0;
    v_ciclos INTEGER := 0;
    v_programas INTEGER := 0;
    v_total_matriculas INTEGER := 0;
    v_matriculas_ativas INTEGER := 0;
    v_por_area JSONB := '[]'::jsonb;
    v_por_programa JSONB := '[]'::jsonb;
    v_processos_abertos JSONB := '[]'::jsonb;
BEGIN
    IF p_id_entidade IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Entidade não informada'
        );
    END IF;

    SELECT COUNT(*)::INTEGER INTO v_areas
    FROM public.aca_area
    WHERE id_entidade = p_id_entidade;

    SELECT COUNT(*)::INTEGER INTO v_componentes
    FROM public.aca_componente
    WHERE id_entidade = p_id_entidade;

    SELECT COUNT(*)::INTEGER INTO v_modulos
    FROM public.aca_modulo
    WHERE id_entidade = p_id_entidade;

    SELECT COUNT(*)::INTEGER INTO v_cursos
    FROM public.aca_curso
    WHERE id_entidade = p_id_entidade;

    SELECT COUNT(*)::INTEGER INTO v_ciclos
    FROM public.aca_ciclo
    WHERE id_entidade = p_id_entidade;

    SELECT COUNT(*)::INTEGER INTO v_programas
    FROM public.aca_programa
    WHERE id_entidade = p_id_entidade;

    SELECT
        COUNT(*)::INTEGER,
        COUNT(*) FILTER (WHERE m.status = 'ativa')::INTEGER
    INTO v_total_matriculas, v_matriculas_ativas
    FROM public.aca_matricula m
    WHERE m.id_entidade = p_id_entidade;

    -- Quebra por Área: cursos, programas e alunos matriculados
    WITH area_cursos AS (
        SELECT id_area, COUNT(*)::INTEGER AS qtd_cursos
        FROM public.aca_curso
        WHERE id_entidade = p_id_entidade AND id_area IS NOT NULL
        GROUP BY id_area
    ),
    area_programas AS (
        SELECT id_area, COUNT(*)::INTEGER AS qtd_programas
        FROM public.aca_programa
        WHERE id_entidade = p_id_entidade AND id_area IS NOT NULL
        GROUP BY id_area
    ),
    area_matriculas AS (
        SELECT
            prog.id_area,
            COUNT(m.id)::INTEGER AS total_matriculas,
            COUNT(m.id) FILTER (WHERE m.status = 'ativa')::INTEGER AS matriculas_ativas
        FROM public.aca_matricula m
        JOIN public.aca_programa prog
            ON prog.id = m.id_programa
           AND prog.id_entidade = p_id_entidade
        WHERE m.id_entidade = p_id_entidade
          AND prog.id_area IS NOT NULL
        GROUP BY prog.id_area
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_area', a.id,
                'nome_area', a.nome_area,
                'total_cursos', COALESCE(ac.qtd_cursos, 0),
                'total_programas', COALESCE(ap.qtd_programas, 0),
                'total_matriculas', COALESCE(am.total_matriculas, 0),
                'matriculas_ativas', COALESCE(am.matriculas_ativas, 0)
            )
            ORDER BY COALESCE(am.matriculas_ativas, 0) DESC,
                     COALESCE(ap.qtd_programas, 0) DESC,
                     a.nome_area ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_area
    FROM public.aca_area a
    LEFT JOIN area_cursos ac ON ac.id_area = a.id
    LEFT JOIN area_programas ap ON ap.id_area = a.id
    LEFT JOIN area_matriculas am ON am.id_area = a.id
    WHERE a.id_entidade = p_id_entidade;

    -- Quebra por Programa (Oferta): área, ciclos vinculados, gratuito/pago e alunos
    WITH prog_ciclos AS (
        SELECT id_programa, COUNT(DISTINCT id_ciclo)::INTEGER AS total_ciclos
        FROM public.aca_ciclo_programa
        WHERE id_entidade = p_id_entidade
        GROUP BY id_programa
    ),
    prog_matriculas AS (
        SELECT
            id_programa,
            COUNT(*)::INTEGER AS total_matriculas,
            COUNT(*) FILTER (WHERE status = 'ativa')::INTEGER AS matriculas_ativas
        FROM public.aca_matricula
        WHERE id_entidade = p_id_entidade
        GROUP BY id_programa
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_programa', p.id,
                'descricao', p.descricao,
                'nome_area', COALESCE(a.nome_area, 'Sem área'),
                'nome_curso', c.nome_curso,
                'gratuito', COALESCE(p.gratuito, true),
                'exige_processo_seletivo', COALESCE(p.exige_processo_seletivo, false),
                'total_ciclos', COALESCE(pc.total_ciclos, 0),
                'total_matriculas', COALESCE(pm.total_matriculas, 0),
                'matriculas_ativas', COALESCE(pm.matriculas_ativas, 0)
            )
            ORDER BY COALESCE(pm.matriculas_ativas, 0) DESC,
                     COALESCE(pc.total_ciclos, 0) DESC,
                     p.descricao ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_programa
    FROM public.aca_programa p
    LEFT JOIN public.aca_area a ON a.id = p.id_area
    LEFT JOIN public.aca_curso c ON c.id = p.id_curso
    LEFT JOIN prog_ciclos pc ON pc.id_programa = p.id
    LEFT JOIN prog_matriculas pm ON pm.id_programa = p.id
    WHERE p.id_entidade = p_id_entidade;

    -- Processos Seletivos e Matrículas abertos no momento
    WITH proc_inscricoes AS (
        SELECT id_processo, COUNT(*)::INTEGER AS total_inscritos
        FROM public.aca_processo_seletivo_inscricoes
        WHERE id_entidade = p_id_entidade
        GROUP BY id_processo
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id', ps.id,
                'nome_processo', ps.nome_processo,
                'id_programa', ps.id_programa,
                'programa_descricao', prog.descricao,
                'nome_area', COALESCE(a.nome_area, 'Sem área'),
                'data_inicio', ps.data_inicio,
                'data_fim', ps.data_fim,
                'matricula_inicio', ps.matricula_inicio,
                'matricula_fim', ps.matricula_fim,
                'inscricao_aberta', (
                    ps.data_inicio IS NOT NULL
                    AND ps.data_fim IS NOT NULL
                    AND NOW() BETWEEN ps.data_inicio AND ps.data_fim
                ),
                'matricula_aberta', (
                    ps.matricula_inicio IS NOT NULL
                    AND ps.matricula_fim IS NOT NULL
                    AND NOW() BETWEEN ps.matricula_inicio AND ps.matricula_fim
                ),
                'total_inscritos', COALESCE(pi.total_inscritos, 0)
            )
            ORDER BY ps.data_fim ASC NULLS LAST, ps.nome_processo ASC
        ),
        '[]'::jsonb
    )
    INTO v_processos_abertos
    FROM public.aca_processo_seletivo ps
    JOIN public.aca_programa prog
        ON prog.id = ps.id_programa
       AND prog.id_entidade = p_id_entidade
    LEFT JOIN public.aca_area a ON a.id = prog.id_area
    LEFT JOIN proc_inscricoes pi ON pi.id_processo = ps.id
    WHERE ps.id_entidade = p_id_entidade
      AND (
          (ps.data_inicio IS NOT NULL AND ps.data_fim IS NOT NULL AND NOW() BETWEEN ps.data_inicio AND ps.data_fim)
          OR (ps.matricula_inicio IS NOT NULL AND ps.matricula_fim IS NOT NULL AND NOW() BETWEEN ps.matricula_inicio AND ps.matricula_fim)
      );

    RETURN jsonb_build_object(
        'success', true,
        'resumo', jsonb_build_object(
            'areas', v_areas,
            'componentes', v_componentes,
            'modulos', v_modulos,
            'cursos', v_cursos,
            'ciclos', v_ciclos,
            'programas', v_programas,
            'total_matriculas', v_total_matriculas,
            'matriculas_ativas', v_matriculas_ativas
        ),
        'por_area', v_por_area,
        'por_programa', v_por_programa,
        'processos_abertos', v_processos_abertos
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object(
        'success', false,
        'message', SQLERRM
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_get_oferta_dashboard(UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_oferta_dashboard(UUID)
    TO authenticated;
