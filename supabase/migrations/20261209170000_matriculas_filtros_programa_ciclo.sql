-- ============================================================
-- Filtros independentes de programa e ciclo em Matrículas
-- Data: 2026-12-09
--
-- O semestre restringe as opções exibidas no frontend. Programa e
-- ciclo são filtros opcionais e independentes no backend:
--   • somente ciclo: todos os programas vinculados à sala/ciclo;
--   • somente programa: todas as matrículas do programa;
--   • programa + ciclo: interseção dos dois escopos.
-- ============================================================

-- Expõe o programa no payload do dropdown. O frontend deduplica os ciclos
-- para que um ciclo compartilhado por vários programas apareça uma vez.
CREATE OR REPLACE FUNCTION public.aca_get_turmas_para_matriculas(
    p_id_entidade UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_itens JSONB;
BEGIN
    SELECT jsonb_agg(
        jsonb_build_object(
            'id', c.id,
            'nome_turma', c.descricao,
            'ano_semestre', c.ano_semestre,
            'id_programa', prog.id,
            'programa_descricao', prog.descricao,
            'nome_area', a.nome_area
        )
        ORDER BY c.data_ini DESC, c.id, prog.descricao
    ) INTO v_itens
    FROM public.aca_ciclo AS c
    JOIN public.aca_ciclo_programa AS cp
      ON cp.id_ciclo = c.id
     AND cp.id_entidade = p_id_entidade
    JOIN public.aca_programa AS prog
      ON prog.id = cp.id_programa
     AND prog.id_entidade = p_id_entidade
    LEFT JOIN public.aca_area AS a
      ON a.id = prog.id_area
    WHERE c.id_entidade = p_id_entidade;

    RETURN jsonb_build_object(
        'success', true,
        'itens', COALESCE(v_itens, '[]'::jsonb)
    );
END;
$$;

-- A assinatura muda para receber o filtro opcional de programa.
DROP FUNCTION IF EXISTS public.aca_get_matriculas_filtradas(
    UUID, UUID, TEXT, UUID, TEXT, TEXT, INTEGER, INTEGER
);

CREATE FUNCTION public.aca_get_matriculas_filtradas(
    p_id_entidade UUID,
    p_id_area UUID DEFAULT NULL,
    p_ano_semestre TEXT DEFAULT NULL,
    p_id_programa UUID DEFAULT NULL,
    p_id_turma UUID DEFAULT NULL,
    p_busca TEXT DEFAULT NULL,
    p_status TEXT DEFAULT NULL,
    p_pagina INTEGER DEFAULT 1,
    p_limite INTEGER DEFAULT 20
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_id_pergunta_foto UUID;
    v_offset INTEGER;
    v_total INTEGER;
    v_itens JSONB;
BEGIN
    SELECT id INTO v_id_pergunta_foto
    FROM public.cmct_pergunta_form
    WHERE nome_interno = 'sua_foto' AND global = true
    LIMIT 1;

    v_offset := (p_pagina - 1) * p_limite;

    SELECT COUNT(*) INTO v_total
    FROM public.aca_matricula m
    JOIN public.user_expandido ue ON ue.id = m.id_usuario
    JOIN public.aca_programa prog
      ON prog.id = m.id_programa
     AND prog.id_entidade = p_id_entidade
    LEFT JOIN public.aca_area a ON a.id = prog.id_area
    WHERE m.id_entidade = p_id_entidade
      AND (p_id_area IS NULL OR prog.id_area = p_id_area)
      AND (p_id_programa IS NULL OR prog.id = p_id_programa)
      AND (p_status IS NULL OR m.status = p_status)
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
      AND (
          p_busca IS NULL
          OR ue.nome_completo ILIKE '%' || p_busca || '%'
          OR ue.email ILIKE '%' || p_busca || '%'
      );

    SELECT jsonb_agg(sub ORDER BY sub.criado_em DESC)
    INTO v_itens
    FROM (
        SELECT
            m.id,
            m.id_programa,
            m.id_usuario,
            m.id_pedido,
            m.status,
            m.declaracao_matricula,
            m.criado_em,
            ue.nome_completo,
            ue.email,
            resp_foto.id_arquivo AS id_foto,
            prog.descricao AS programa_descricao,
            a.nome_area,
            (
                SELECT jsonb_build_object(
                    'id_turma', c.id,
                    'nome_turma', c.descricao,
                    'ano_semestre', c.ano_semestre
                )
                FROM public.aca_ciclo_programa cp
                JOIN public.aca_ciclo c ON c.id = cp.id_ciclo
                WHERE cp.id_programa = prog.id
                  AND (
                      p_ano_semestre IS NULL
                      OR c.ano_semestre = p_ano_semestre
                  )
                  AND (
                      p_id_turma IS NULL
                      OR cp.id_ciclo = p_id_turma
                  )
                ORDER BY c.data_ini ASC
                LIMIT 1
            ) AS turma,
            (
                SELECT c.ano_semestre
                FROM public.aca_ciclo_programa cp
                JOIN public.aca_ciclo c ON c.id = cp.id_ciclo
                WHERE cp.id_programa = prog.id
                  AND (
                      p_ano_semestre IS NULL
                      OR c.ano_semestre = p_ano_semestre
                  )
                  AND (
                      p_id_turma IS NULL
                      OR cp.id_ciclo = p_id_turma
                  )
                ORDER BY c.data_ini ASC
                LIMIT 1
            ) AS ano_semestre,
            pd.valor_pago_centavos,
            pd.status AS pedido_status
        FROM public.aca_matricula m
        JOIN public.user_expandido ue ON ue.id = m.id_usuario
        JOIN public.aca_programa prog
          ON prog.id = m.id_programa
         AND prog.id_entidade = p_id_entidade
        LEFT JOIN public.aca_area a ON a.id = prog.id_area
        LEFT JOIN public.com_pedido pd ON pd.id = m.id_pedido
        LEFT JOIN public.aca_resposta_form resp_foto
          ON resp_foto.id_user_expandido = m.id_usuario
         AND resp_foto.id_pergunta = v_id_pergunta_foto
        WHERE m.id_entidade = p_id_entidade
          AND (p_id_area IS NULL OR prog.id_area = p_id_area)
          AND (p_id_programa IS NULL OR prog.id = p_id_programa)
          AND (p_status IS NULL OR m.status = p_status)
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
          AND (
              p_busca IS NULL
              OR ue.nome_completo ILIKE '%' || p_busca || '%'
              OR ue.email ILIKE '%' || p_busca || '%'
          )
        ORDER BY m.criado_em DESC
        LIMIT p_limite OFFSET v_offset
    ) sub;

    RETURN jsonb_build_object(
        'success', true,
        'itens', COALESCE(v_itens, '[]'::jsonb),
        'total', v_total,
        'pagina', p_pagina,
        'limite', p_limite
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_get_matriculas_filtradas(
    UUID, UUID, TEXT, UUID, UUID, TEXT, TEXT, INTEGER, INTEGER
) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_matriculas_filtradas(
    UUID, UUID, TEXT, UUID, UUID, TEXT, TEXT, INTEGER, INTEGER
) TO authenticated;

-- O painel deve acompanhar exatamente o mesmo escopo da listagem.
DROP FUNCTION IF EXISTS public.aca_get_matriculas_dashboard(UUID, TEXT, UUID);

CREATE FUNCTION public.aca_get_matriculas_dashboard(
    p_id_entidade UUID,
    p_ano_semestre TEXT DEFAULT NULL,
    p_id_programa UUID DEFAULT NULL,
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
        LEFT JOIN public.aca_area a ON a.id = prog.id_area
        WHERE m.id_entidade = p_id_entidade
          AND (p_id_programa IS NULL OR prog.id = p_id_programa)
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
    INTO v_total, v_ativas, v_inativas, v_canceladas, v_ultimos_30_dias
    FROM base;

    IF v_total > 0 THEN
        v_percentual_ativas := ROUND((v_ativas::NUMERIC / v_total::NUMERIC) * 100, 1);
    END IF;

    SELECT COUNT(DISTINCT cp.id_ciclo)::INTEGER
    INTO v_total_turmas
    FROM public.aca_ciclo_programa cp
    JOIN public.aca_programa prog
      ON prog.id = cp.id_programa
     AND prog.id_entidade = p_id_entidade
    JOIN public.aca_ciclo c ON c.id = cp.id_ciclo
    WHERE cp.id_entidade = p_id_entidade
      AND c.id_entidade = p_id_entidade
      AND (p_id_programa IS NULL OR cp.id_programa = p_id_programa)
      AND (p_ano_semestre IS NULL OR c.ano_semestre = p_ano_semestre)
      AND (p_id_turma IS NULL OR cp.id_ciclo = p_id_turma);

    IF p_ano_semestre IS NOT NULL THEN
        v_semestre_ref := p_ano_semestre;
    ELSE
        SELECT c.ano_semestre INTO v_semestre_ref
        FROM public.aca_ciclo c
        WHERE c.id_entidade = p_id_entidade
          AND c.ano_semestre IS NOT NULL
        ORDER BY c.data_ini DESC NULLS LAST, c.ano_semestre DESC
        LIMIT 1;
    END IF;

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
                  AND (p_id_programa IS NULL OR p2.id = p_id_programa)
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
        LEFT JOIN public.aca_area a ON a.id = prog.id_area
        WHERE m.id_entidade = p_id_entidade
          AND (p_id_programa IS NULL OR prog.id = p_id_programa)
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
    ) INTO v_por_area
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

REVOKE ALL ON FUNCTION public.aca_get_matriculas_dashboard(UUID, TEXT, UUID, UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_matriculas_dashboard(UUID, TEXT, UUID, UUID)
    TO authenticated;

