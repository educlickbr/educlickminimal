-- ============================================================
-- Migration: 20261130100000 — Hardening do onboarding pós-signUp
-- ============================================================
-- O vínculo e a atribuição de papel acontecem depois do signUp.
-- Portanto, estas RPCs devem operar como authenticated + INVOKER.
--
-- As policies abaixo são mínimas e só cobrem o próprio email da
-- sessão e os papéis acadêmicos do onboarding. Não são concedidos
-- privilégios a anon, PUBLIC ou service_role.
-- ============================================================

-- ------------------------------------------------------------
-- 1. user_expandido: leitura e vínculo do próprio pré-cadastro
-- ------------------------------------------------------------
-- A leitura é necessária porque uma RPC INVOKER sujeita ao RLS
-- precisa localizar a linha antes de executar o UPDATE. Ela só
-- expõe linhas sem vínculo cujo email coincide com a sessão.
CREATE POLICY "user_expandido: authenticated lê próprio pré-cadastro"
    ON public.user_expandido
    FOR SELECT
    TO authenticated
    USING (
        id_user = auth.uid()
        OR (
            id_user IS NULL
            AND lower(btrim(email)) = lower(btrim(auth.jwt() ->> 'email'))
        )
    );

CREATE POLICY "user_expandido: authenticated vincula próprio pré-cadastro"
    ON public.user_expandido
    FOR UPDATE
    TO authenticated
    USING (
        id_user IS NULL
        AND lower(btrim(email)) = lower(btrim(auth.jwt() ->> 'email'))
    )
    WITH CHECK (
        id_user = auth.uid()
        AND lower(btrim(email)) = lower(btrim(auth.jwt() ->> 'email'))
    );

-- ------------------------------------------------------------
-- 2. user_papeis_auth: autoatribuição limitada pós-vínculo
-- ------------------------------------------------------------
-- O papel aca_docente é protegido por uma policy de domínio que
-- exige papel aca_* e entidade no JWT. Durante o onboarding esses
-- claims ainda não existem. Esta exceção de leitura só expõe o
-- cadastro docente ativo associado ao próprio user_expandido.
CREATE POLICY "aca_docente: authenticated lê próprio cadastro ativo"
    ON public.aca_docente
    FOR SELECT
    TO authenticated
    USING (
        ativo IS TRUE
        AND id_user_expandido IN (
            SELECT ue.id
            FROM public.user_expandido AS ue
            WHERE ue.id_user = auth.uid()
        )
    );

-- A policy administrativa histórica permanece intacta. Esta policy
-- adicional cobre somente o INSERT do próprio usuário no onboarding.
-- Papéis administrativos e quaisquer papéis fora do catálogo explícito
-- ficam fora desta policy e também são rejeitados pela RPC.
CREATE POLICY "user_papeis_auth: onboarding próprio"
    ON public.user_papeis_auth
    FOR INSERT
    TO authenticated
    WITH CHECK (
        id_user = auth.uid()
        AND EXISTS (
            SELECT 1
            FROM public.user_expandido AS ue
            WHERE ue.id_user = auth.uid()
        )
        AND EXISTS (
            SELECT 1
            FROM public.user_papeis AS up
            WHERE up.id = id_papel
              AND up.nome IN ('aca_candidato', 'aca_docente', 'aca_estudante')
              AND (
                  up.nome = 'aca_candidato'
                  OR (
                      up.nome = 'aca_docente'
                      AND EXISTS (
                          SELECT 1
                          FROM public.aca_docente AS ad
                          JOIN public.user_expandido AS ue_docente
                            ON ue_docente.id = ad.id_user_expandido
                          WHERE ue_docente.id_user = auth.uid()
                            AND ad.ativo IS TRUE
                      )
                  )
                  OR (
                      up.nome = 'aca_estudante'
                      AND EXISTS (
                          SELECT 1
                          FROM public.aca_matricula AS am
                          JOIN public.user_expandido AS ue_estudante
                            ON ue_estudante.id = am.id_usuario
                          WHERE ue_estudante.id_user = auth.uid()
                      )
                  )
              )
        )
    );

