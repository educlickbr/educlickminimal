-- ============================================================
-- Canal máquina do Stripe
-- Data: 2026-12-03
--
-- O Stripe não é um usuário Supabase e não possui auth.uid().
-- Esta migration cria uma identidade técnica exclusiva para a Edge
-- Function, sem conceder acesso a anon, authenticated ou service_role.
--
-- A confirmação de pagamento é uma transição máquina-a-máquina INVOKER:
-- atravessa as RLS por meio de policies específicas do papel técnico,
-- sem se passar por um usuário. A função tem assinatura fechada,
-- search_path fixo, idempotência por event_id e só é executável pelo papel
-- técnico stripe_webhook_worker.
-- ============================================================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_roles WHERE rolname = 'stripe_webhook_worker'
    ) THEN
        CREATE ROLE stripe_webhook_worker
            NOLOGIN
            NOSUPERUSER
            NOCREATEDB
            NOCREATEROLE
            NOINHERIT;
    END IF;
END;
$$;

CREATE TABLE IF NOT EXISTS public.com_stripe_webhook_evento (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    stripe_event_id     text NOT NULL UNIQUE,
    event_type          text NOT NULL,
    stripe_account_id   text NOT NULL,
    checkout_session_id text NOT NULL,
    payment_intent_id   text,
    pedido_id           uuid NOT NULL,
    payment_status      text,
    status              text NOT NULL DEFAULT 'recebido',
    tentativas          integer NOT NULL DEFAULT 0,
    recebido_em         timestamptz NOT NULL DEFAULT now(),
    processado_em       timestamptz,
    ultimo_erro         text,
    CONSTRAINT com_stripe_webhook_evento_status_check
        CHECK (status IN ('recebido', 'aguardando_pagamento', 'processando', 'processado'))
);

CREATE INDEX IF NOT EXISTS idx_com_stripe_webhook_evento_pedido
    ON public.com_stripe_webhook_evento (pedido_id);

CREATE INDEX IF NOT EXISTS idx_com_stripe_webhook_evento_status
    ON public.com_stripe_webhook_evento (status, recebido_em);

ALTER TABLE public.com_stripe_webhook_evento ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.com_stripe_webhook_evento
    FROM PUBLIC, anon, authenticated, service_role;

GRANT USAGE ON SCHEMA public TO stripe_webhook_worker;

GRANT SELECT (stripe_event_id, status)
    ON TABLE public.com_stripe_webhook_evento TO stripe_webhook_worker;
GRANT INSERT (
    stripe_event_id, event_type, stripe_account_id, checkout_session_id,
    payment_intent_id, pedido_id, payment_status
)
    ON TABLE public.com_stripe_webhook_evento TO stripe_webhook_worker;
GRANT UPDATE (status, tentativas, processado_em, ultimo_erro)
    ON TABLE public.com_stripe_webhook_evento TO stripe_webhook_worker;

GRANT SELECT (
    id, id_entidade, id_oferta, id_usuario, status,
    stripe_checkout_id, stripe_payment_intent_id
)
    ON TABLE public.com_pedido TO stripe_webhook_worker;
GRANT UPDATE (status, stripe_payment_intent_id, pago_em, modificado_em)
    ON TABLE public.com_pedido TO stripe_webhook_worker;

GRANT SELECT (id, id_produto)
    ON TABLE public.com_oferta TO stripe_webhook_worker;
GRANT SELECT (id, id_programa)
    ON TABLE public.com_produto TO stripe_webhook_worker;
GRANT SELECT (id_entidade, stripe_account_id)
    ON TABLE public.com_config_gateway TO stripe_webhook_worker;

GRANT SELECT (id, id_programa, id_usuario)
    ON TABLE public.aca_matricula TO stripe_webhook_worker;
GRANT INSERT (
    id_entidade, id_programa, id_usuario, id_pedido,
    criado_por, modificado_por
)
    ON TABLE public.aca_matricula TO stripe_webhook_worker;
