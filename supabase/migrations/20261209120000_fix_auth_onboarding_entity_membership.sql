-- ============================================================
-- Migration: 20261209120000 — Corrige vínculo de papel e entidade
-- ============================================================
-- O vínculo pós-signUp precisa materializar as duas relações que a sessão
-- usa com chaves diferentes:
--   - user_papeis_auth.id_user      -> auth.users.id
--   - user_entidade_user.id_user    -> user_expandido.id
--
-- A versão anterior gravava apenas o papel global e não criava o
-- pertencimento à entidade. Isso fazia app_get_minha_sessao retornar
-- "Usuário não pertence à entidade".
-- ============================================================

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
    v_id_entidade UUID;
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

    -- A origem do vínculo determina papel e entidade; o cliente não escolhe
    -- nenhum dos dois.
    SELECT d.id_entidade
    INTO v_id_entidade
    FROM public.aca_docente AS d
    WHERE d.id_user_expandido = v_user_expandido_id
      AND d.ativo IS TRUE
    ORDER BY d.criado_em NULLS LAST, d.id
    LIMIT 1;

    IF v_id_entidade IS NOT NULL THEN
        v_papel_nome := 'aca_docente';
    ELSE
        SELECT m.id_entidade
        INTO v_id_entidade
        FROM public.aca_matricula AS m
        WHERE m.id_usuario = v_user_expandido_id
        ORDER BY m.criado_em DESC NULLS LAST, m.id
        LIMIT 1;

        IF v_id_entidade IS NOT NULL THEN
            v_papel_nome := 'aca_estudante';
        ELSE
            SELECT i.id_entidade
            INTO v_id_entidade
            FROM public.aca_processo_seletivo_inscricoes AS i
            WHERE i.id_usuario = v_user_expandido_id
            ORDER BY i.criado_em DESC NULLS LAST, i.id
            LIMIT 1;

            IF v_id_entidade IS NOT NULL THEN
                v_papel_nome := 'aca_candidato';
            END IF;
        END IF;
    END IF;

    IF v_id_entidade IS NULL OR v_papel_nome IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Não foi possível identificar a entidade acadêmica desta conta.'
        );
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

    -- user_entidade_user usa o UUID de user_expandido.
    IF NOT EXISTS (
        SELECT 1
        FROM public.user_entidade_user AS ueu
        WHERE ueu.id_user = v_user_expandido_id
          AND ueu.id_entidade = v_id_entidade
    ) THEN
        INSERT INTO public.user_entidade_user (id_user, id_entidade)
        VALUES (v_user_expandido_id, v_id_entidade);
    END IF;

    -- Converte eventual papel global criado pela versão anterior para o
    -- escopo correto. Se já houver o papel por entidade, não duplica.
    UPDATE public.user_papeis_auth AS pa
    SET id_entidade = v_id_entidade
    WHERE pa.id_user = p_id_user
      AND pa.id_papel = v_papel_id
      AND pa.id_entidade IS NULL
      AND NOT EXISTS (
          SELECT 1
          FROM public.user_papeis_auth AS existente
          WHERE existente.id_user = p_id_user
            AND existente.id_papel = v_papel_id
            AND existente.id_entidade = v_id_entidade
      );

    IF NOT EXISTS (
        SELECT 1
        FROM public.user_papeis_auth AS pa
        WHERE pa.id_user = p_id_user
          AND pa.id_papel = v_papel_id
          AND pa.id_entidade = v_id_entidade
    ) THEN
        INSERT INTO public.user_papeis_auth (id_user, id_papel, id_entidade)
        VALUES (p_id_user, v_papel_id, v_id_entidade);
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'id_user_expandido', v_user_expandido_id,
        'id_entidade', v_id_entidade,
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
'Onboarding público transitório: valida auth.users e email, deriva papel e entidade pela relação acadêmica, cria user_entidade_user e papel por entidade em operação idempotente SECURITY DEFINER.';

-- Repara contas já vinculadas que possuem relação acadêmica, sem tocar em
-- contas genéricas. A operação é idempotente e cobre a Marina sem exigir
-- apagar o cadastro acadêmico.
DO $$
DECLARE
    v_item RECORD;
    v_papel_id UUID;
BEGIN
    FOR v_item IN
        SELECT
            ue.id AS id_user_expandido,
            ue.id_user AS id_auth,
            COALESCE(doc.id_entidade, mat.id_entidade, ins.id_entidade) AS id_entidade,
            CASE
                WHEN doc.id_entidade IS NOT NULL THEN 'aca_docente'
                WHEN mat.id_entidade IS NOT NULL THEN 'aca_estudante'
                WHEN ins.id_entidade IS NOT NULL THEN 'aca_candidato'
            END AS papel_nome
        FROM public.user_expandido AS ue
        LEFT JOIN LATERAL (
            SELECT d.id_entidade
            FROM public.aca_docente AS d
            WHERE d.id_user_expandido = ue.id
              AND d.ativo IS TRUE
            ORDER BY d.criado_em NULLS LAST, d.id
            LIMIT 1
        ) AS doc ON TRUE
        LEFT JOIN LATERAL (
            SELECT m.id_entidade
            FROM public.aca_matricula AS m
            WHERE m.id_usuario = ue.id
            ORDER BY m.criado_em DESC NULLS LAST, m.id
            LIMIT 1
        ) AS mat ON TRUE
        LEFT JOIN LATERAL (
            SELECT i.id_entidade
            FROM public.aca_processo_seletivo_inscricoes AS i
            WHERE i.id_usuario = ue.id
            ORDER BY i.criado_em DESC NULLS LAST, i.id
            LIMIT 1
        ) AS ins ON TRUE
        WHERE ue.id_user IS NOT NULL
          AND COALESCE(doc.id_entidade, mat.id_entidade, ins.id_entidade) IS NOT NULL
    LOOP
        IF NOT EXISTS (
            SELECT 1
            FROM public.user_entidade_user AS ueu
            WHERE ueu.id_user = v_item.id_user_expandido
              AND ueu.id_entidade = v_item.id_entidade
        ) THEN
            INSERT INTO public.user_entidade_user (id_user, id_entidade)
            VALUES (v_item.id_user_expandido, v_item.id_entidade);
        END IF;

        SELECT p.id
        INTO v_papel_id
        FROM public.user_papeis AS p
        WHERE p.nome = v_item.papel_nome
        LIMIT 1;

        IF v_papel_id IS NOT NULL THEN
            UPDATE public.user_papeis_auth AS pa
            SET id_entidade = v_item.id_entidade
            WHERE pa.id_user = v_item.id_auth
              AND pa.id_papel = v_papel_id
              AND pa.id_entidade IS NULL
              AND NOT EXISTS (
                  SELECT 1
                  FROM public.user_papeis_auth AS existente
                  WHERE existente.id_user = v_item.id_auth
                    AND existente.id_papel = v_papel_id
                    AND existente.id_entidade = v_item.id_entidade
              );

            IF NOT EXISTS (
                SELECT 1
                FROM public.user_papeis_auth AS pa
                WHERE pa.id_user = v_item.id_auth
                  AND pa.id_papel = v_papel_id
                  AND pa.id_entidade = v_item.id_entidade
            ) THEN
                INSERT INTO public.user_papeis_auth (id_user, id_papel, id_entidade)
                VALUES (v_item.id_auth, v_papel_id, v_item.id_entidade);
            END IF;
        END IF;
    END LOOP;
END;
$$;
