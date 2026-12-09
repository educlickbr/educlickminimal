-- ============================================================
-- CRM: RPCs administrativas para Lista/Kanban
-- Data: 2026-12-08
-- Descrição: Expõe o CRM por contratos estáveis, com isolamento por
--            entidade e autorização administrativa no banco.
--
-- As RPCs são SECURITY INVOKER: a sessão autenticada e o RLS continuam
-- sendo aplicados pelo Postgres. A função auxiliar apenas centraliza a
-- validação do papel admin para a entidade ativa.
-- ============================================================

CREATE OR REPLACE FUNCTION public.crm_assert_admin_entidade(
    p_id_entidade uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_session jsonb;
BEGIN
    IF auth.uid() IS NULL OR p_id_entidade IS NULL THEN
        RETURN false;
    END IF;

    v_session := public.app_get_minha_sessao(p_id_entidade);

    RETURN COALESCE((v_session ->> 'success')::boolean, false)
       AND COALESCE((v_session ->> 'is_admin')::boolean, false);
END;
$$;

COMMENT ON FUNCTION public.crm_assert_admin_entidade(uuid) IS
    'Valida no banco que a sessão autenticada é admin da entidade informada; não escolhe a entidade pelo cliente.';

CREATE OR REPLACE FUNCTION public.crm_listar_leads(
    p_id_entidade uuid,
    p_status text DEFAULT NULL,
    p_origem_tipo text DEFAULT NULL,
    p_busca text DEFAULT NULL,
    p_pagina integer DEFAULT 1,
    p_limite integer DEFAULT 50
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_pagina integer := GREATEST(COALESCE(p_pagina, 1), 1);
    v_limite integer := LEAST(GREATEST(COALESCE(p_limite, 50), 1), 100);
    v_busca text := NULLIF(BTRIM(p_busca), '');
    v_total bigint;
    v_itens jsonb;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Usuário não autenticado' USING ERRCODE = '42501';
    END IF;

    IF p_id_entidade IS NULL THEN
        RAISE EXCEPTION 'Entidade ativa é obrigatória' USING ERRCODE = '22023';
    END IF;

    IF NOT public.crm_assert_admin_entidade(p_id_entidade) THEN
        RAISE EXCEPTION 'Acesso administrativo necessário para o CRM' USING ERRCODE = '42501';
    END IF;

    IF p_status IS NOT NULL AND p_status NOT IN (
        'novo', 'primeiro_contato', 'qualificado', 'demonstracao',
        'proposta', 'ganho', 'perdido'
    ) THEN
        RAISE EXCEPTION 'Status de lead inválido' USING ERRCODE = '22023';
    END IF;

    IF p_origem_tipo IS NOT NULL AND p_origem_tipo NOT IN (
        'landing', 'formulario', 'manual', 'importacao', 'integracao'
    ) THEN
        RAISE EXCEPTION 'Origem de lead inválida' USING ERRCODE = '22023';
    END IF;

    SELECT COUNT(*)
    INTO v_total
    FROM public.leads l
    WHERE l.id_entidade = p_id_entidade
      AND (p_status IS NULL OR l.status = p_status)
      AND (p_origem_tipo IS NULL OR l.origem_tipo = p_origem_tipo)
      AND (
          v_busca IS NULL
          OR CONCAT_WS(' ', l.nome, l.email, l.empresa) ILIKE '%' || v_busca || '%'
      );

    SELECT COALESCE(
        jsonb_agg(TO_JSONB(item) ORDER BY item.created_at DESC, item.id DESC),
        '[]'::jsonb
    )
    INTO v_itens
    FROM (
        SELECT
            l.id,
            l.created_at,
            l.updated_at,
            l.email,
            l.nome,
            l.empresa,
            l.id_entidade,
            l.status,
            l.origem_tipo,
            l.origem_formulario,
            l.origem_url,
            l.criado_por_tipo,
            l.criado_por,
            l.responsavel_id,
            responsavel.nome_completo AS responsavel_nome,
            l.proximo_contato_em,
            COALESCE(l.tags, ARRAY[]::text[]) AS tags,
            ultima.mensagem AS ultima_mensagem,
            ultima.created_at AS ultima_mensagem_em,
            (
                SELECT COUNT(*)::integer
                FROM public.mensagens m_total
                WHERE m_total.id_lead = l.id
            ) AS mensagens_total
        FROM public.leads l
        LEFT JOIN public.user_expandido responsavel
            ON responsavel.id = l.responsavel_id
        LEFT JOIN LATERAL (
            SELECT m.mensagem, m.created_at
            FROM public.mensagens m
            WHERE m.id_lead = l.id
            ORDER BY m.created_at DESC, m.id DESC
            LIMIT 1
        ) ultima ON true
        WHERE l.id_entidade = p_id_entidade
          AND (p_status IS NULL OR l.status = p_status)
          AND (p_origem_tipo IS NULL OR l.origem_tipo = p_origem_tipo)
          AND (
              v_busca IS NULL
              OR CONCAT_WS(' ', l.nome, l.email, l.empresa) ILIKE '%' || v_busca || '%'
          )
        ORDER BY l.created_at DESC, l.id DESC
        LIMIT v_limite
        OFFSET (v_pagina - 1) * v_limite
    ) item;

    RETURN jsonb_build_object(
        'success', true,
        'items', v_itens,
        'total', v_total,
        'pagina', v_pagina,
        'limite', v_limite,
        'total_paginas', CEIL(v_total::numeric / v_limite)::integer
    );
END;
$$;

CREATE OR REPLACE FUNCTION public.crm_obter_lead(
    p_id_lead uuid,
    p_id_entidade uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_lead jsonb;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Usuário não autenticado' USING ERRCODE = '42501';
    END IF;

    IF NOT public.crm_assert_admin_entidade(p_id_entidade) THEN
        RAISE EXCEPTION 'Acesso administrativo necessário para o CRM' USING ERRCODE = '42501';
    END IF;

    SELECT jsonb_build_object(
        'id', l.id,
        'created_at', l.created_at,
        'updated_at', l.updated_at,
        'email', l.email,
        'nome', l.nome,
        'empresa', l.empresa,
        'id_entidade', l.id_entidade,
        'status', l.status,
        'origem_tipo', l.origem_tipo,
        'origem_formulario', l.origem_formulario,
        'origem_url', l.origem_url,
        'criado_por_tipo', l.criado_por_tipo,
        'criado_por', l.criado_por,
        'responsavel_id', l.responsavel_id,
        'responsavel_nome', responsavel.nome_completo,
        'proximo_contato_em', l.proximo_contato_em,
        'tags', COALESCE(l.tags, ARRAY[]::text[]),
        'mensagens', COALESCE((
            SELECT jsonb_agg(
                jsonb_build_object(
                    'id', m.id,
                    'created_at', m.created_at,
                    'mensagem', m.mensagem,
                    'tipo', m.tipo,
                    'canal', m.canal,
                    'criado_por_tipo', m.criado_por_tipo,
                    'criado_por', m.criado_por,
                    'criado_por_nome', autor.nome_completo
                )
                ORDER BY m.created_at DESC, m.id DESC
            )
            FROM public.mensagens m
            LEFT JOIN public.user_expandido autor ON autor.id = m.criado_por
            WHERE m.id_lead = l.id
        ), '[]'::jsonb)
    )
    INTO v_lead
    FROM public.leads l
    LEFT JOIN public.user_expandido responsavel
        ON responsavel.id = l.responsavel_id
    WHERE l.id = p_id_lead
      AND l.id_entidade = p_id_entidade;

    IF v_lead IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'lead', NULL,
            'message', 'Lead não encontrado'
        );
    END IF;

    RETURN jsonb_build_object('success', true, 'lead', v_lead);
END;
$$;

CREATE OR REPLACE FUNCTION public.crm_atualizar_lead(
    p_id_lead uuid,
    p_id_entidade uuid,
    p_alteracoes jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_patch jsonb := COALESCE(p_alteracoes, '{}'::jsonb);
    v_status text;
    v_responsavel_id uuid;
    v_proximo_contato_em timestamptz;
    v_tags text[];
    v_tem_status boolean := v_patch ? 'status';
    v_tem_responsavel boolean := v_patch ? 'responsavel_id';
    v_tem_proximo_contato boolean := v_patch ? 'proximo_contato_em';
    v_tem_tags boolean := v_patch ? 'tags';
    v_updated_at timestamptz;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Usuário não autenticado' USING ERRCODE = '42501';
    END IF;

    IF NOT public.crm_assert_admin_entidade(p_id_entidade) THEN
        RAISE EXCEPTION 'Acesso administrativo necessário para o CRM' USING ERRCODE = '42501';
    END IF;

    IF jsonb_typeof(v_patch) <> 'object'
       OR NOT EXISTS (
           SELECT 1 FROM jsonb_object_keys(v_patch)
       )
       OR EXISTS (
           SELECT 1
           FROM jsonb_object_keys(v_patch) AS keys(nome)
           WHERE keys.nome NOT IN (
               'status', 'responsavel_id', 'proximo_contato_em', 'tags'
           )
       ) THEN
        RAISE EXCEPTION 'Nenhuma alteração válida foi informada' USING ERRCODE = '22023';
    END IF;

    IF v_tem_status THEN
        v_status := NULLIF(BTRIM(v_patch ->> 'status'), '');
        IF v_status IS NULL OR v_status NOT IN (
            'novo', 'primeiro_contato', 'qualificado', 'demonstracao',
            'proposta', 'ganho', 'perdido'
        ) THEN
            RAISE EXCEPTION 'Status de lead inválido' USING ERRCODE = '22023';
        END IF;
    END IF;

    IF v_tem_responsavel AND NULLIF(BTRIM(v_patch ->> 'responsavel_id'), '') IS NOT NULL THEN
        v_responsavel_id := (v_patch ->> 'responsavel_id')::uuid;
        IF NOT EXISTS (
            SELECT 1
            FROM public.user_entidade_user ueu
            WHERE ueu.id_entidade = p_id_entidade
              AND ueu.id_user = v_responsavel_id
        ) THEN
            RAISE EXCEPTION 'Responsável não pertence à entidade ativa' USING ERRCODE = '22023';
        END IF;
    END IF;

    IF v_tem_proximo_contato
       AND NULLIF(BTRIM(v_patch ->> 'proximo_contato_em'), '') IS NOT NULL THEN
        v_proximo_contato_em := (v_patch ->> 'proximo_contato_em')::timestamptz;
    END IF;

    IF v_tem_tags THEN
        IF jsonb_typeof(v_patch -> 'tags') <> 'array' THEN
            RAISE EXCEPTION 'Tags devem ser uma lista' USING ERRCODE = '22023';
        END IF;

        SELECT COALESCE(
            ARRAY_AGG(NULLIF(BTRIM(value), '') ORDER BY ordinality)
                FILTER (WHERE NULLIF(BTRIM(value), '') IS NOT NULL),
            ARRAY[]::text[]
        )
        INTO v_tags
        FROM jsonb_array_elements_text(v_patch -> 'tags') WITH ORDINALITY AS values(value, ordinality);
    END IF;

    UPDATE public.leads l
    SET
        status = CASE WHEN v_tem_status THEN v_status ELSE l.status END,
        responsavel_id = CASE WHEN v_tem_responsavel THEN v_responsavel_id ELSE l.responsavel_id END,
        proximo_contato_em = CASE
            WHEN v_tem_proximo_contato THEN v_proximo_contato_em
            ELSE l.proximo_contato_em
        END,
        tags = CASE WHEN v_tem_tags THEN v_tags ELSE l.tags END,
        updated_at = now()
    WHERE l.id = p_id_lead
      AND l.id_entidade = p_id_entidade
    RETURNING l.updated_at INTO v_updated_at;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Lead não encontrado'
        );
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'id', p_id_lead,
        'updated_at', v_updated_at
    );
END;
$$;

CREATE OR REPLACE FUNCTION public.crm_registrar_lead_mensagem(
    p_id_lead uuid,
    p_id_entidade uuid,
    p_mensagem text,
    p_tipo text DEFAULT 'nota',
    p_canal text DEFAULT 'manual'
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user_expandido_id uuid;
    v_mensagem_id uuid;
    v_created_at timestamptz;
    v_mensagem text := NULLIF(BTRIM(p_mensagem), '');
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Usuário não autenticado' USING ERRCODE = '42501';
    END IF;

    IF NOT public.crm_assert_admin_entidade(p_id_entidade) THEN
        RAISE EXCEPTION 'Acesso administrativo necessário para o CRM' USING ERRCODE = '42501';
    END IF;

    IF v_mensagem IS NULL THEN
        RAISE EXCEPTION 'A mensagem é obrigatória' USING ERRCODE = '22023';
    END IF;

    IF p_tipo NOT IN ('mensagem', 'nota', 'interacao') THEN
        RAISE EXCEPTION 'Tipo de mensagem inválido' USING ERRCODE = '22023';
    END IF;

    IF p_canal NOT IN ('formulario', 'email', 'whatsapp', 'telefone', 'manual', 'outro') THEN
        RAISE EXCEPTION 'Canal de mensagem inválido' USING ERRCODE = '22023';
    END IF;

    SELECT ue.id
    INTO v_user_expandido_id
    FROM public.user_expandido ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;

    IF v_user_expandido_id IS NULL THEN
        RAISE EXCEPTION 'Identidade user_expandido não encontrada para esta sessão'
            USING ERRCODE = '42501';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.leads l
        WHERE l.id = p_id_lead
          AND l.id_entidade = p_id_entidade
    ) THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Lead não encontrado'
        );
    END IF;

    INSERT INTO public.mensagens (
        id_lead,
        mensagem,
        tipo,
        canal,
        criado_por_tipo,
        criado_por
    )
    VALUES (
        p_id_lead,
        v_mensagem,
        p_tipo,
        p_canal,
        'usuario',
        v_user_expandido_id
    )
    RETURNING id, created_at INTO v_mensagem_id, v_created_at;

    UPDATE public.leads
    SET updated_at = now()
    WHERE id = p_id_lead
      AND id_entidade = p_id_entidade;

    RETURN jsonb_build_object(
        'success', true,
        'id', v_mensagem_id,
        'created_at', v_created_at
    );
