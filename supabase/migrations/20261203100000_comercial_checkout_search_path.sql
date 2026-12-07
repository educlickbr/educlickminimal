-- ============================================================
-- RPCs do checkout comercial — leitura pública e helpers autenticados
-- Data: 2026-12-03
--
-- Escopo: retirar leitura/escrita direta do BFF e preservar os contratos
-- existentes de com_criar_pedido/aca_criar_matricula.
-- Nenhuma função existente muda de assinatura ou é removida.
-- Nenhuma instrução desta migration foi aplicada remotamente.
-- ============================================================

-- ============================================================
-- RPC: com_get_oferta_publica_por_id
-- Exceção pública: o endpoint é pré-login e precisa atravessar RLS de
-- com_produto/aca_programa para retornar apenas o resumo público da oferta.
-- O filtro de entidade, visibilidade e janela fica dentro da função; o retorno
-- não contém dados de comprador, pedido, gateway ou identidade.
-- ============================================================
CREATE OR REPLACE FUNCTION public.com_get_oferta_publica_por_id(
    p_id_oferta uuid,
    p_id_entidade uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT jsonb_build_object(
        'success', true,
        'oferta', jsonb_build_object(
            'id', of.id,
            'id_entidade', of.id_entidade,
            'id_produto', of.id_produto,
            'slug', of.slug,
            'nome_curto', of.nome_curto,
            'valor_centavos', of.valor_centavos,
            'tipo_pagamento', of.tipo_pagamento,
            'parcelamento_maximo', of.parcelamento_maximo,
            'disponivel_a_partir_de', of.disponivel_a_partir_de,
            'disponivel_ate', of.disponivel_ate,
            'visibilidade', of.visibilidade,
            'exige_elegibilidade', of.exige_elegibilidade,
            'is_ativa', of.is_ativa,
            'nome_produto', pr.nome_produto,
            'programa_descricao', pg.descricao,
            'programa_id', pg.id
        )
    )
    INTO v_result
    FROM public.com_oferta AS of
    JOIN public.com_produto AS pr ON pr.id = of.id_produto
    JOIN public.aca_programa AS pg ON pg.id = pr.id_programa
    WHERE of.id = p_id_oferta
      AND of.id_entidade = p_id_entidade
      AND of.is_ativa = true
      AND of.visibilidade = 'publica'
      AND (of.disponivel_a_partir_de IS NULL OR of.disponivel_a_partir_de <= now())
      AND (of.disponivel_ate IS NULL OR of.disponivel_ate >= now());

    RETURN COALESCE(
        v_result,
        jsonb_build_object('success', false, 'message', 'Oferta não encontrada')
    );
END;
$$;

REVOKE ALL ON FUNCTION public.com_get_oferta_publica_por_id(uuid, uuid)
    FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.com_get_oferta_publica_por_id(uuid, uuid)
    TO anon, authenticated;

COMMENT ON FUNCTION public.com_get_oferta_publica_por_id(uuid, uuid) IS
    'Leitura pública mínima pré-login. SECURITY DEFINER é exceção controlada para atravessar RLS do catálogo; filtra entidade, visibilidade e janela e não retorna dados sensíveis.';

-- ============================================================
-- Policy local para o INSERT do checkout autenticado. A policy legada de
-- admin/aca_* permanece intacta; esta apenas abre o menor caminho necessário
-- para o próprio comprador autenticado.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_pedido'
          AND p.polname = 'com_policy_checkout_insert_own_pedido'
    ) THEN
        CREATE POLICY "com_policy_checkout_insert_own_pedido"
        ON public.com_pedido
        FOR INSERT
        TO authenticated
        WITH CHECK (
            id_usuario = (
                SELECT ue.id
                FROM public.user_expandido AS ue
                WHERE ue.id_user = auth.uid()
            )
            AND criado_por = (
                SELECT ue.id
                FROM public.user_expandido AS ue
                WHERE ue.id_user = auth.uid()
            )
            AND modificado_por = (
                SELECT ue.id
                FROM public.user_expandido AS ue
                WHERE ue.id_user = auth.uid()
            )
            AND id_inscricao IS NULL
            AND stripe_checkout_id IS NULL
            AND stripe_payment_intent_id IS NULL
            AND pago_em IS NULL
            AND cancelado_em IS NULL
            AND EXISTS (
                SELECT 1
                FROM public.com_oferta AS oferta
                WHERE oferta.id = com_pedido.id_oferta
                  AND oferta.id_entidade = com_pedido.id_entidade
                  AND oferta.is_ativa = true
                  AND oferta.visibilidade = 'publica'
                  AND (oferta.disponivel_a_partir_de IS NULL
                       OR oferta.disponivel_a_partir_de <= now())
                  AND (oferta.disponivel_ate IS NULL
                       OR oferta.disponivel_ate >= now())
                  AND com_pedido.valor_pago_centavos = oferta.valor_centavos
                  AND com_pedido.status = CASE
                      WHEN oferta.valor_centavos = 0
                      THEN 'concluido'::public.tipo_status_pedido
                      ELSE 'pendente'::public.tipo_status_pedido
                  END
            )
        );
    END IF;
