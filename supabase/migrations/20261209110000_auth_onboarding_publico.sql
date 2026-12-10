-- ============================================================
-- Migration: 20261209110000 — Onboarding público transitório
-- ============================================================
-- O signUp do Supabase pode criar auth.users sem entregar uma sessão ao
-- navegador. O vínculo pós-signUp, portanto, precisa funcionar como anon.
--
-- Esta RPC é uma exceção SECURITY DEFINER estreita para a transição do
-- EduClick. Ela nunca confia no auth_id como identidade: consulta auth.users,
-- compara o email e exige código de pré-cadastro já validado quando existe
-- uma pessoa previamente cadastrada.
-- ============================================================

-- A confirmação do código é a prova transitória usada pelo vínculo público.
CREATE OR REPLACE FUNCTION public.aca_verificar_codigo(
    p_id_user_expandido UUID,
    p_codigo TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user RECORD;
    v_hash_input TEXT;
BEGIN
    SELECT codigo_verificacao_hash,
           codigo_verificacao_expira,
           codigo_verificacao_tentativas,
           email_verificado
    INTO v_user
    FROM public.user_expandido
    WHERE id = p_id_user_expandido;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Usuário não encontrado.'
        );
    END IF;

    IF v_user.email_verificado IS TRUE THEN
        RETURN jsonb_build_object(
            'success', true,
            'message', 'Email já foi verificado.'
        );
    END IF;

    IF v_user.codigo_verificacao_hash IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Nenhum código de verificação foi gerado. Solicite um novo.'
        );
    END IF;

    IF v_user.codigo_verificacao_expira < NOW() THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Código expirado. Solicite um novo.'
        );
    END IF;

    IF v_user.codigo_verificacao_tentativas >= 5 THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Muitas tentativas. Solicite um novo código.'
        );
    END IF;

    UPDATE public.user_expandido
    SET codigo_verificacao_tentativas = codigo_verificacao_tentativas + 1
    WHERE id = p_id_user_expandido;

    v_hash_input := encode(sha256(p_codigo::bytea), 'hex');

    IF v_hash_input = v_user.codigo_verificacao_hash THEN
        UPDATE public.user_expandido
        SET email_verificado = true,
            codigo_verificacao_hash = NULL,
            codigo_verificacao_expira = NULL,
            codigo_verificacao_tentativas = 0
        WHERE id = p_id_user_expandido;

        RETURN jsonb_build_object(
            'success', true,
            'message', 'Email verificado com sucesso!'
        );
    END IF;

    RETURN jsonb_build_object(
        'success', false,
        'message', 'Código inválido. Tentativas restantes: ' ||
            (5 - v_user.codigo_verificacao_tentativas)
    );
END;
$$;

ALTER FUNCTION public.aca_verificar_codigo(UUID, TEXT)
    SET search_path = public, pg_temp;

REVOKE ALL ON FUNCTION public.aca_verificar_codigo(UUID, TEXT)
    FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.aca_verificar_codigo(UUID, TEXT)
    TO anon, authenticated;

