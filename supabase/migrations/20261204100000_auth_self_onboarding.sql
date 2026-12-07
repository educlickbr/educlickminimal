-- ============================================================
-- Migration: 20261204100000 — Onboarding próprio autenticado
-- ============================================================
-- O cadastro público cria a conta no Supabase Auth. A associação de negócio
-- só acontece depois que existe uma sessão authenticated; o navegador nunca
-- escolhe auth_id, papel ou entidade como autoridade.
--
-- auth_onboard_self_identity é INVOKER: a identidade vem de auth.uid() e as
-- policies de RLS autorizam somente a própria linha e o papel candidato.
--
-- auth_onboard_self_entity é uma exceção DEFINER estreita e temporária: a
-- policy histórica de user_entidade_user só permite inserção administrativa,
-- mas o cadastro autenticado precisa criar o vínculo inicial. A função deriva
-- auth.uid(), resolve o domínio internamente e permite somente o primeiro
-- vínculo do próprio candidato. Recebe EXECUTE somente de authenticated; não
-- concede acesso a anon, PUBLIC ou service_role.
-- ============================================================

-- ------------------------------------------------------------
-- 1. RLS: identidade própria durante o primeiro login
-- ------------------------------------------------------------
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_policies
        WHERE schemaname = 'public'
          AND tablename = 'user_expandido'
          AND policyname = 'user_expandido: authenticated cria própria identidade'
    ) THEN
        CREATE POLICY "user_expandido: authenticated cria própria identidade"
            ON public.user_expandido
            FOR INSERT
            TO authenticated
            WITH CHECK (
                id_user = auth.uid()
                AND lower(btrim(email)) = lower(btrim(auth.jwt() ->> 'email'))
            );
    END IF;
END;
$$;

-- ------------------------------------------------------------
-- 2. RPC INVOKER: cria/vincula a identidade e o papel candidato
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.auth_onboard_self_identity(
    p_nome text DEFAULT NULL,
    p_sobrenome text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_auth_id uuid := auth.uid();
    v_email text := lower(btrim(auth.jwt() ->> 'email'));
    v_user_expandido_id uuid;
    v_papel_id uuid;
    v_nome text;
    v_existing_auth_id uuid;
BEGIN
    IF v_auth_id IS NULL OR v_email IS NULL OR v_email = '' THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Sessão autenticada com email obrigatória.'
        );
    END IF;

    v_nome := nullif(
        btrim(concat_ws(' ', nullif(btrim(p_nome), ''), nullif(btrim(p_sobrenome), ''))),
        ''
    );

    SELECT ue.id, ue.id_user
    INTO v_user_expandido_id, v_existing_auth_id
    FROM public.user_expandido AS ue
    WHERE ue.id_user = v_auth_id
       OR (
           ue.id_user IS NULL
           AND lower(btrim(ue.email)) = v_email
       )
    ORDER BY (ue.id_user = v_auth_id) DESC, ue.criado_em NULLS LAST
    LIMIT 1;

    IF v_user_expandido_id IS NULL THEN
        INSERT INTO public.user_expandido (
            id_user,
            nome_completo,
            email,
            email_verificado
        )
        VALUES (
            v_auth_id,
            coalesce(v_nome, split_part(v_email, '@', 1)),
            v_email,
            true
        )
        RETURNING id INTO v_user_expandido_id;
    ELSE
        IF v_existing_auth_id IS NOT NULL AND v_existing_auth_id <> v_auth_id THEN
            RETURN jsonb_build_object(
                'success', false,
                'message', 'A conta já está vinculada a outra pessoa.'
            );
        END IF;

        -- A policy de UPDATE só permite assumir uma linha pré-cadastrada
        -- (id_user IS NULL). Uma identidade já vinculada ao mesmo auth_id
        -- permanece intacta; não há motivo para reescrevê-la no login.
        IF v_existing_auth_id IS NULL THEN
            UPDATE public.user_expandido
            SET id_user = v_auth_id,
                nome_completo = coalesce(v_nome, nome_completo),
                email = v_email,
                email_verificado = true
            WHERE id = v_user_expandido_id;
        END IF;
    END IF;

    SELECT up.id
    INTO v_papel_id
    FROM public.user_papeis AS up
    WHERE up.nome = 'aca_candidato'
    LIMIT 1;

    IF v_papel_id IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Papel candidato não configurado.'
        );
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.user_papeis_auth AS pa
        WHERE pa.id_user = v_auth_id
          AND pa.id_papel = v_papel_id
          AND pa.id_entidade IS NULL
    ) THEN
        INSERT INTO public.user_papeis_auth (id_user, id_papel)
        VALUES (v_auth_id, v_papel_id);
    END IF;

    RETURN jsonb_build_object('success', true);
