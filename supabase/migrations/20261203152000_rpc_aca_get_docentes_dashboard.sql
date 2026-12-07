-- ============================================================
-- RPC: aca_get_docentes_dashboard
-- Data: 2026-12-03
-- Descrição: Retorna indicadores agregados do corpo docente,
--            distribuição por componente curricular, editais/seleção
--            e lista completa para geração de PDF de contatos.
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_get_docentes_dashboard(
    p_id_entidade UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_total_docentes INTEGER := 0;
    v_ativos INTEGER := 0;
    v_inativos INTEGER := 0;
    v_com_conta INTEGER := 0;
    v_aguardando_conta INTEGER := 0;
    v_media_hora_aula INTEGER := 0;
    v_editais_ativos INTEGER := 0;
    v_inscricoes_aguardando INTEGER := 0;
    v_propostas_nao_vistas INTEGER := 0;
    v_por_componente JSONB := '[]'::jsonb;
    v_lista_docentes JSONB := '[]'::jsonb;
BEGIN
    IF p_id_entidade IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Entidade não informada'
        );
    END IF;

    SELECT
        COUNT(*)::INTEGER,
        COUNT(*) FILTER (WHERE COALESCE(d.ativo, false) = true)::INTEGER,
        COUNT(*) FILTER (WHERE COALESCE(d.ativo, false) = false)::INTEGER,
        COUNT(*) FILTER (WHERE ue.id_user IS NOT NULL)::INTEGER,
        COUNT(*) FILTER (WHERE ue.id_user IS NULL)::INTEGER,
        COALESCE(ROUND(AVG(d.valor_hora_aula) FILTER (WHERE d.valor_hora_aula > 0)), 0)::INTEGER
    INTO
        v_total_docentes,
        v_ativos,
        v_inativos,
        v_com_conta,
        v_aguardando_conta,
        v_media_hora_aula
    FROM public.aca_docente d
    JOIN public.user_expandido ue ON ue.id = d.id_user_expandido
    WHERE d.id_entidade = p_id_entidade;

    SELECT COUNT(*)::INTEGER INTO v_editais_ativos
    FROM public.aca_edital_docente
    WHERE id_entidade = p_id_entidade
      AND status = 'ativo';

    SELECT COUNT(*)::INTEGER INTO v_inscricoes_aguardando
    FROM public.aca_edital_docente_inscricao ins
    JOIN public.aca_edital_docente ed ON ed.id = ins.id_edital
    WHERE ed.id_entidade = p_id_entidade
      AND COALESCE(ins.status, 'aguardando') = 'aguardando';

    SELECT COUNT(*)::INTEGER INTO v_propostas_nao_vistas
    FROM public.aca_docente_proposta
    WHERE id_entidade = p_id_entidade
      AND COALESCE(visto, false) = false;

    -- Docentes elegíveis e alocados por componente curricular
    WITH elegiveis AS (
        SELECT
            v.id_componente,
            COUNT(DISTINCT v.id_docente)::INTEGER AS total_elegiveis,
            COUNT(DISTINCT v.id_docente) FILTER (WHERE COALESCE(d.ativo, false) = true)::INTEGER AS ativos_elegiveis
        FROM public.aca_docente_vinculo v
        JOIN public.aca_docente d
            ON d.id = v.id_docente
           AND d.id_entidade = p_id_entidade
        WHERE COALESCE(v.elegivel, false) = true
        GROUP BY v.id_componente
    ),
    alocados AS (
        SELECT
            mc.id_componente,
            COUNT(DISTINCT dmcc.id_docente)::INTEGER AS total_alocados
        FROM public.aca_docente_modulo_componente_ciclo dmcc
        JOIN public.aca_modulo_componente mc
            ON mc.id = dmcc.id_modulo_componente
           AND mc.id_entidade = p_id_entidade
        JOIN public.aca_docente d
            ON d.id = dmcc.id_docente
           AND d.id_entidade = p_id_entidade
        GROUP BY mc.id_componente
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_componente', c.id,
                'nome_componente', c.nome_componente,
                'total_elegiveis', COALESCE(e.total_elegiveis, 0),
                'ativos_elegiveis', COALESCE(e.ativos_elegiveis, 0),
                'total_alocados', COALESCE(al.total_alocados, 0)
            )
            ORDER BY COALESCE(e.total_elegiveis, 0) DESC,
                     COALESCE(al.total_alocados, 0) DESC,
                     c.nome_componente ASC
        ),
        '[]'::jsonb
    )
    INTO v_por_componente
    FROM public.aca_componente c
    LEFT JOIN elegiveis e ON e.id_componente = c.id
    LEFT JOIN alocados al ON al.id_componente = c.id
    WHERE c.id_entidade = p_id_entidade;

    -- Lista completa de docentes para geração de PDF (contatos + vínculos)
    WITH doc_comp AS (
        SELECT
            v.id_docente,
            COALESCE(
                array_agg(DISTINCT c.nome_componente ORDER BY c.nome_componente)
                    FILTER (WHERE c.nome_componente IS NOT NULL),
                ARRAY[]::text[]
            ) AS componentes
        FROM public.aca_docente_vinculo v
        JOIN public.aca_componente c ON c.id = v.id_componente
        WHERE COALESCE(v.elegivel, false) = true
          AND c.id_entidade = p_id_entidade
        GROUP BY v.id_docente
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id', d.id,
                'nome_completo', ue.nome_completo,
                'email', ue.email,
                'ativo', COALESCE(d.ativo, false),
                'tem_conta', (ue.id_user IS NOT NULL),
                'valor_hora_aula', d.valor_hora_aula,
                'criado_em', d.criado_em,
                'componentes', COALESCE(dc.componentes, ARRAY[]::text[])
            )
            ORDER BY COALESCE(d.ativo, false) DESC, ue.nome_completo ASC
        ),
        '[]'::jsonb
    )
    INTO v_lista_docentes
    FROM public.aca_docente d
    JOIN public.user_expandido ue ON ue.id = d.id_user_expandido
    LEFT JOIN doc_comp dc ON dc.id_docente = d.id
    WHERE d.id_entidade = p_id_entidade;

    RETURN jsonb_build_object(
        'success', true,
        'resumo', jsonb_build_object(
            'total_docentes', v_total_docentes,
            'ativos', v_ativos,
            'inativos', v_inativos,
            'com_conta', v_com_conta,
            'aguardando_conta', v_aguardando_conta,
            'media_hora_aula_centavos', v_media_hora_aula,
            'editais_ativos', v_editais_ativos,
            'inscricoes_aguardando', v_inscricoes_aguardando,
            'propostas_nao_vistas', v_propostas_nao_vistas
        ),
        'por_componente', v_por_componente,
        'lista_docentes', v_lista_docentes
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object(
        'success', false,
        'message', SQLERRM
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_get_docentes_dashboard(UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_docentes_dashboard(UUID)
    TO authenticated;
