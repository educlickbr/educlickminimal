-- ============================================================
-- RPC: frm_get_form_config_admin
-- Data: 2026-12-01
--
-- Motivo: frm_get_form_config possui overload pública com p_escopo DEFAULT.
-- O PostgREST não consegue escolher deterministicamente entre a overload de
-- cinco argumentos e a de seis argumentos quando os nomes coincidem.
--
-- Esta função tem nome próprio para o caller autenticado do builder. Assim,
-- preservamos as duas assinaturas legadas e a exceção pública pré-login sem
-- DROP, rename ou alteração de contrato existente.
-- ============================================================

CREATE OR REPLACE FUNCTION public.frm_get_form_config_admin(
    p_id_entidade uuid,
    p_area_id uuid,
    p_programa_id uuid,
    p_tipo_proc tipo_processo,
    p_tipo_cand tipo_candidatura
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id', fc.id,
                'pergunta_id', fc.pergunta_id,
                'bloco_nome', fc.bloco_nome,
                'bloco_ordem', fc.bloco_ordem,
                'pergunta_ordem', fc.pergunta_ordem,
                'largura', fc.largura,
                'altura', fc.altura,
                'obrigatorio', fc.obrigatorio,
                'depende_de_pergunta_id', fc.depende_de_pergunta_id,
                'resposta_esperada', fc.resposta_esperada,
                'cmct_pergunta_form', row_to_json(p)
            ) ORDER BY fc.bloco_ordem ASC, fc.pergunta_ordem ASC
        ),
        '[]'::jsonb
    )
    INTO v_result
    FROM public.aca_form_config fc
    JOIN public.cmct_pergunta_form p ON p.id = fc.pergunta_id
    WHERE fc.id_entidade = p_id_entidade
      AND (fc.area_id = p_area_id OR (fc.area_id IS NULL AND p_area_id IS NULL))
      AND (fc.programa_id = p_programa_id OR (fc.programa_id IS NULL AND p_programa_id IS NULL))
      AND fc.tipo_proc = p_tipo_proc
      AND fc.tipo_cand = p_tipo_cand;

    RETURN jsonb_build_object('success', true, 'data', v_result);
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$$;

REVOKE ALL ON FUNCTION public.frm_get_form_config_admin(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura
) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.frm_get_form_config_admin(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura
) TO authenticated;