-- Vínculo público usado depois do signUp. O papel é derivado do banco:
-- docente ativo > estudante com matrícula > candidato.
CREATE OR REPLACE FUNCTION public.aca_vincular_auth_user_public(
    p_id_user_expandido UUID DEFAULT NULL,
    p_id_user UUID DEFAULT NULL,
    p_email TEXT DEFAULT NULL,
    p_nome TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
    v_auth_email TEXT;
    v_user_email TEXT;
    v_user_expandido_id UUID;
    v_existing_auth_id UUID;
    v_email_verificado BOOLEAN;
    v_papel_nome TEXT;
    v_papel_id UUID;
BEGIN
    IF p_id_user IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Conta Auth não informada.'
        );
    END IF;

    SELECT lower(btrim(u.email))
    INTO v_auth_email
    FROM auth.users AS u
    WHERE u.id = p_id_user;

    IF v_auth_email IS NULL OR v_auth_email = '' THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Conta Auth não encontrada.'
        );
    END IF;

    IF NULLIF(lower(btrim(coalesce(p_email, ''))), '') IS NOT NULL
       AND lower(btrim(p_email)) <> v_auth_email THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'O email informado não corresponde à conta Auth.'
        );
    END IF;

    IF p_id_user_expandido IS NULL THEN
        SELECT ue.id, ue.id_user, lower(btrim(ue.email)), ue.email_verificado
        INTO v_user_expandido_id, v_existing_auth_id, v_user_email, v_email_verificado
        FROM public.user_expandido AS ue
        WHERE ue.id_user = p_id_user
           OR (
               ue.id_user IS NULL
               AND lower(btrim(ue.email)) = v_auth_email
           )
        ORDER BY (ue.id_user = p_id_user) DESC, ue.criado_em NULLS LAST
        LIMIT 1;

        IF v_user_expandido_id IS NULL THEN
            INSERT INTO public.user_expandido (
                id_user,
                nome_completo,
                email,
                email_verificado
            )
            VALUES (
                p_id_user,
                coalesce(nullif(btrim(p_nome), ''), split_part(v_auth_email, '@', 1)),
                v_auth_email,
                true
            )
            RETURNING id INTO v_user_expandido_id;
        ELSE
            IF v_existing_auth_id IS NOT NULL AND v_existing_auth_id <> p_id_user THEN
                RETURN jsonb_build_object(
                    'success', false,
                    'message', 'A pessoa já está vinculada a outra conta.'
                );
            END IF;

            IF v_existing_auth_id IS NULL AND v_email_verificado IS NOT TRUE THEN
                RETURN jsonb_build_object(
                    'success', false,
                    'message', 'O pré-cadastro exige confirmação por código.'
                );
            END IF;

            UPDATE public.user_expandido
            SET id_user = p_id_user,
                nome_completo = coalesce(nullif(btrim(p_nome), ''), nome_completo),
                email = v_auth_email
            WHERE id = v_user_expandido_id;
        END IF;
    ELSE
        SELECT ue.email,
               ue.id_user,
               ue.email_verificado
        INTO v_user_email, v_existing_auth_id, v_email_verificado
        FROM public.user_expandido AS ue
        WHERE ue.id = p_id_user_expandido;

        IF NOT FOUND THEN
            RETURN jsonb_build_object(
                'success', false,
                'message', 'Pré-cadastro não encontrado.'
            );
        END IF;

        IF lower(btrim(v_user_email)) <> v_auth_email THEN
            RETURN jsonb_build_object(
                'success', false,
                'message', 'O email da conta não corresponde ao pré-cadastro.'
            );
        END IF;

        IF v_email_verificado IS NOT TRUE THEN
            RETURN jsonb_build_object(
                'success', false,
                'message', 'O código de verificação ainda não foi confirmado.'
            );
        END IF;

        IF v_existing_auth_id IS NOT NULL AND v_existing_auth_id <> p_id_user THEN
            RETURN jsonb_build_object(
                'success', false,
                'message', 'A pessoa já está vinculada a outra conta.'
            );
        END IF;

        UPDATE public.user_expandido
        SET id_user = p_id_user,
            email = v_auth_email
        WHERE id = p_id_user_expandido
          AND (id_user IS NULL OR id_user = p_id_user);

        v_user_expandido_id := p_id_user_expandido;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.aca_docente AS d
        WHERE d.id_user_expandido = v_user_expandido_id
          AND d.ativo IS TRUE
    ) THEN
        v_papel_nome := 'aca_docente';
    ELSIF EXISTS (
        SELECT 1
        FROM public.aca_matricula AS m
        WHERE m.id_usuario = v_user_expandido_id
    ) THEN
        v_papel_nome := 'aca_estudante';
    ELSE
        v_papel_nome := 'aca_candidato';
    END IF;

    SELECT p.id
    INTO v_papel_id
    FROM public.user_papeis AS p
    WHERE p.nome = v_papel_nome
    LIMIT 1;

    IF v_papel_id IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Papel acadêmico não configurado.'
        );
    END IF;

    INSERT INTO public.user_papeis_auth (id_user, id_papel)
    VALUES (p_id_user, v_papel_id)
    ON CONFLICT DO NOTHING;

    RETURN jsonb_build_object(
        'success', true,
        'id_user_expandido', v_user_expandido_id,
        'papel', v_papel_nome
    );
EXCEPTION
    WHEN OTHERS THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Não foi possível concluir o vínculo da conta.'
        );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_vincular_auth_user_public(UUID, UUID, TEXT, TEXT)
    FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.aca_vincular_auth_user_public(UUID, UUID, TEXT, TEXT)
    TO anon, authenticated;

COMMENT ON FUNCTION public.aca_vincular_auth_user_public(UUID, UUID, TEXT, TEXT) IS
'Onboarding público transitório: valida auth.users e email, exige código confirmado para pré-cadastros, deriva papel e vincula em uma única operação SECURITY DEFINER.';
