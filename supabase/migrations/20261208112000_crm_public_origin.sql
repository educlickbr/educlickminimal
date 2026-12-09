-- ============================================================
-- CRM: identifica a origem do formulário público
-- Data: 2026-12-08
-- Descrição: Preserva a assinatura pública existente e registra a
--            landing/formulário que criou o lead.
-- ============================================================

CREATE OR REPLACE FUNCTION public.salvar_lead_mensagem(
    p_nome text,
    p_email text,
    p_empresa text,
    p_mensagem text,
    p_id_entidade uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_lead_id uuid;
    v_msg_id uuid;
BEGIN
    IF COALESCE(TRIM(p_email), '') = '' THEN
        RAISE EXCEPTION 'email é obrigatório';
    END IF;

    IF p_id_entidade IS NULL THEN
        RAISE EXCEPTION 'id_entidade é obrigatório';
    END IF;

    SELECT l.id
    INTO v_lead_id
    FROM public.leads l
    WHERE LOWER(l.email) = LOWER(TRIM(p_email))
      AND l.id_entidade = p_id_entidade
    LIMIT 1;

    IF v_lead_id IS NULL THEN
        INSERT INTO public.leads (
            email,
            nome,
            empresa,
            id_entidade,
            origem_tipo,
            origem_formulario,
            criado_por_tipo
        )
        VALUES (
            TRIM(p_email),
            NULLIF(TRIM(p_nome), ''),
            NULLIF(TRIM(p_empresa), ''),
            p_id_entidade,
            'landing',
            'landing_contato',
            'publico'
        )
        RETURNING id INTO v_lead_id;
    ELSE
        UPDATE public.leads
        SET
            nome = COALESCE(NULLIF(TRIM(p_nome), ''), nome),
            empresa = COALESCE(NULLIF(TRIM(p_empresa), ''), empresa),
            updated_at = now()
        WHERE id = v_lead_id;
    END IF;

    INSERT INTO public.mensagens (
        mensagem,
        id_lead,
        tipo,
        canal,
        criado_por_tipo
    )
    VALUES (
        NULLIF(TRIM(p_mensagem), ''),
        v_lead_id,
        'mensagem',
        'formulario',
        'publico'
    )
    RETURNING id INTO v_msg_id;

    RETURN jsonb_build_object('success', true);
EXCEPTION
    WHEN OTHERS THEN
        RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;

COMMENT ON FUNCTION public.salvar_lead_mensagem(text, text, text, text, uuid)
    IS 'Registra lead e mensagem no escopo da entidade, identificando a landing/formulário público de origem.';