EXCEPTION
    WHEN OTHERS THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Não foi possível concluir o cadastro.'
        );
END;
$$;

REVOKE ALL ON FUNCTION public.auth_onboard_self_identity(text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.auth_onboard_self_identity(text, text) FROM anon;
REVOKE ALL ON FUNCTION public.auth_onboard_self_identity(text, text) FROM service_role;
GRANT EXECUTE ON FUNCTION public.auth_onboard_self_identity(text, text) TO authenticated;

-- ------------------------------------------------------------
-- 3. Exceção mínima: vínculo inicial da entidade pelo domínio
-- ------------------------------------------------------------
DROP FUNCTION IF EXISTS public.auth_onboard_self_entity(uuid, text);

CREATE OR REPLACE FUNCTION public.auth_onboard_self_entity(
    p_dominio text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_auth_id uuid := auth.uid();
    v_dominio text;
    v_user_expandido_id uuid;
    v_id_entidade uuid;
    v_papel_id uuid;
BEGIN
    IF v_auth_id IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Sessão autenticada obrigatória.'
        );
    END IF;

    v_dominio := lower(
        regexp_replace(
            regexp_replace(btrim(coalesce(p_dominio, '')), '^https?://', ''),
            '[:/].*$',
            ''
        )
    );

    IF v_dominio = '' THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Domínio é obrigatório.'
        );
    END IF;

    SELECT ent.id
    INTO v_id_entidade
    FROM public.user_entidades AS ent
    WHERE ent.dominios @> jsonb_build_array(v_dominio)
    LIMIT 1;

    IF v_id_entidade IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Nenhuma entidade corresponde ao domínio atual.'
        );
    END IF;

    SELECT ue.id
    INTO v_user_expandido_id
    FROM public.user_expandido AS ue
    WHERE ue.id_user = v_auth_id
    LIMIT 1;

    IF v_user_expandido_id IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Identidade de negócio não encontrada.'
        );
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.user_entidade_user AS ueu
        WHERE ueu.id_user = v_user_expandido_id
          AND ueu.id_entidade = v_id_entidade
    ) THEN
        RETURN jsonb_build_object('success', true);
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.user_entidade_user AS ueu
        WHERE ueu.id_user = v_user_expandido_id
    ) THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'A conta já possui vínculo com outra entidade.'
        );
    END IF;

    SELECT up.id
    INTO v_papel_id
    FROM public.user_papeis AS up
    WHERE up.nome = 'aca_candidato'
    LIMIT 1;

    IF v_papel_id IS NULL OR NOT EXISTS (
        SELECT 1
        FROM public.user_papeis_auth AS pa
        WHERE pa.id_user = v_auth_id
          AND pa.id_papel = v_papel_id
          AND pa.id_entidade IS NULL
    ) THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'O onboarding de candidato não está disponível.'
        );
    END IF;

    INSERT INTO public.user_entidade_user (id_entidade, id_user)
    VALUES (v_id_entidade, v_user_expandido_id);

    -- O papel provisório criado no passo anterior começa global para que a
    -- primeira sessão possa ser montada. Depois que o domínio foi validado,
    -- restringimos esse papel à entidade do host; somente o vínculo recém
    -- criado para o próprio auth_id é elegível para esta atualização.
    UPDATE public.user_papeis_auth AS pa
    SET id_entidade = v_id_entidade
    WHERE pa.id_user = v_auth_id
      AND pa.id_entidade IS NULL
      AND pa.id_papel = (
          SELECT up.id
          FROM public.user_papeis AS up
          WHERE up.nome = 'aca_candidato'
          LIMIT 1
      );

    RETURN jsonb_build_object('success', true);
EXCEPTION
    WHEN OTHERS THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Não foi possível concluir o vínculo da entidade.'
        );
END;
$$;

REVOKE ALL ON FUNCTION public.auth_onboard_self_entity(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.auth_onboard_self_entity(text) FROM anon;
REVOKE ALL ON FUNCTION public.auth_onboard_self_entity(text) FROM service_role;
GRANT EXECUTE ON FUNCTION public.auth_onboard_self_entity(text) TO authenticated;

COMMENT ON FUNCTION public.auth_onboard_self_identity(text, text) IS
'Onboarding autenticado INVOKER: deriva auth.uid(), cria/vincula a própria identidade e atribui somente aca_candidato.';

COMMENT ON FUNCTION public.auth_onboard_self_entity(text) IS
'Exceção autenticada mínima: resolve o domínio internamente e cria somente o primeiro vínculo próprio de candidato. Não usa service_role.';