GRANT UPDATE (id_pedido, modificado_em)
    ON TABLE public.aca_matricula TO stripe_webhook_worker;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_stripe_webhook_evento'
          AND p.polname = 'com_stripe_webhook_evento_owner_all'
    ) THEN
        CREATE POLICY com_stripe_webhook_evento_owner_all
            ON public.com_stripe_webhook_evento
            FOR ALL TO stripe_webhook_worker
            USING (true)
            WITH CHECK (true);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_pedido'
          AND p.polname = 'com_stripe_webhook_pedido_owner_select'
    ) THEN
        CREATE POLICY com_stripe_webhook_pedido_owner_select
            ON public.com_pedido
            FOR SELECT TO stripe_webhook_worker
            USING (
                stripe_checkout_id IS NOT NULL
                AND status IN ('pendente', 'concluido')
            );
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_pedido'
          AND p.polname = 'com_stripe_webhook_pedido_owner_update'
    ) THEN
        CREATE POLICY com_stripe_webhook_pedido_owner_update
            ON public.com_pedido
            FOR UPDATE TO stripe_webhook_worker
            USING (
                stripe_checkout_id IS NOT NULL
                AND status IN ('pendente', 'concluido')
            )
            WITH CHECK (
                stripe_checkout_id IS NOT NULL
                AND status IN ('pendente', 'concluido')
            );
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_oferta'
          AND p.polname = 'com_stripe_webhook_oferta_owner_select'
    ) THEN
        CREATE POLICY com_stripe_webhook_oferta_owner_select
            ON public.com_oferta
            FOR SELECT TO stripe_webhook_worker
            USING (true);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_produto'
          AND p.polname = 'com_stripe_webhook_produto_owner_select'
    ) THEN
        CREATE POLICY com_stripe_webhook_produto_owner_select
            ON public.com_produto
            FOR SELECT TO stripe_webhook_worker
            USING (true);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_config_gateway'
          AND p.polname = 'com_stripe_webhook_gateway_owner_select'
    ) THEN
        CREATE POLICY com_stripe_webhook_gateway_owner_select
            ON public.com_config_gateway
            FOR SELECT TO stripe_webhook_worker
            USING (true);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'aca_matricula'
          AND p.polname = 'com_stripe_webhook_matricula_owner_select'
    ) THEN
        CREATE POLICY com_stripe_webhook_matricula_owner_select
            ON public.aca_matricula
            FOR SELECT TO stripe_webhook_worker
            USING (true);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'aca_matricula'
          AND p.polname = 'com_stripe_webhook_matricula_owner_insert'
    ) THEN
        CREATE POLICY com_stripe_webhook_matricula_owner_insert
            ON public.aca_matricula
            FOR INSERT TO stripe_webhook_worker
            WITH CHECK (id_pedido IS NOT NULL);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'aca_matricula'
          AND p.polname = 'com_stripe_webhook_matricula_owner_update'
    ) THEN
        CREATE POLICY com_stripe_webhook_matricula_owner_update
            ON public.aca_matricula
            FOR UPDATE TO stripe_webhook_worker
            USING (true)
            WITH CHECK (id_pedido IS NOT NULL);
    END IF;
END;
$$;

