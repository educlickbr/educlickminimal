-- ============================================================
-- Stripe Connect OAuth state
-- Data: 2026-12-03
--
-- Estado opaco, autenticado pela sessão e consumido uma única vez.
-- O callback não confia em payload Base64 para escolher a entidade.
-- ============================================================

CREATE TABLE IF NOT EXISTS public.com_stripe_connect_oauth_state (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_auth             uuid NOT NULL,
    id_user_expandido   uuid NOT NULL REFERENCES public.user_expandido(id) ON DELETE CASCADE,
    id_entidade         uuid NOT NULL REFERENCES public.user_entidades(id) ON DELETE CASCADE,
    state_hash          text NOT NULL UNIQUE,
    expires_at          timestamptz NOT NULL,
    consumed_at         timestamptz,
    criado_em           timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_com_stripe_connect_state_expiry
    ON public.com_stripe_connect_oauth_state (expires_at);

ALTER TABLE public.com_stripe_connect_oauth_state ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.com_stripe_connect_oauth_state
    FROM PUBLIC, anon, service_role;
GRANT SELECT, INSERT, UPDATE
    ON TABLE public.com_stripe_connect_oauth_state
    TO authenticated;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_stripe_connect_oauth_state'
          AND p.polname = 'com_stripe_connect_state_insert_own'
    ) THEN
        CREATE POLICY com_stripe_connect_state_insert_own
            ON public.com_stripe_connect_oauth_state
            FOR INSERT TO authenticated
            WITH CHECK (
                id_auth = auth.uid()
                AND id_user_expandido = (
                    SELECT ue.id
                    FROM public.user_expandido AS ue
                    WHERE ue.id_user = auth.uid()
                    LIMIT 1
                )
                AND EXISTS (
                    SELECT 1
                    FROM public.user_entidade_user AS ueu
                    WHERE ueu.id_user = id_user_expandido
                      AND ueu.id_entidade = com_stripe_connect_oauth_state.id_entidade
                )
            );
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_stripe_connect_oauth_state'
          AND p.polname = 'com_stripe_connect_state_select_own'
    ) THEN
        CREATE POLICY com_stripe_connect_state_select_own
            ON public.com_stripe_connect_oauth_state
            FOR SELECT TO authenticated
            USING (id_auth = auth.uid());
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_stripe_connect_oauth_state'
          AND p.polname = 'com_stripe_connect_state_consume_own'
    ) THEN
        CREATE POLICY com_stripe_connect_state_consume_own
            ON public.com_stripe_connect_oauth_state
            FOR UPDATE TO authenticated
            USING (
                id_auth = auth.uid()
                AND consumed_at IS NULL
                AND expires_at > now()
            )
            WITH CHECK (
                id_auth = auth.uid()
                AND consumed_at IS NOT NULL
            );
    END IF;
END;
$$;

-- ============================================================
-- RPC: com_stripe_connect_state_issue
-- Cria um estado somente para a sessão autenticada e uma entidade da qual
-- ela é membro. SECURITY INVOKER preserva RLS; nenhum segredo privilegiado
-- ou identidade fornecida pelo cliente vira autoridade.
-- ============================================================
CREATE OR REPLACE FUNCTION public.com_stripe_connect_state_issue(
    p_id_entidade uuid,
    p_state_hash text,
    p_expires_at timestamptz
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user_expandido_id uuid;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Sessão autenticada obrigatória';
    END IF;

    IF p_state_hash IS NULL OR p_state_hash !~ '^[0-9a-f]{64}$' THEN
        RAISE EXCEPTION 'state hash inválido';
    END IF;

    IF p_expires_at <= now() OR p_expires_at > now() + interval '15 minutes' THEN
        RAISE EXCEPTION 'expiração de state inválida';
    END IF;

    SELECT ue.id
    INTO v_user_expandido_id
    FROM public.user_expandido AS ue
    JOIN public.user_entidade_user AS ueu ON ueu.id_user = ue.id
    WHERE ue.id_user = auth.uid()
      AND ueu.id_entidade = p_id_entidade
    LIMIT 1;

    IF v_user_expandido_id IS NULL THEN
        RAISE EXCEPTION 'Sessão não autorizada para esta entidade';
    END IF;

    INSERT INTO public.com_stripe_connect_oauth_state (
        id_auth,
        id_user_expandido,
        id_entidade,
        state_hash,
        expires_at
    )
    VALUES (
        auth.uid(),
        v_user_expandido_id,
        p_id_entidade,
        p_state_hash,
        p_expires_at
    );

    RETURN jsonb_build_object('success', true);
END;
$$;

REVOKE ALL ON FUNCTION public.com_stripe_connect_state_issue(uuid, text, timestamptz)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.com_stripe_connect_state_issue(uuid, text, timestamptz)
    TO authenticated;

COMMENT ON FUNCTION public.com_stripe_connect_state_issue(uuid, text, timestamptz) IS
    'Emite estado opaco de OAuth Connect vinculado à sessão, user_expandido e entidade; SECURITY INVOKER e uso único no consumo.';

-- ============================================================
-- RPC: com_stripe_connect_state_consume
-- Consome atomicamente um state válido da sessão atual. Um segundo consumo
-- não encontra a linha elegível e falha, impedindo replay.
-- ============================================================
CREATE OR REPLACE FUNCTION public.com_stripe_connect_state_consume(
    p_state_hash text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_id_entidade uuid;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Sessão autenticada obrigatória';
    END IF;

    IF p_state_hash IS NULL OR p_state_hash !~ '^[0-9a-f]{64}$' THEN
        RAISE EXCEPTION 'state hash inválido';
    END IF;

    UPDATE public.com_stripe_connect_oauth_state AS s
    SET consumed_at = now()
    WHERE s.state_hash = p_state_hash
      AND s.id_auth = auth.uid()
      AND s.consumed_at IS NULL
      AND s.expires_at > now()
    RETURNING s.id_entidade INTO v_id_entidade;

    IF v_id_entidade IS NULL THEN
        RAISE EXCEPTION 'state inválido, expirado ou já utilizado';
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'id_entidade', v_id_entidade
    );
END;
$$;

REVOKE ALL ON FUNCTION public.com_stripe_connect_state_consume(text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.com_stripe_connect_state_consume(text)
    TO authenticated;

COMMENT ON FUNCTION public.com_stripe_connect_state_consume(text) IS
    'Consome uma única vez o state OAuth Connect da sessão autenticada; valida replay e retorna somente a entidade vinculada.';
