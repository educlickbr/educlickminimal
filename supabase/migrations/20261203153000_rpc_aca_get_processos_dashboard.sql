-- ============================================================
-- RPC: aca_get_processos_dashboard
-- Data: 2026-12-03
-- Descrição: Retorna indicadores agregados de Processos Seletivos
--            (funil de etapas Dados/Documentação/Candidatura,
--             inscritos por área e por programa, e processos abertos)
--            para o dashboard lateral e relatório PDF.
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_get_processos_dashboard(
    p_id_entidade UUID,
    p_ano_semestre TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_total INTEGER := 0;
    v_aprovados INTEGER := 0;
    v_pendentes INTEGER := 0;
    v_reprovados INTEGER := 0;
    v_taxa_aprovacao NUMERIC := 0;
    v_ultimos_7_dias INTEGER := 0;
    v_processos_abertos_count INTEGER := 0;
    v_semestre_ref TEXT := NULL;
    v_funil JSONB := '[]'::jsonb;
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

    -- Semestre de referência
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

    -- Totais e funil de avaliação
    WITH base AS (
        SELECT
            ins.id,
            ins.criado_em,
            COALESCE(ins.status_dados, 'pendente') AS status_dados,
            COALESCE(ins.status_documentacao, 'pendente') AS status_documentacao,
            COALESCE(ins.status_candidatura, 'pendente') AS status_candidatura,
            prog.id AS id_programa,
            prog.descricao AS programa_descricao,
            prog.id_area,
            COALESCE(a.nome_area, 'Sem área') AS nome_area
        FROM public.aca_processo_seletivo_inscricoes ins
        JOIN public.aca_processo_seletivo ps
            ON ps.id = ins.id_processo
           AND ps.id_entidade = p_id_entidade
        JOIN public.aca_programa prog
            ON prog.id = ins.id_programa
           AND prog.id_entidade = p_id_entidade
        LEFT JOIN public.aca_area a ON a.id = prog.id_area
        WHERE ins.id_entidade = p_id_entidade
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
    )
    SELECT
        COUNT(*)::INTEGER,
        COUNT(*) FILTER (WHERE status_candidatura = 'aprovado')::INTEGER,
        COUNT(*) FILTER (WHERE status_candidatura = 'pendente')::INTEGER,
        COUNT(*) FILTER (WHERE status_candidatura = 'reprovado')::INTEGER,
        COUNT(*) FILTER (WHERE criado_em >= NOW() - INTERVAL '7 days')::INTEGER,
        jsonb_build_array(
            jsonb_build_object(
                'etapa', 'Dados',
                'aprovados', COUNT(*) FILTER (WHERE status_dados = 'aprovado')::INTEGER,
                'pendentes', COUNT(*) FILTER (WHERE status_dados = 'pendente')::INTEGER,
                'reprovados', COUNT(*) FILTER (WHERE status_dados = 'reprovado')::INTEGER
            ),
            jsonb_build_object(
                'etapa', 'Documentação',
                'aprovados', COUNT(*) FILTER (WHERE status_documentacao = 'aprovado')::INTEGER,
                'pendentes', COUNT(*) FILTER (WHERE status_documentacao = 'pendente')::INTEGER,
                'reprovados', COUNT(*) FILTER (WHERE status_documentacao = 'reprovado')::INTEGER
            ),
            jsonb_build_object(
                'etapa', 'Candidatura',
                'aprovados', COUNT(*) FILTER (WHERE status_candidatura = 'aprovado')::INTEGER,
                'pendentes', COUNT(*) FILTER (WHERE status_candidatura = 'pendente')::INTEGER,
                'reprovados', COUNT(*) FILTER (WHERE status_candidatura = 'reprovado')::INTEGER
            )
        )
    INTO
        v_total,
        v_aprovados,
        v_pendentes,
        v_reprovados,
        v_ultimos_7_dias,
        v_funil
    FROM base;

    IF v_total > 0 THEN
        v_taxa_aprovacao := ROUND((v_aprovados::NUMERIC / v_total::NUMERIC) * 100, 1);
    END IF;

    -- Inscritos por área
    WITH base_area AS (
        SELECT
            prog.id_area,
            COALESCE(a.nome_area, 'Sem área') AS nome_area,
            COUNT(ins.id)::INTEGER AS total_inscricoes,
            COUNT(ins.id) FILTER (WHERE COALESCE(ins.status_candidatura, 'pendente') = 'aprovado')::INTEGER AS aprovados,
            COUNT(ins.id) FILTER (WHERE COALESCE(ins.status_candidatura, 'pendente') = 'pendente')::INTEGER AS pendentes
        FROM public.aca_processo_seletivo_inscricoes ins
        JOIN public.aca_programa prog
            ON prog.id = ins.id_programa
           AND prog.id_entidade = p_id_entidade
        LEFT JOIN public.aca_area a ON a.id = prog.id_area
        WHERE ins.id_entidade = p_id_entidade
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
        GROUP BY prog.id_area, a.nome_area
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_area', ba.id_area,
                'nome_area', ba.nome_area,
                'total_inscricoes', ba.total_inscricoes,
                'aprovados', ba.aprovados,
                'pendentes', ba.pendentes
            )
            ORDER BY ba.total_inscricoes DESC, ba.nome_area ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_area
    FROM base_area ba;

    -- Inscritos por programa
    WITH base_prog AS (
        SELECT
            prog.id AS id_programa,
            prog.descricao AS nome_programa,
            COALESCE(a.nome_area, 'Sem área') AS nome_area,
            COUNT(ins.id)::INTEGER AS total_inscricoes,
            COUNT(ins.id) FILTER (WHERE COALESCE(ins.status_candidatura, 'pendente') = 'aprovado')::INTEGER AS aprovados,
            COUNT(ins.id) FILTER (WHERE COALESCE(ins.status_candidatura, 'pendente') = 'pendente')::INTEGER AS pendentes
        FROM public.aca_processo_seletivo_inscricoes ins
        JOIN public.aca_programa prog
            ON prog.id = ins.id_programa
           AND prog.id_entidade = p_id_entidade
        LEFT JOIN public.aca_area a ON a.id = prog.id_area
        WHERE ins.id_entidade = p_id_entidade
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
        GROUP BY prog.id, prog.descricao, a.nome_area
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_programa', bp.id_programa,
                'nome_programa', bp.nome_programa,
                'nome_area', bp.nome_area,
                'total_inscricoes', bp.total_inscricoes,
                'aprovados', bp.aprovados,
                'pendentes', bp.pendentes
            )
            ORDER BY bp.total_inscricoes DESC, bp.nome_programa ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_programa
    FROM base_prog bp;

    -- Processos seletivos em andamento (abertos)
    WITH proc_counts AS (
        SELECT
            id_processo,
            COUNT(*)::INTEGER AS total_inscritos
        FROM public.aca_processo_seletivo_inscricoes
        WHERE id_entidade = p_id_entidade
        GROUP BY id_processo
    )
    SELECT
        COUNT(*)::INTEGER,
        COALESCE(
            jsonb_agg(
                jsonb_build_object(
                    'id', ps.id,
                    'nome_processo', ps.nome_processo,
                    'programa_descricao', prog.descricao,
                    'nome_area', COALESCE(a.nome_area, 'Sem área'),
                    'data_inicio', ps.data_inicio,
                    'data_fim', ps.data_fim,
                    'total_inscritos', COALESCE(pc.total_inscritos, 0)
                )
                ORDER BY ps.data_fim ASC NULLS LAST
            ),
            '[]'::jsonb
        )
    INTO v_processos_abertos_count, v_processos_abertos
    FROM public.aca_processo_seletivo ps
    JOIN public.aca_programa prog
        ON prog.id = ps.id_programa
       AND prog.id_entidade = p_id_entidade
    LEFT JOIN public.aca_area a ON a.id = prog.id_area
    LEFT JOIN proc_counts pc ON pc.id_processo = ps.id
    WHERE ps.id_entidade = p_id_entidade
      AND ps.data_inicio IS NOT NULL
      AND ps.data_fim IS NOT NULL
      AND NOW() BETWEEN ps.data_inicio AND ps.data_fim;

    RETURN jsonb_build_object(
        'success', true,
        'semestre_referencia', v_semestre_ref,
        'resumo', jsonb_build_object(
            'total_inscricoes', v_total,
            'aprovados', v_aprovados,
            'pendentes', v_pendentes,
            'reprovados', v_reprovados,
            'taxa_aprovacao', v_taxa_aprovacao,
            'ultimos_7_dias', v_ultimos_7_dias,
            'processos_abertos', v_processos_abertos_count
        ),
        'funil', v_funil,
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

REVOKE ALL ON FUNCTION public.aca_get_processos_dashboard(UUID, TEXT)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_processos_dashboard(UUID, TEXT)
    TO authenticated;