END;
$$;

-- RPC: com_checkout_criar_pedido
-- Helper autenticado INVOKER. Valida auth.uid() -> user_expandido e a oferta
-- pública do tenant; a gravação é delegada à RPC legada com_criar_pedido, de
-- modo que o contrato/caller compartilhado continua preservado e o INSERT é
-- filtrado pela policy acima.
-- ============================================================
CREATE OR REPLACE FUNCTION public.com_checkout_criar_pedido(
    p_id_entidade uuid,
    p_id_oferta uuid,
    p_id_usuario uuid,
    p_id_inscricao uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user_expandido_id uuid;
    v_oferta record;
    v_result jsonb;
BEGIN
    SELECT ue.id
    INTO v_user_expandido_id
    FROM public.user_expandido AS ue
    WHERE ue.id_user = auth.uid();

    IF v_user_expandido_id IS NULL OR p_id_usuario IS DISTINCT FROM v_user_expandido_id THEN
        RAISE EXCEPTION 'Usuário do checkout não corresponde à sessão';
    END IF;

    IF p_id_inscricao IS NOT NULL THEN
        RAISE EXCEPTION 'Checkout comercial não aceita inscrição neste fluxo';
    END IF;

    SELECT of.valor_centavos,
           of.is_ativa,
           of.disponivel_a_partir_de,
           of.disponivel_ate
    INTO v_oferta
    FROM public.com_oferta AS of
    WHERE of.id = p_id_oferta
      AND of.id_entidade = p_id_entidade
      AND of.visibilidade = 'publica';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Oferta não encontrada';
    END IF;
    IF NOT v_oferta.is_ativa THEN
        RAISE EXCEPTION 'Oferta não está ativa';
    END IF;
    IF v_oferta.disponivel_a_partir_de IS NOT NULL
       AND v_oferta.disponivel_a_partir_de > now() THEN
        RAISE EXCEPTION 'Oferta ainda não disponível';
    END IF;
    IF v_oferta.disponivel_ate IS NOT NULL
       AND v_oferta.disponivel_ate < now() THEN
        RAISE EXCEPTION 'Oferta expirada';
    END IF;

    v_result := public.com_criar_pedido(
        p_id_entidade,
        p_id_oferta,
        v_user_expandido_id,
        NULL::uuid,
        v_user_expandido_id
    );

    RETURN v_result;
END;
$$;

REVOKE ALL ON FUNCTION public.com_checkout_criar_pedido(uuid, uuid, uuid, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.com_checkout_criar_pedido(uuid, uuid, uuid, uuid)
    TO authenticated;

COMMENT ON FUNCTION public.com_checkout_criar_pedido(uuid, uuid, uuid, uuid) IS
    'Criação autenticada e INVOKER de pedido público; valida auth.uid()->user_expandido e delega a com_criar_pedido sob a policy de INSERT próprio. Não usa service_role.';

-- ============================================================
-- Policy local para leitura autenticada mínima do gateway. A policy legada
-- administrativa permanece; esta permite apenas entidades que tenham oferta
-- pública, ativa e dentro da janela. O helper abaixo projeta somente
-- stripe_account_id.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_config_gateway'
          AND p.polname = 'com_policy_checkout_select_gateway'
    ) THEN
        CREATE POLICY "com_policy_checkout_select_gateway"
        ON public.com_config_gateway
        FOR SELECT
        TO authenticated
        USING (
            EXISTS (
                SELECT 1
                FROM public.com_oferta AS oferta
                WHERE oferta.id_entidade = com_config_gateway.id_entidade
                  AND oferta.is_ativa = true
                  AND oferta.visibilidade = 'publica'
                  AND (oferta.disponivel_a_partir_de IS NULL
                       OR oferta.disponivel_a_partir_de <= now())
                  AND (oferta.disponivel_ate IS NULL
                       OR oferta.disponivel_ate >= now())
            )
        );
    END IF;
END;
$$;

-- RPC: com_checkout_obter_gateway
-- Helper autenticado INVOKER. A policy acima libera a linha somente para
-- entidades com oferta pública vigente; esta função retorna exclusivamente
-- stripe_account_id e mantém a validação de sessão, entidade e oferta paga.
-- ============================================================
CREATE OR REPLACE FUNCTION public.com_checkout_obter_gateway(
    p_id_entidade uuid,
    p_id_oferta uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user_expandido_id uuid;
    v_stripe_account_id text;
BEGIN
    SELECT ue.id
    INTO v_user_expandido_id
    FROM public.user_expandido AS ue
    WHERE ue.id_user = auth.uid();

    IF v_user_expandido_id IS NULL THEN
        RAISE EXCEPTION 'Identidade user_expandido não encontrada para esta sessão';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.com_oferta AS of
        WHERE of.id = p_id_oferta
          AND of.id_entidade = p_id_entidade
          AND of.is_ativa = true
          AND of.visibilidade = 'publica'
          AND of.valor_centavos > 0
          AND (of.disponivel_a_partir_de IS NULL OR of.disponivel_a_partir_de <= now())
          AND (of.disponivel_ate IS NULL OR of.disponivel_ate >= now())
    ) THEN
        RAISE EXCEPTION 'Oferta não autorizada para este gateway';
    END IF;

    SELECT cg.stripe_account_id
    INTO v_stripe_account_id
    FROM public.com_config_gateway AS cg
    WHERE cg.id_entidade = p_id_entidade;

    RETURN jsonb_build_object(
        'success', true,
        'stripe_account_id', v_stripe_account_id
    );
END;
$$;

REVOKE ALL ON FUNCTION public.com_checkout_obter_gateway(uuid, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.com_checkout_obter_gateway(uuid, uuid)
    TO authenticated;

COMMENT ON FUNCTION public.com_checkout_obter_gateway(uuid, uuid) IS
    'Retorna somente stripe_account_id para checkout autenticado; SECURITY INVOKER com policy de entidade/oferta pública e validação de oferta paga.';

-- ============================================================
-- Policy de UPDATE do registro Stripe. RLS restringe a linha ao pedido
-- próprio, pendente e sem checkout ID; o trigger abaixo impede que o papel
-- authenticated altere qualquer coluna além de stripe_checkout_id e os dois
-- campos de auditoria.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_policy p
        JOIN pg_class c ON c.oid = p.polrelid
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relname = 'com_pedido'
          AND p.polname = 'com_policy_checkout_update_stripe_own'
    ) THEN
        CREATE POLICY "com_policy_checkout_update_stripe_own"
        ON public.com_pedido
        FOR UPDATE
        TO authenticated
        USING (
            id_usuario = (
                SELECT ue.id
                FROM public.user_expandido AS ue
                WHERE ue.id_user = auth.uid()
            )
            AND status = 'pendente'::public.tipo_status_pedido
            AND stripe_checkout_id IS NULL
        )
        WITH CHECK (
            id_usuario = (
                SELECT ue.id
                FROM public.user_expandido AS ue
                WHERE ue.id_user = auth.uid()
            )
            AND status = 'pendente'::public.tipo_status_pedido
            AND stripe_checkout_id IS NOT NULL
        );
    END IF;
END;
$$;

-- O trigger é INVOKER e só atua no caso de checkout do próprio usuário. Ele
-- impede mutações laterais mesmo que o privilégio legado da tabela seja amplo;
-- administradores/serviços que atualizam pedidos de terceiros não passam por
-- esta restrição de ownership.
CREATE OR REPLACE FUNCTION public.com_checkout_restringir_update_stripe()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user_expandido_id uuid;
BEGIN
    SELECT ue.id
    INTO v_user_expandido_id
    FROM public.user_expandido AS ue
    WHERE ue.id_user = auth.uid();

    IF v_user_expandido_id IS NOT NULL
       AND OLD.id_usuario = v_user_expandido_id
       AND OLD.status = 'pendente'::public.tipo_status_pedido
       AND OLD.stripe_checkout_id IS NULL THEN
        IF NEW.id IS DISTINCT FROM OLD.id
           OR NEW.id_entidade IS DISTINCT FROM OLD.id_entidade
           OR NEW.id_oferta IS DISTINCT FROM OLD.id_oferta
           OR NEW.id_usuario IS DISTINCT FROM OLD.id_usuario
           OR NEW.id_inscricao IS DISTINCT FROM OLD.id_inscricao
           OR NEW.status IS DISTINCT FROM OLD.status
           OR NEW.valor_pago_centavos IS DISTINCT FROM OLD.valor_pago_centavos
           OR NEW.stripe_payment_intent_id IS DISTINCT FROM OLD.stripe_payment_intent_id
           OR NEW.pago_em IS DISTINCT FROM OLD.pago_em
           OR NEW.cancelado_em IS DISTINCT FROM OLD.cancelado_em
           OR NEW.criado_por IS DISTINCT FROM OLD.criado_por
           OR NEW.criado_em IS DISTINCT FROM OLD.criado_em THEN
            RAISE EXCEPTION 'Checkout Stripe só pode alterar stripe_checkout_id e auditoria';
        END IF;

        NEW.modificado_por := v_user_expandido_id;
        NEW.modificado_em := now();
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS com_checkout_restringir_update_stripe
    ON public.com_pedido;
CREATE TRIGGER com_checkout_restringir_update_stripe
BEFORE UPDATE ON public.com_pedido
FOR EACH ROW
EXECUTE FUNCTION public.com_checkout_restringir_update_stripe();

REVOKE ALL ON FUNCTION public.com_checkout_restringir_update_stripe()
    FROM PUBLIC, anon, authenticated, service_role;

-- ============================================================
-- RPC: com_checkout_registrar_stripe_checkout
-- Helper autenticado INVOKER. A policy de UPDATE e o trigger acima permitem
-- apenas o próprio pedido pendente, sem checkout ID, e somente a coluna Stripe
-- mais os campos de auditoria. Não abre UPDATE geral ao aluno.
-- ============================================================
CREATE OR REPLACE FUNCTION public.com_checkout_registrar_stripe_checkout(
    p_id_pedido uuid,
    p_stripe_checkout_id text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user_expandido_id uuid;
    v_id uuid;
BEGIN
    SELECT ue.id
    INTO v_user_expandido_id
    FROM public.user_expandido AS ue
    WHERE ue.id_user = auth.uid();

    IF v_user_expandido_id IS NULL THEN
        RAISE EXCEPTION 'Identidade user_expandido não encontrada para esta sessão';
    END IF;
    IF p_stripe_checkout_id IS NULL OR btrim(p_stripe_checkout_id) = '' THEN
        RAISE EXCEPTION 'stripe_checkout_id é obrigatório';
    END IF;

    UPDATE public.com_pedido AS pedido
    SET stripe_checkout_id = p_stripe_checkout_id,
        modificado_por = v_user_expandido_id,
        modificado_em = now()
    WHERE pedido.id = p_id_pedido
      AND pedido.id_usuario = v_user_expandido_id
      AND pedido.status = 'pendente'
      AND pedido.stripe_checkout_id IS NULL
    RETURNING pedido.id INTO v_id;

    IF v_id IS NULL THEN
        RAISE EXCEPTION 'Pedido pendente não encontrado para esta sessão';
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'id', v_id,
        'stripe_checkout_id', p_stripe_checkout_id
    );
END;
$$;

REVOKE ALL ON FUNCTION public.com_checkout_registrar_stripe_checkout(uuid, text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.com_checkout_registrar_stripe_checkout(uuid, text)
    TO authenticated;

COMMENT ON FUNCTION public.com_checkout_registrar_stripe_checkout(uuid, text) IS
    'Registra somente o Stripe Checkout ID do pedido pendente próprio; SECURITY INVOKER com policy de linha e trigger que bloqueia alterações laterais, sem UPDATE geral e sem service_role.';

-- As RPCs legadas mantêm assinaturas, ACLs e callers. Apenas o caminho de
-- checkout autenticado ganha search_path fixo; o caller machine-to-machine
-- do webhook de matrícula não é revogado neste lote.
ALTER FUNCTION public.com_criar_pedido(uuid, uuid, uuid, uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_criar_matricula(uuid, uuid, uuid, uuid, uuid)
    SET search_path = public, pg_temp;

COMMENT ON FUNCTION public.com_criar_pedido(uuid, uuid, uuid, uuid, uuid) IS
    'RPC legada de criação de pedido; SECURITY INVOKER, callers preservados e search_path fixo.';
COMMENT ON FUNCTION public.aca_criar_matricula(uuid, uuid, uuid, uuid, uuid) IS
    'RPC legada de matrícula; SECURITY INVOKER, caller autenticado e webhook preservados, search_path fixo.';
