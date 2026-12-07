-- ============================================================
-- RPC: com_get_produtos_dashboard
-- Data: 2026-12-03
-- Descrição: Retorna panorama agregado do catálogo comercial
--            (programas comerciais, produtos ativos/inativos,
--             ofertas públicas/ocultas/recorrentes, vendas
--             concluídas, breakdown por programa e catálogo PDF).
-- ============================================================

CREATE OR REPLACE FUNCTION public.com_get_produtos_dashboard(
    p_id_entidade UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_total_programas INT := 0;
    v_programas_pagos INT := 0;
    v_programas_gratuitos INT := 0;
    v_total_produtos INT := 0;
    v_produtos_ativos INT := 0;
    v_produtos_inativos INT := 0;
    v_total_ofertas INT := 0;
    v_ofertas_ativas INT := 0;
    v_ofertas_publicas INT := 0;
    v_ofertas_ocultas INT := 0;
    v_ofertas_gratuitas INT := 0;
    v_ofertas_recorrentes INT := 0;
    v_ofertas_unicas INT := 0;
    v_pedidos_concluidos INT := 0;
    v_receita_centavos BIGINT := 0;
    v_por_programa JSONB := '[]'::jsonb;
    v_catalogo JSONB := '[]'::jsonb;
BEGIN
    -- Programas acadêmicos/comerciais
    SELECT
        COUNT(*)::int,
        COUNT(*) FILTER (WHERE COALESCE(p.gratuito, false) = false)::int,
        COUNT(*) FILTER (WHERE COALESCE(p.gratuito, false) = true)::int
    INTO v_total_programas, v_programas_pagos, v_programas_gratuitos
    FROM public.aca_programa p
    WHERE p.id_entidade = p_id_entidade;

    -- Produtos comerciais
    SELECT
        COUNT(*)::int,
        COUNT(*) FILTER (WHERE COALESCE(pr.is_ativo, false) = true)::int,
        COUNT(*) FILTER (WHERE COALESCE(pr.is_ativo, false) = false)::int
    INTO v_total_produtos, v_produtos_ativos, v_produtos_inativos
    FROM public.com_produto pr
    WHERE pr.id_entidade = p_id_entidade;

    -- Ofertas comerciais
    SELECT
        COUNT(*)::int,
        COUNT(*) FILTER (WHERE COALESCE(o.is_ativa, false) = true)::int,
        COUNT(*) FILTER (WHERE o.visibilidade::text = 'publica')::int,
        COUNT(*) FILTER (WHERE o.visibilidade::text = 'oculta')::int,
        COUNT(*) FILTER (WHERE COALESCE(o.valor_centavos, 0) = 0)::int,
        COUNT(*) FILTER (WHERE o.tipo_pagamento::text = 'recorrente')::int,
        COUNT(*) FILTER (WHERE o.tipo_pagamento::text <> 'recorrente')::int
    INTO
        v_total_ofertas,
        v_ofertas_ativas,
        v_ofertas_publicas,
        v_ofertas_ocultas,
        v_ofertas_gratuitas,
        v_ofertas_recorrentes,
        v_ofertas_unicas
    FROM public.com_oferta o
    WHERE o.id_entidade = p_id_entidade;

    -- Pedidos concluídos
    SELECT
        COUNT(*)::int,
        COALESCE(SUM(COALESCE(ped.valor_pago_centavos, 0)), 0)::bigint
    INTO v_pedidos_concluidos, v_receita_centavos
    FROM public.com_pedido ped
    WHERE ped.id_entidade = p_id_entidade
      AND ped.status::text = 'concluido';

    -- Breakdown por programa
    WITH prog_agg AS (
        SELECT
            p.id AS id_programa,
            COALESCE(p.descricao, 'Programa') AS programa_descricao,
            COUNT(DISTINCT pr.id)::int AS total_produtos,
            COUNT(DISTINCT pr.id) FILTER (WHERE COALESCE(pr.is_ativo, false) = true)::int AS produtos_ativos,
            COUNT(DISTINCT o.id)::int AS total_ofertas,
            COUNT(DISTINCT o.id) FILTER (WHERE COALESCE(o.is_ativa, false) = true)::int AS ofertas_ativas
        FROM public.aca_programa p
        LEFT JOIN public.com_produto pr
            ON pr.id_programa = p.id
           AND pr.id_entidade = p_id_entidade
        LEFT JOIN public.com_oferta o
            ON o.id_produto = pr.id
           AND o.id_entidade = p_id_entidade
        WHERE p.id_entidade = p_id_entidade
        GROUP BY p.id, p.descricao
        ORDER BY total_ofertas DESC, total_produtos DESC, p.descricao ASC
        LIMIT 8
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_programa', pa.id_programa,
                'programa_descricao', pa.programa_descricao,
                'total_produtos', pa.total_produtos,
                'produtos_ativos', pa.produtos_ativos,
                'total_ofertas', pa.total_ofertas,
                'ofertas_ativas', pa.ofertas_ativas
            )
            ORDER BY pa.total_ofertas DESC, pa.total_produtos DESC, pa.programa_descricao ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_programa
    FROM prog_agg pa;

    -- Catálogo para PDF
    WITH cat_rows AS (
        SELECT
            COALESCE(p.descricao, '—') AS programa_descricao,
            pr.nome_produto,
            COALESCE(pr.is_ativo, false) AS produto_ativo,
            o.slug,
            COALESCE(o.nome_curto, '') AS nome_curto,
            COALESCE(o.valor_centavos, 0) AS valor_centavos,
            COALESCE(o.tipo_pagamento::text, 'unico') AS tipo_pagamento,
            COALESCE(o.parcelamento_maximo, 1) AS parcelamento_maximo,
            COALESCE(o.recorrencia_periodo, 'mensal') AS recorrencia_periodo,
            COALESCE(o.visibilidade::text, 'publica') AS visibilidade,
            COALESCE(o.is_ativa, false) AS oferta_ativa
        FROM public.com_oferta o
        JOIN public.com_produto pr ON pr.id = o.id_produto
        LEFT JOIN public.aca_programa p ON p.id = pr.id_programa
        WHERE o.id_entidade = p_id_entidade
        ORDER BY p.descricao NULLS LAST, pr.nome_produto, o.slug
        LIMIT 150
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'programa_descricao', cr.programa_descricao,
                'nome_produto', cr.nome_produto,
                'produto_ativo', cr.produto_ativo,
                'slug', cr.slug,
                'nome_curto', cr.nome_curto,
                'valor_centavos', cr.valor_centavos,
                'tipo_pagamento', cr.tipo_pagamento,
                'parcelamento_maximo', cr.parcelamento_maximo,
                'recorrencia_periodo', cr.recorrencia_periodo,
                'visibilidade', cr.visibilidade,
                'oferta_ativa', cr.oferta_ativa
            )
        ),
        '[]'::jsonb
    )
    INTO v_catalogo
    FROM cat_rows cr;

    RETURN jsonb_build_object(
        'success', true,
        'resumo', jsonb_build_object(
            'total_programas', v_total_programas,
            'programas_pagos', v_programas_pagos,
            'programas_gratuitos', v_programas_gratuitos,
            'total_produtos', v_total_produtos,
            'produtos_ativos', v_produtos_ativos,
            'produtos_inativos', v_produtos_inativos,
            'total_ofertas', v_total_ofertas,
            'ofertas_ativas', v_ofertas_ativas,
            'ofertas_publicas', v_ofertas_publicas,
            'ofertas_ocultas', v_ofertas_ocultas,
            'ofertas_gratuitas', v_ofertas_gratuitas,
            'ofertas_recorrentes', v_ofertas_recorrentes,
            'ofertas_unicas', v_ofertas_unicas,
            'pedidos_concluidos', v_pedidos_concluidos,
            'receita_centavos', v_receita_centavos
        ),
        'por_programa', v_por_programa,
        'catalogo', v_catalogo
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object(
        'success', false,
        'message', SQLERRM
    );
END;
$$;

REVOKE ALL ON FUNCTION public.com_get_produtos_dashboard(UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.com_get_produtos_dashboard(UUID)
    TO authenticated;
