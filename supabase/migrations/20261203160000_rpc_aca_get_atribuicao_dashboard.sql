-- ============================================================
-- RPC: aca_get_atribuicao_dashboard
-- Data: 2026-12-03
-- Descrição: Retorna panorama agregado de Atribuição Docente
--            (cobertura de componentes nos ciclos, papéis titular/
--             substituto/auxiliar, carga por docente, cobertura por
--             programa e escala completa para exportação PDF).
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_get_atribuicao_dashboard(
    p_id_entidade UUID,
    p_ano_semestre TEXT DEFAULT NULL,
    p_id_programa UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_ano_semestre TEXT := NULLIF(TRIM(p_ano_semestre), '');
    v_total_ciclos INT := 0;
    v_total_slots INT := 0;
    v_slots_cobertos INT := 0;
    v_slots_sem_titular INT := 0;
    v_slots_pendentes INT := 0;
    v_total_atribuicoes INT := 0;
    v_titulares INT := 0;
    v_substitutos INT := 0;
    v_auxiliares INT := 0;
    v_taxa_cobertura NUMERIC := 0;
    v_por_docente JSONB := '[]'::jsonb;
    v_por_programa JSONB := '[]'::jsonb;
    v_escala JSONB := '[]'::jsonb;
BEGIN
    -- Cobertura e escala no escopo filtrado (ano_semestre + programa opcional)
    WITH slots AS (
        SELECT DISTINCT
            p.id AS id_programa,
            p.descricao AS programa_descricao,
            ci.id AS id_ciclo,
            COALESCE(ci.descricao, 'Ciclo') AS ciclo_descricao,
            ci.ano_semestre,
            ci.data_ini,
            m.nome_modulo,
            mc.id AS id_modulo_componente,
            mc.id_componente,
            c.nome_componente,
            mc.carga_horaria,
            mc.obrigatorio,
            mc.ordem
        FROM public.aca_ciclo ci
        JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = ci.id
        JOIN public.aca_programa p ON p.id = cp.id_programa
        JOIN public.aca_modulo m ON m.id = ci.id_modulo
        JOIN public.aca_modulo_componente mc
            ON mc.id_modulo = ci.id_modulo
           AND mc.id_entidade = p_id_entidade
        JOIN public.aca_componente c ON c.id = mc.id_componente
        WHERE p.id_entidade = p_id_entidade
          AND ci.id_entidade = p_id_entidade
          AND (v_ano_semestre IS NULL OR ci.ano_semestre = v_ano_semestre)
          AND (p_id_programa IS NULL OR p.id = p_id_programa)
    ),
    slot_atrib AS (
        SELECT
            s.*,
            COUNT(ad.id)::int AS qtd_atrib,
            BOOL_OR(ad.tipo = 'titular') AS tem_titular,
            COUNT(ad.id) FILTER (WHERE ad.tipo = 'titular')::int AS qtd_titular,
            COUNT(ad.id) FILTER (WHERE ad.tipo = 'substituto')::int AS qtd_substituto,
            COUNT(ad.id) FILTER (WHERE ad.tipo = 'auxiliar')::int AS qtd_auxiliar,
            STRING_AGG(
                DISTINCT CASE WHEN ad.tipo = 'titular' THEN ue.nome_completo END,
                ', '
            ) AS nomes_titular,
            STRING_AGG(
                DISTINCT CASE WHEN ad.tipo = 'substituto' THEN ue.nome_completo END,
                ', '
            ) AS nomes_substituto,
            STRING_AGG(
                DISTINCT CASE WHEN ad.tipo = 'auxiliar' THEN ue.nome_completo END,
                ', '
            ) AS nomes_auxiliar
        FROM slots s
        LEFT JOIN public.aca_docente_modulo_componente_ciclo ad
            ON ad.id_ciclo = s.id_ciclo
           AND ad.id_modulo_componente = s.id_modulo_componente
        LEFT JOIN public.aca_docente d ON d.id = ad.id_docente
        LEFT JOIN public.user_expandido ue ON ue.id = d.id_user_expandido
        GROUP BY
            s.id_programa, s.programa_descricao, s.id_ciclo, s.ciclo_descricao,
            s.ano_semestre, s.data_ini, s.nome_modulo, s.id_modulo_componente,
            s.id_componente, s.nome_componente, s.carga_horaria, s.obrigatorio, s.ordem
    )
    SELECT
        COUNT(DISTINCT sa.id_ciclo)::int,
        COUNT(*)::int,
        COUNT(*) FILTER (WHERE sa.qtd_atrib > 0)::int,
        COUNT(*) FILTER (WHERE NOT COALESCE(sa.tem_titular, false))::int,
        COUNT(*) FILTER (WHERE sa.qtd_atrib = 0)::int,
        COALESCE(SUM(sa.qtd_atrib), 0)::int,
        COALESCE(SUM(sa.qtd_titular), 0)::int,
        COALESCE(SUM(sa.qtd_substituto), 0)::int,
        COALESCE(SUM(sa.qtd_auxiliar), 0)::int
    INTO
        v_total_ciclos,
        v_total_slots,
        v_slots_cobertos,
        v_slots_sem_titular,
        v_slots_pendentes,
        v_total_atribuicoes,
        v_titulares,
        v_substitutos,
        v_auxiliares
    FROM slot_atrib sa;

    IF v_total_slots > 0 THEN
        v_taxa_cobertura := ROUND((v_slots_cobertos::numeric / v_total_slots::numeric) * 100.0, 1);
    END IF;

    -- Escala detalhada para exportação PDF
    WITH slots AS (
        SELECT DISTINCT
            p.id AS id_programa,
            p.descricao AS programa_descricao,
            ci.id AS id_ciclo,
            COALESCE(ci.descricao, 'Ciclo') AS ciclo_descricao,
            ci.ano_semestre,
            ci.data_ini,
            m.nome_modulo,
            mc.id AS id_modulo_componente,
            c.nome_componente,
            mc.carga_horaria,
            mc.obrigatorio,
            mc.ordem
        FROM public.aca_ciclo ci
        JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = ci.id
        JOIN public.aca_programa p ON p.id = cp.id_programa
        JOIN public.aca_modulo m ON m.id = ci.id_modulo
        JOIN public.aca_modulo_componente mc
            ON mc.id_modulo = ci.id_modulo
           AND mc.id_entidade = p_id_entidade
        JOIN public.aca_componente c ON c.id = mc.id_componente
        WHERE p.id_entidade = p_id_entidade
          AND ci.id_entidade = p_id_entidade
          AND (v_ano_semestre IS NULL OR ci.ano_semestre = v_ano_semestre)
          AND (p_id_programa IS NULL OR p.id = p_id_programa)
    ),
    slot_atrib AS (
        SELECT
            s.*,
            COUNT(ad.id)::int AS qtd_atrib,
            STRING_AGG(
                DISTINCT CASE WHEN ad.tipo = 'titular' THEN ue.nome_completo END,
                ', '
            ) AS titulares,
            STRING_AGG(
                DISTINCT CASE WHEN ad.tipo = 'substituto' THEN ue.nome_completo END,
                ', '
            ) AS substitutos,
            STRING_AGG(
                DISTINCT CASE WHEN ad.tipo = 'auxiliar' THEN ue.nome_completo END,
                ', '
            ) AS auxiliares
        FROM slots s
        LEFT JOIN public.aca_docente_modulo_componente_ciclo ad
            ON ad.id_ciclo = s.id_ciclo
           AND ad.id_modulo_componente = s.id_modulo_componente
        LEFT JOIN public.aca_docente d ON d.id = ad.id_docente
        LEFT JOIN public.user_expandido ue ON ue.id = d.id_user_expandido
        GROUP BY
            s.id_programa, s.programa_descricao, s.id_ciclo, s.ciclo_descricao,
            s.ano_semestre, s.data_ini, s.nome_modulo, s.id_modulo_componente,
            s.nome_componente, s.carga_horaria, s.obrigatorio, s.ordem
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'programa_descricao', sa.programa_descricao,
                'ciclo_descricao', sa.ciclo_descricao,
                'modulo_nome', sa.nome_modulo,
                'componente_nome', sa.nome_componente,
                'carga_horaria', COALESCE(sa.carga_horaria, 0),
                'obrigatorio', COALESCE(sa.obrigatorio, true),
                'titulares', COALESCE(sa.titulares, ''),
                'substitutos', COALESCE(sa.substitutos, ''),
                'auxiliares', COALESCE(sa.auxiliares, ''),
                'coberto', (sa.qtd_atrib > 0)
            )
            ORDER BY sa.programa_descricao, sa.data_ini NULLS LAST, sa.ciclo_descricao, sa.ordem NULLS LAST, sa.nome_componente
        ),
        '[]'::jsonb
    )
    INTO v_escala
    FROM slot_atrib sa;

    -- Carga por docente no escopo selecionado
    WITH doc_agg AS (
        SELECT
            d.id AS id_docente,
            COALESCE(ue.nome_completo, 'Docente') AS nome_docente,
            COALESCE(ue.email, '') AS email,
            COUNT(DISTINCT ad.id)::int AS total_atribuicoes,
            COUNT(DISTINCT ad.id) FILTER (WHERE ad.tipo = 'titular')::int AS titulares,
            COUNT(DISTINCT ad.id) FILTER (WHERE ad.tipo = 'substituto')::int AS substitutos,
            COUNT(DISTINCT ad.id) FILTER (WHERE ad.tipo = 'auxiliar')::int AS auxiliares
        FROM public.aca_docente_modulo_componente_ciclo ad
        JOIN public.aca_ciclo ci ON ci.id = ad.id_ciclo
        JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = ci.id
        JOIN public.aca_programa p ON p.id = cp.id_programa
        JOIN public.aca_docente d ON d.id = ad.id_docente
        LEFT JOIN public.user_expandido ue ON ue.id = d.id_user_expandido
        WHERE p.id_entidade = p_id_entidade
          AND ci.id_entidade = p_id_entidade
          AND (v_ano_semestre IS NULL OR ci.ano_semestre = v_ano_semestre)
          AND (p_id_programa IS NULL OR p.id = p_id_programa)
        GROUP BY d.id, ue.nome_completo, ue.email
        ORDER BY total_atribuicoes DESC, nome_docente ASC
        LIMIT 10
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_docente', da.id_docente,
                'nome_docente', da.nome_docente,
                'email', da.email,
                'total_atribuicoes', da.total_atribuicoes,
                'titulares', da.titulares,
                'substitutos', da.substitutos,
                'auxiliares', da.auxiliares
            )
            ORDER BY da.total_atribuicoes DESC, da.nome_docente ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_docente
    FROM doc_agg da;

    -- Cobertura por programa no semestre selecionado (panorama geral)
    WITH prog_slots AS (
        SELECT
            p.id AS id_programa,
            p.descricao AS programa_descricao,
            ci.id AS id_ciclo,
            mc.id AS id_modulo_componente,
            BOOL_OR(ad.id IS NOT NULL) AS coberto,
            COUNT(ad.id)::int AS qtd_atrib
        FROM public.aca_ciclo ci
        JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = ci.id
        JOIN public.aca_programa p ON p.id = cp.id_programa
        JOIN public.aca_modulo_componente mc
            ON mc.id_modulo = ci.id_modulo
           AND mc.id_entidade = p_id_entidade
        LEFT JOIN public.aca_docente_modulo_componente_ciclo ad
            ON ad.id_ciclo = ci.id
           AND ad.id_modulo_componente = mc.id
        WHERE p.id_entidade = p_id_entidade
          AND ci.id_entidade = p_id_entidade
          AND (v_ano_semestre IS NULL OR ci.ano_semestre = v_ano_semestre)
        GROUP BY p.id, p.descricao, ci.id, mc.id
    ),
    prog_agg AS (
        SELECT
            ps.id_programa,
            ps.programa_descricao,
            COUNT(*)::int AS total_slots,
            COUNT(*) FILTER (WHERE ps.coberto)::int AS slots_cobertos,
            COUNT(*) FILTER (WHERE NOT ps.coberto)::int AS slots_pendentes,
            COALESCE(SUM(ps.qtd_atrib), 0)::int AS total_atribuicoes
        FROM prog_slots ps
        GROUP BY ps.id_programa, ps.programa_descricao
        ORDER BY slots_pendentes DESC, total_slots DESC, ps.programa_descricao ASC
        LIMIT 8
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_programa', pa.id_programa,
                'programa_descricao', pa.programa_descricao,
                'total_slots', pa.total_slots,
                'slots_cobertos', pa.slots_cobertos,
                'slots_pendentes', pa.slots_pendentes,
                'total_atribuicoes', pa.total_atribuicoes,
                'taxa_cobertura', CASE
                    WHEN pa.total_slots > 0 THEN ROUND((pa.slots_cobertos::numeric / pa.total_slots::numeric) * 100.0, 1)
                    ELSE 0
                END
            )
            ORDER BY pa.slots_pendentes DESC, pa.total_slots DESC, pa.programa_descricao ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_programa
    FROM prog_agg pa;

    RETURN jsonb_build_object(
        'success', true,
        'resumo', jsonb_build_object(
            'total_ciclos', v_total_ciclos,
            'total_slots', v_total_slots,
            'slots_cobertos', v_slots_cobertos,
            'slots_sem_titular', v_slots_sem_titular,
            'slots_pendentes', v_slots_pendentes,
            'taxa_cobertura', v_taxa_cobertura,
            'total_atribuicoes', v_total_atribuicoes,
            'titulares', v_titulares,
            'substitutos', v_substitutos,
            'auxiliares', v_auxiliares
        ),
        'por_docente', v_por_docente,
        'por_programa', v_por_programa,
        'escala', v_escala
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object(
        'success', false,
        'message', SQLERRM
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_get_atribuicao_dashboard(UUID, TEXT, UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_atribuicao_dashboard(UUID, TEXT, UUID)
    TO authenticated;
