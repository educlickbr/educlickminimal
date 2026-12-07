-- ============================================================
-- RPC: aca_get_programacao_dashboard
-- Data: 2026-12-03
-- Descrição: Retorna indicadores agregados do módulo de
--            Programação de Atividades (repositório por tipo,
--            blocos, distribuições, visibilidade operacional
--            no programa selecionado e catálogo para PDF).
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_get_programacao_dashboard(
    p_id_entidade UUID,
    p_id_programa UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_total_conteudos INT := 0;
    v_materiais INT := 0;
    v_atividades INT := 0;
    v_avaliacoes INT := 0;
    v_total_blocos INT := 0;
    v_total_distribuicoes INT := 0;
    v_regras_operacionais INT := 0;
    v_regras_visiveis INT := 0;
    v_regras_ocultas INT := 0;
    v_regras_destaque INT := 0;
    v_top_blocos JSONB := '[]'::jsonb;
    v_por_escopo_dist JSONB := '[]'::jsonb;
    v_lista_conteudos JSONB := '[]'::jsonb;
BEGIN
    -- Totais de conteúdos ativos no repositório
    SELECT
        COUNT(*)::int,
        COUNT(*) FILTER (WHERE c.tipo::text = 'material')::int,
        COUNT(*) FILTER (WHERE c.tipo::text = 'atividade')::int,
        COUNT(*) FILTER (WHERE c.tipo::text = 'avaliacao')::int
    INTO
        v_total_conteudos,
        v_materiais,
        v_atividades,
        v_avaliacoes
    FROM public.lms_conteudo c
    WHERE c.id_entidade = p_id_entidade
      AND COALESCE(c.ativo, true) = true;

    -- Blocos ativos
    SELECT COUNT(*)::int
    INTO v_total_blocos
    FROM public.lms_bloco b
    WHERE b.id_entidade = p_id_entidade
      AND COALESCE(b.ativo, true) = true;

    -- Distribuições blueprint ativas
    SELECT COUNT(*)::int
    INTO v_total_distribuicoes
    FROM public.lms_distribuicao d
    WHERE d.id_entidade = p_id_entidade
      AND COALESCE(d.ativo, true) = true;

    -- Regras operacionais de currículo (geral da entidade ou filtradas por programa)
    SELECT
        COUNT(*)::int,
        COUNT(*) FILTER (WHERE COALESCE(o.ativo, true) = true)::int,
        COUNT(*) FILTER (WHERE COALESCE(o.ativo, true) = false)::int,
        COUNT(*) FILTER (WHERE COALESCE(o.destaque, false) = true)::int
    INTO
        v_regras_operacionais,
        v_regras_visiveis,
        v_regras_ocultas,
        v_regras_destaque
    FROM public.lms_conteudo_operacional o
    WHERE o.id_entidade = p_id_entidade
      AND (p_id_programa IS NULL OR o.id_programa = p_id_programa);

    -- Top blocos por volume de conteúdos
    WITH bloco_agg AS (
        SELECT
            b.id AS id_bloco,
            b.titulo,
            COALESCE(b.cor_ident, '') AS cor_ident,
            COUNT(DISTINCT cb.id_conteudo) FILTER (
                WHERE COALESCE(c.ativo, true) = true
            )::int AS total_conteudos
        FROM public.lms_bloco b
        LEFT JOIN public.lms_conteudo_bloco cb ON cb.id_bloco = b.id
        LEFT JOIN public.lms_conteudo c ON c.id = cb.id_conteudo AND c.id_entidade = p_id_entidade
        WHERE b.id_entidade = p_id_entidade
          AND COALESCE(b.ativo, true) = true
        GROUP BY b.id, b.titulo, b.cor_ident
        ORDER BY total_conteudos DESC, b.titulo ASC
        LIMIT 6
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_bloco', ba.id_bloco,
                'titulo', ba.titulo,
                'cor_ident', ba.cor_ident,
                'total_conteudos', ba.total_conteudos
            )
            ORDER BY ba.total_conteudos DESC, ba.titulo ASC
        ),
        '[]'::jsonb
    )
    INTO v_top_blocos
    FROM bloco_agg ba;

    -- Distribuição blueprint por nível
    WITH dist_raw AS (
        SELECT
            CASE
                WHEN d.id_componente IS NOT NULL THEN 'Componente'
                WHEN d.id_modulo IS NOT NULL THEN 'Módulo'
                WHEN d.id_curso IS NOT NULL THEN 'Curso'
                WHEN d.id_area IS NOT NULL THEN 'Área'
                ELSE 'Outro'
            END AS escopo,
            CASE
                WHEN d.id_componente IS NOT NULL THEN 4
                WHEN d.id_modulo IS NOT NULL THEN 3
                WHEN d.id_curso IS NOT NULL THEN 2
                WHEN d.id_area IS NOT NULL THEN 1
                ELSE 5
            END AS ord
        FROM public.lms_distribuicao d
        WHERE d.id_entidade = p_id_entidade
          AND COALESCE(d.ativo, true) = true
    ),
    dist_agg AS (
        SELECT dr.escopo, MIN(dr.ord) AS ord, COUNT(*)::int AS total
        FROM dist_raw dr
        GROUP BY dr.escopo
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'escopo', da.escopo,
                'total', da.total
            )
            ORDER BY da.ord ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_escopo_dist
    FROM dist_agg da;

    -- Catálogo resumido de conteúdos para exportação PDF
    WITH cont_blocos AS (
        SELECT
            cb.id_conteudo,
            STRING_AGG(DISTINCT b.titulo, ', ' ORDER BY b.titulo) AS blocos_nomes
        FROM public.lms_conteudo_bloco cb
        JOIN public.lms_bloco b ON b.id = cb.id_bloco
        WHERE b.id_entidade = p_id_entidade
          AND COALESCE(b.ativo, true) = true
        GROUP BY cb.id_conteudo
    ),
    cont_rows AS (
        SELECT
            c.id,
            c.titulo,
            c.tipo::text AS tipo,
            (c.id_arquivo IS NOT NULL) AS tem_arquivo,
            (NULLIF(TRIM(COALESCE(c.url, '')), '') IS NOT NULL) AS tem_url,
            COALESCE(cb.blocos_nomes, '') AS blocos,
            COALESCE(ue.nome_completo, '') AS autor,
            c.criado_em
        FROM public.lms_conteudo c
        LEFT JOIN cont_blocos cb ON cb.id_conteudo = c.id
        LEFT JOIN public.user_expandido ue ON ue.id = c.criado_por
        WHERE c.id_entidade = p_id_entidade
          AND COALESCE(c.ativo, true) = true
        ORDER BY c.criado_em DESC, c.titulo ASC
        LIMIT 120
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id', cr.id,
                'titulo', cr.titulo,
                'tipo', cr.tipo,
                'tem_arquivo', cr.tem_arquivo,
                'tem_url', cr.tem_url,
                'blocos', cr.blocos,
                'autor', cr.autor,
                'criado_em', cr.criado_em
            )
            ORDER BY cr.criado_em DESC, cr.titulo ASC
        ),
        '[]'::jsonb
    )
    INTO v_lista_conteudos
    FROM cont_rows cr;

    RETURN jsonb_build_object(
        'success', true,
        'resumo', jsonb_build_object(
            'total_conteudos', v_total_conteudos,
            'materiais', v_materiais,
            'atividades', v_atividades,
            'avaliacoes', v_avaliacoes,
            'total_blocos', v_total_blocos,
            'total_distribuicoes', v_total_distribuicoes,
            'regras_operacionais', v_regras_operacionais,
            'regras_visiveis', v_regras_visiveis,
            'regras_ocultas', v_regras_ocultas,
            'regras_destaque', v_regras_destaque
        ),
        'top_blocos', v_top_blocos,
        'por_escopo_dist', v_por_escopo_dist,
        'lista_conteudos', v_lista_conteudos
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object(
        'success', false,
        'message', SQLERRM
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_get_programacao_dashboard(UUID, UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_programacao_dashboard(UUID, UUID)
    TO authenticated;
