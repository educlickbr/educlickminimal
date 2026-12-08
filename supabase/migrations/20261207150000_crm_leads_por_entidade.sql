-- ============================================================
-- CRM: escopar leads por entidade e e-mail
-- Data: 2026-12-07
-- Descrição: Impede que o mesmo e-mail de outra entidade seja reutilizado
--            ou movido para o tenant errado no CRM público.
-- ============================================================

-- O índice antigo tornava o e-mail globalmente único entre todas as empresas.
-- A landing pública sempre resolve p_id_entidade no servidor pelo domínio;
-- portanto, a identidade do lead deve ser composta por entidade + e-mail.
CREATE UNIQUE INDEX IF NOT EXISTS leads_id_entidade_email_unique_ci
    ON public.leads (id_entidade, lower(email))
    WHERE id_entidade IS NOT NULL AND email IS NOT NULL;

DROP INDEX IF EXISTS public.leads_email_unique_ci;

-- RPC: salvar_lead_mensagem
-- A função continua SECURITY DEFINER porque é chamada pelo formulário público
-- antes do login. O BFF resolve e valida a entidade pelo domínio antes da chamada.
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
    IF coalesce(trim(p_email), '') = '' THEN
        RAISE EXCEPTION 'email é obrigatório';
    END IF;

    IF p_id_entidade IS NULL THEN
        RAISE EXCEPTION 'id_entidade é obrigatório';
    END IF;

    -- O e-mail só identifica o lead dentro da empresa/entidade atual.
    SELECT l.id
      INTO v_lead_id
      FROM public.leads AS l
     WHERE lower(l.email) = lower(trim(p_email))
       AND l.id_entidade = p_id_entidade
     LIMIT 1;

    IF v_lead_id IS NULL THEN
        INSERT INTO public.leads (email, nome, empresa, id_entidade)
        VALUES (
            trim(p_email),
            nullif(trim(p_nome), ''),
            nullif(trim(p_empresa), ''),
            p_id_entidade
        )
        RETURNING id INTO v_lead_id;
    ELSE
        UPDATE public.leads
           SET nome = coalesce(nullif(trim(p_nome), ''), nome),
               empresa = coalesce(nullif(trim(p_empresa), ''), empresa)
         WHERE id = v_lead_id;
    END IF;

    INSERT INTO public.mensagens (mensagem, id_lead)
    VALUES (nullif(trim(p_mensagem), ''), v_lead_id)
    RETURNING id INTO v_msg_id;

    RETURN jsonb_build_object('success', true);
EXCEPTION
    WHEN OTHERS THEN
        RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;

COMMENT ON FUNCTION public.salvar_lead_mensagem(text, text, text, text, uuid)
    IS 'Registra lead e mensagem no escopo da entidade resolvida pelo formulário público.';