-- ============================================================
-- RPC: com_stripe_webhook_confirmar_checkout
-- Uma transição fechada para o webhook verificado do Stripe.
-- A entidade, o programa e o user_expandido são derivados do pedido; os
-- metadados do evento não são tratados como autoridade para esses campos.
-- ============================================================
CREATE OR REPLACE FUNCTION public.com_stripe_webhook_confirmar_checkout(
    p_event_id text,
    p_event_type text,
    p_stripe_account_id text,
    p_checkout_session_id text,
    p_payment_intent_id text,
    p_pedido_id uuid,
    p_payment_status text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_evento_novo integer;
    v_evento_status text;
    v_pedido record;
    v_matricula_id uuid;
BEGIN
    IF p_event_id IS NULL OR p_event_id !~ '^evt_[A-Za-z0-9]+$' THEN
        RAISE EXCEPTION 'event_id Stripe inválido';
    END IF;

    IF p_event_type NOT IN (
        'checkout.session.completed',
        'checkout.session.async_payment_succeeded'
    ) THEN
        RAISE EXCEPTION 'tipo de evento Stripe não suportado';
    END IF;

    IF p_stripe_account_id IS NULL OR btrim(p_stripe_account_id) = '' THEN
        RAISE EXCEPTION 'conta Stripe ausente';
    END IF;

    IF p_checkout_session_id IS NULL OR btrim(p_checkout_session_id) = '' THEN
        RAISE EXCEPTION 'checkout session ausente';
    END IF;

    IF p_pedido_id IS NULL THEN
        RAISE EXCEPTION 'pedido ausente';
    END IF;

    INSERT INTO public.com_stripe_webhook_evento (
        stripe_event_id,
        event_type,
        stripe_account_id,
        checkout_session_id,
        payment_intent_id,
        pedido_id,
        payment_status
    )
    VALUES (
        p_event_id,
        p_event_type,
        p_stripe_account_id,
        p_checkout_session_id,
        p_payment_intent_id,
        p_pedido_id,
        p_payment_status
    )
    ON CONFLICT (stripe_event_id) DO NOTHING;

    GET DIAGNOSTICS v_evento_novo = ROW_COUNT;

    IF v_evento_novo = 0 THEN
        SELECT e.status
        INTO v_evento_status
        FROM public.com_stripe_webhook_evento AS e
        WHERE e.stripe_event_id = p_event_id
        FOR UPDATE;

        IF v_evento_status = 'processado' THEN
            RETURN jsonb_build_object(
                'success', true,
                'duplicate', true,
                'status', 'processado'
            );
        END IF;
    END IF;

    UPDATE public.com_stripe_webhook_evento
    SET status = 'processando',
        tentativas = tentativas + 1,
        ultimo_erro = NULL
    WHERE stripe_event_id = p_event_id;

    IF p_payment_status IS DISTINCT FROM 'paid' THEN
        UPDATE public.com_stripe_webhook_evento
        SET status = 'aguardando_pagamento'
        WHERE stripe_event_id = p_event_id;

        RETURN jsonb_build_object(
            'success', true,
            'status', 'aguardando_pagamento'
        );
    END IF;

    SELECT
        p.id,
        p.id_entidade,
        p.id_usuario,
        p.status,
        p.stripe_checkout_id,
        p.stripe_payment_intent_id,
        o.id AS id_oferta,
        pr.id_programa,
        cg.stripe_account_id AS configured_stripe_account_id
    INTO v_pedido
    FROM public.com_pedido AS p
    JOIN public.com_oferta AS o ON o.id = p.id_oferta
    JOIN public.com_produto AS pr ON pr.id = o.id_produto
    LEFT JOIN public.com_config_gateway AS cg ON cg.id_entidade = p.id_entidade
    WHERE p.id = p_pedido_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'pedido não encontrado';
    END IF;

    IF v_pedido.configured_stripe_account IS DISTINCT FROM p_stripe_account_id THEN
        RAISE EXCEPTION 'conta Stripe não corresponde à entidade do pedido';
    END IF;

    IF v_pedido.stripe_checkout_id IS DISTINCT FROM p_checkout_session_id THEN
        RAISE EXCEPTION 'checkout session não corresponde ao pedido';
    END IF;

    IF v_pedido.status NOT IN ('pendente', 'concluido') THEN
        RAISE EXCEPTION 'pedido não está em estado confirmável';
    END IF;

    IF p_payment_intent_id IS NULL THEN
        RAISE EXCEPTION 'payment_intent ausente para pagamento confirmado';
    END IF;

    IF v_pedido.status = 'pendente' THEN
        UPDATE public.com_pedido
        SET status = 'concluido'::public.tipo_status_pedido,
            stripe_payment_intent_id = COALESCE(p_payment_intent_id, stripe_payment_intent_id),
            pago_em = COALESCE(pago_em, now()),
            modificado_em = now()
        WHERE id = p_pedido_id;
    END IF;

    SELECT m.id
    INTO v_matricula_id
    FROM public.aca_matricula AS m
    WHERE m.id_programa = v_pedido.id_programa
      AND m.id_usuario = v_pedido.id_usuario
    FOR UPDATE;

    IF v_matricula_id IS NULL THEN
        INSERT INTO public.aca_matricula (
            id_entidade,
            id_programa,
            id_usuario,
            id_pedido,
            criado_por,
            modificado_por
        )
        VALUES (
            v_pedido.id_entidade,
            v_pedido.id_programa,
            v_pedido.id_usuario,
            p_pedido_id,
            v_pedido.id_usuario,
            v_pedido.id_usuario
        )
        RETURNING id INTO v_matricula_id;
    ELSE
        UPDATE public.aca_matricula
        SET id_pedido = COALESCE(id_pedido, p_pedido_id),
            modificado_em = now()
        WHERE id = v_matricula_id;
    END IF;

    UPDATE public.com_stripe_webhook_evento
    SET status = 'processado',
        processado_em = now(),
        ultimo_erro = NULL
    WHERE stripe_event_id = p_event_id;

    RETURN jsonb_build_object(
        'success', true,
        'status', 'processado',
        'pedido_id', p_pedido_id,
        'matricula_id', v_matricula_id
    );
END;
$$;

REVOKE ALL ON FUNCTION public.com_stripe_webhook_confirmar_checkout(
    text, text, text, text, text, uuid, text
) FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.com_stripe_webhook_confirmar_checkout(
    text, text, text, text, text, uuid, text
) TO stripe_webhook_worker;

COMMENT ON FUNCTION public.com_stripe_webhook_confirmar_checkout(
    text, text, text, text, text, uuid, text
) IS
    'Confirma checkout Stripe após validação da Edge Function; SECURITY INVOKER machine-only, com RLS/policies e grants mínimos, idempotente, multi-tenant por stripe_account_id e sem acesso para usuários ou service_role.';