-- ------------------------------------------------------------
-- 3. RPC: aca_vincular_auth_user
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.aca_vincular_auth_user(
    p_id_user_expandido UUID,
    p_id_user UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_auth_email TEXT;
    v_user_email TEXT;
    v_existing_auth_id UUID;
    v_matching_people_count INTEGER;
BEGIN
    v_auth_email := lower(btrim(auth.jwt() ->> 'email'));

    IF auth.uid() IS NULL OR v_auth_email IS NULL OR v_auth_email = '' THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Sessão autenticada com email obrigatória.'
        );
    END IF;

    IF p_id_user IS NULL OR p_id_user <> auth.uid() THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'O usuário da sessão não corresponde ao vínculo solicitado.'
        );
    END IF;

    SELECT lower(btrim(ue.email)), ue.id_user
    INTO v_user_email, v_existing_auth_id
    FROM public.user_expandido AS ue
    WHERE ue.id = p_id_user_expandido;

    IF v_user_email IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Usuário pré-cadastrado não encontrado.'
        );
    END IF;

    IF v_user_email <> v_auth_email THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'O email da sessão não corresponde ao pré-cadastro.'
        );
    END IF;

    -- Uma chamada repetida após o vínculo é idempotente. O alvo já
    -- pertence à própria sessão e não depende de ainda estar pendente.
    IF v_existing_auth_id = auth.uid() THEN
        RETURN jsonb_build_object('success', true);
    END IF;

    IF v_existing_auth_id IS NOT NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'A pessoa pré-cadastrada já possui outra conta vinculada.'
        );
    END IF;

    -- Só o caminho pendente precisa de lock. A condição reproduz a
    -- policy de UPDATE e evita bloquear uma chamada idempotente já
    -- vinculada, que não pode ser atualizada pelo usuário.
    SELECT lower(btrim(ue.email)), ue.id_user
    INTO v_user_email, v_existing_auth_id
    FROM public.user_expandido AS ue
    WHERE ue.id = p_id_user_expandido
      AND ue.id_user IS NULL
      AND lower(btrim(ue.email)) = v_auth_email
    FOR UPDATE;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Usuário pré-cadastrado não encontrado.'
        );
    END IF;

    SELECT count(*)::INTEGER
    INTO v_matching_people_count
    FROM public.user_expandido AS ue
    WHERE ue.id_user IS NULL
      AND lower(btrim(ue.email)) = v_auth_email;

    IF v_matching_people_count <> 1 THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'O email da sessão não identifica uma única pessoa pré-cadastrada.'
        );
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.user_expandido AS ue
        WHERE ue.id_user = auth.uid()
          AND ue.id <> p_id_user_expandido
    ) THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'A conta já está vinculada a outra pessoa.'
        );
    END IF;

    -- O RLS aplica USING ao registro pré-cadastrado e WITH CHECK ao
    -- registro já vinculado. O auth_id efetivo vem da sessão, não do
    -- parâmetro recebido. A condição também torna a escrita atômica
    -- contra uma segunda tentativa concorrente.
    UPDATE public.user_expandido
    SET id_user = auth.uid()
    WHERE id = p_id_user_expandido
      AND id_user IS NULL
      AND lower(btrim(email)) = v_auth_email;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'O vínculo não pôde ser concluído.'
        );
    END IF;

    RETURN jsonb_build_object('success', true);
END;
$$;

-- ------------------------------------------------------------
-- 4. RPC: aca_atribuir_papel_auth
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.aca_atribuir_papel_auth(
    p_id_user UUID,
    p_id_papel UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_id_user_expandido UUID;
    v_papel_nome TEXT;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Sessão autenticada obrigatória.'
        );
    END IF;

    IF p_id_user IS NULL OR p_id_user <> auth.uid() THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'O papel só pode ser atribuído à sessão autenticada.'
        );
    END IF;

    SELECT ue.id
    INTO v_id_user_expandido
    FROM public.user_expandido AS ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;

    IF v_id_user_expandido IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'A sessão ainda não está vinculada a uma pessoa.'
        );
    END IF;

    SELECT up.nome
    INTO v_papel_nome
    FROM public.user_papeis AS up
    WHERE up.id = p_id_papel;

    IF v_papel_nome IS NULL
       OR v_papel_nome NOT IN ('aca_candidato', 'aca_docente', 'aca_estudante') THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Papel não permitido no onboarding.'
        );
    END IF;

    IF v_papel_nome = 'aca_docente'
       AND NOT EXISTS (
           SELECT 1
           FROM public.aca_docente AS ad
           WHERE ad.id_user_expandido = v_id_user_expandido
             AND ad.ativo IS TRUE
       ) THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'A pessoa não possui cadastro docente ativo.'
        );
    END IF;

    IF v_papel_nome = 'aca_estudante'
       AND NOT EXISTS (
           SELECT 1
           FROM public.aca_matricula AS am
           WHERE am.id_usuario = v_id_user_expandido
       ) THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'A pessoa não possui matrícula acadêmica.'
        );
    END IF;

    INSERT INTO public.user_papeis_auth (id_user, id_papel)
    VALUES (auth.uid(), p_id_papel)
    ON CONFLICT DO NOTHING;

    RETURN jsonb_build_object('success', true);
END;
$$;

COMMENT ON FUNCTION public.aca_vincular_auth_user(UUID, UUID) IS
    'Vincula uma pessoa pré-cadastrada somente à sessão authenticated cujo auth.uid() e email correspondem. SECURITY INVOKER com policy RLS restrita ao próprio pré-cadastro; não aceita anon, service_role ou relink de outra pessoa.';

COMMENT ON FUNCTION public.aca_atribuir_papel_auth(UUID, UUID) IS
    'Atribui somente aca_candidato, aca_docente ou aca_estudante à própria sessão authenticated após vínculo user_expandido. SECURITY INVOKER com policy RLS de autoatribuição limitada; nunca permite admin via onboarding.';

REVOKE ALL ON FUNCTION public.aca_vincular_auth_user(UUID, UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_vincular_auth_user(UUID, UUID)
    TO authenticated;

REVOKE ALL ON FUNCTION public.aca_atribuir_papel_auth(UUID, UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_atribuir_papel_auth(UUID, UUID)
    TO authenticated;
