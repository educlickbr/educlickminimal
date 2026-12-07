-- ============================================================
-- Migration: 20261202150000 — hardening vertical de atribuição
-- Descrição: preserva as assinaturas usadas pela tela, remove a
--            dependência de SECURITY DEFINER nas leituras autenticadas,
--            fixa search_path, limita EXECUTE a authenticated e centraliza
--            a leitura de vínculos em uma RPC de domínio.
-- Não aplicar remotamente nesta rodada.
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_get_docentes_por_entidade(
    p_id_entidade UUID,
    p_busca TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_itens JSONB;
BEGIN
    SELECT COALESCE(JSONB_AGG(sub ORDER BY sub.nome), '[]'::JSONB)
    INTO v_itens
    FROM (
        SELECT d.id, d.id_user_expandido, ue.nome_completo AS nome, ue.email
        FROM public.aca_docente d
        JOIN public.user_expandido ue ON ue.id = d.id_user_expandido
        WHERE d.id_entidade = p_id_entidade
          AND d.ativo = true
          AND (
              p_busca IS NULL OR p_busca = ''
              OR ue.nome_completo ILIKE '%' || p_busca || '%'
              OR ue.email ILIKE '%' || p_busca || '%'
          )
        ORDER BY ue.nome_completo
    ) sub;

    RETURN JSONB_BUILD_OBJECT('success', true, 'itens', v_itens);
END;
$$;

CREATE OR REPLACE FUNCTION public.aca_get_modulos_componentes_por_programa(
    p_id_programa UUID,
    p_id_entidade UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_agg(
        jsonb_build_object(
            'id_ciclo', ci.id,
            'ciclo_descricao', COALESCE(ci.descricao, 'Ciclo'),
            'modulo_nome', m.nome_modulo,
            'data_ini', ci.data_ini,
            'data_fim', ci.data_fim,
            'componentes', (
                SELECT jsonb_agg(
                    jsonb_build_object(
                        'id_modulo_componente', mc.id,
                        'id_componente', mc.id_componente,
                        'componente_nome', c.nome_componente,
                        'carga_horaria', mc.carga_horaria,
                        'obrigatorio', mc.obrigatorio,
                        'docentes', COALESCE((
                            SELECT jsonb_agg(
                                jsonb_build_object(
                                    'id_atribuicao', ad.id,
                                    'id_docente', ad.id_docente,
                                    'docente_nome', COALESCE(uex.nome_completo, '—'),
                                    'docente_email', uex.email,
                                    'tipo', ad.tipo
                                ) ORDER BY ad.tipo
                            )
                            FROM public.aca_docente_modulo_componente_ciclo ad
                            LEFT JOIN public.aca_docente d ON d.id = ad.id_docente
                            LEFT JOIN public.user_expandido uex ON uex.id = d.id_user_expandido
                            WHERE ad.id_ciclo = ci.id
                              AND ad.id_modulo_componente = mc.id
                        ), '[]'::JSONB)
                    ) ORDER BY mc.ordem, c.nome_componente
                )
                FROM public.aca_modulo_componente mc
                INNER JOIN public.aca_componente c ON c.id = mc.id_componente
                WHERE mc.id_modulo = ci.id_modulo
                  AND mc.id_entidade = p_id_entidade
            )
        ) ORDER BY ci.data_ini, ci.descricao
    ) INTO v_result
    FROM public.aca_ciclo ci
    INNER JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = ci.id
    INNER JOIN public.aca_programa p ON p.id = cp.id_programa
    INNER JOIN public.aca_modulo m ON m.id = ci.id_modulo
    WHERE cp.id_programa = p_id_programa
      AND p.id_entidade = p_id_entidade
      AND ci.id_entidade = p_id_entidade;

    RETURN jsonb_build_object('success', true, 'itens', COALESCE(v_result, '[]'::JSONB));
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$$;

CREATE OR REPLACE FUNCTION public.aca_get_vinculos_atribuicao(p_id_entidade UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_itens JSONB;
BEGIN
    SELECT COALESCE(
        JSONB_AGG(
            JSONB_BUILD_OBJECT(
                'id', dv.id,
                'id_docente', dv.id_docente,
                'id_componente', dv.id_componente,
                'elegivel', dv.elegivel
            ) ORDER BY dv.id_docente, dv.id_componente
        ),
        '[]'::JSONB
    )
    INTO v_itens
    FROM public.aca_docente_vinculo dv
    INNER JOIN public.aca_docente d ON d.id = dv.id_docente
    WHERE d.id_entidade = p_id_entidade;

    RETURN JSONB_BUILD_OBJECT('success', true, 'itens', v_itens);
END;
$$;

CREATE OR REPLACE FUNCTION public.aca_atribuir_docente_ciclo(
    p_id_ciclo UUID,
    p_id_modulo_componente UUID,
    p_id_docente UUID,
    p_tipo TEXT DEFAULT 'titular'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_existing_id UUID;
    v_user_expandido UUID;
    v_entidade_ciclo UUID;
    v_entidade_docente UUID;
    v_entidade_modulo UUID;
    v_modulo_ciclo UUID;
BEGIN
    IF p_tipo NOT IN ('titular', 'substituto', 'auxiliar') THEN
        RETURN JSONB_BUILD_OBJECT('success', false, 'message', 'Tipo inválido. Use: titular, substituto ou auxiliar.');
    END IF;

    SELECT id_entidade, id_modulo
    INTO v_entidade_ciclo, v_modulo_ciclo
    FROM public.aca_ciclo
    WHERE id = p_id_ciclo;

    SELECT id_entidade INTO v_entidade_docente
    FROM public.aca_docente
    WHERE id = p_id_docente AND ativo = true;

    SELECT id_entidade INTO v_entidade_modulo
    FROM public.aca_modulo_componente
    WHERE id = p_id_modulo_componente AND id_modulo = v_modulo_ciclo;

    IF v_entidade_ciclo IS NULL
       OR v_entidade_docente IS NULL
       OR v_entidade_modulo IS NULL
       OR v_entidade_ciclo <> v_entidade_docente
       OR v_entidade_ciclo <> v_entidade_modulo THEN
        RETURN JSONB_BUILD_OBJECT('success', false, 'message', 'Ciclo, componente e docente devem pertencer à mesma entidade.');
    END IF;

    SELECT id INTO v_user_expandido
    FROM public.user_expandido
    WHERE id_user = auth.uid()
    LIMIT 1;

    IF v_user_expandido IS NULL THEN
        RETURN JSONB_BUILD_OBJECT('success', false, 'message', 'Identidade user_expandido não encontrada para a sessão.');
    END IF;

    SELECT id INTO v_existing_id
    FROM public.aca_docente_modulo_componente_ciclo
    WHERE id_ciclo = p_id_ciclo
      AND id_modulo_componente = p_id_modulo_componente
      AND id_docente = p_id_docente;

    IF v_existing_id IS NOT NULL THEN
        UPDATE public.aca_docente_modulo_componente_ciclo
        SET tipo = p_tipo, modificado_por = v_user_expandido, modificado_em = NOW()
        WHERE id = v_existing_id;
        RETURN JSONB_BUILD_OBJECT('success', true, 'id', v_existing_id, 'message', 'Atribuição atualizada com sucesso.');
    END IF;

    INSERT INTO public.aca_docente_modulo_componente_ciclo (
        id_ciclo, id_modulo_componente, id_docente, tipo, criado_por, modificado_por
    ) VALUES (
        p_id_ciclo, p_id_modulo_componente, p_id_docente, p_tipo, v_user_expandido, v_user_expandido
    ) RETURNING id INTO v_existing_id;

    RETURN JSONB_BUILD_OBJECT('success', true, 'id', v_existing_id, 'message', 'Atribuição criada com sucesso.');
EXCEPTION WHEN OTHERS THEN
    RETURN JSONB_BUILD_OBJECT('success', false, 'message', SQLERRM);
END;
$$;

ALTER FUNCTION public.aca_get_programas_com_ciclos(UUID, VARCHAR) SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_remover_atribuicao_docente(UUID) SET search_path = public, pg_temp;

REVOKE ALL ON FUNCTION public.aca_get_programas_com_ciclos(UUID, VARCHAR) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_programas_com_ciclos(UUID, VARCHAR) TO authenticated;
REVOKE ALL ON FUNCTION public.aca_get_docentes_por_entidade(UUID, TEXT) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_docentes_por_entidade(UUID, TEXT) TO authenticated;
REVOKE ALL ON FUNCTION public.aca_get_modulos_componentes_por_programa(UUID, UUID) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_modulos_componentes_por_programa(UUID, UUID) TO authenticated;
REVOKE ALL ON FUNCTION public.aca_get_vinculos_atribuicao(UUID) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_vinculos_atribuicao(UUID) TO authenticated;
REVOKE ALL ON FUNCTION public.aca_atribuir_docente_ciclo(UUID, UUID, UUID, TEXT) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_atribuir_docente_ciclo(UUID, UUID, UUID, TEXT) TO authenticated;
REVOKE ALL ON FUNCTION public.aca_remover_atribuicao_docente(UUID) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_remover_atribuicao_docente(UUID) TO authenticated;