END;
$$;

REVOKE ALL ON FUNCTION public.crm_assert_admin_entidade(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.crm_listar_leads(uuid, text, text, text, integer, integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.crm_obter_lead(uuid, uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.crm_atualizar_lead(uuid, uuid, jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.crm_registrar_lead_mensagem(uuid, uuid, text, text, text) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.crm_assert_admin_entidade(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.crm_listar_leads(uuid, text, text, text, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.crm_obter_lead(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.crm_atualizar_lead(uuid, uuid, jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.crm_registrar_lead_mensagem(uuid, uuid, text, text, text) TO authenticated;

COMMENT ON FUNCTION public.crm_listar_leads(uuid, text, text, text, integer, integer) IS
    'Lista leads administrativos da entidade ativa com filtros e paginação normalizada para o BFF.';

COMMENT ON FUNCTION public.crm_obter_lead(uuid, uuid) IS
    'Obtém um lead administrativo e seu histórico de mensagens dentro da entidade ativa.';

COMMENT ON FUNCTION public.crm_atualizar_lead(uuid, uuid, jsonb) IS
    'Atualiza somente os campos permitidos do pipeline de um lead administrativo.';

COMMENT ON FUNCTION public.crm_registrar_lead_mensagem(uuid, uuid, text, text, text) IS
    'Registra nota ou interação administrativa, derivando o criador da sessão autenticada.';
