-- ============================================================
-- Calendário acadêmico — RPCs de mutação autenticada
-- Data: 2026-12-02
--
-- Encapsula os CRUDs da página sem aceitar identidade de auditoria do cliente.
-- criado_por/modificado_por são resolvidos a partir de auth.uid() ->
-- user_expandido.id dentro da função SECURITY INVOKER.
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_upsert_feriado_calendario(
    p_id_entidade uuid,
    p_data date,
    p_nome text,
    p_recorrente_anual boolean DEFAULT false,
    p_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_user_expandido_id uuid;
    v_item public.aca_feriado%ROWTYPE;
BEGIN
    SELECT ue.id
    INTO v_user_expandido_id
    FROM public.user_expandido ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;

    IF v_user_expandido_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Identidade user_expandido não encontrada.');
    END IF;

    IF p_id IS NULL THEN
        INSERT INTO public.aca_feriado (
            id_entidade, data, nome, recorrente_anual, is_global,
            criado_por, modificado_por, modificado_em
        ) VALUES (
            p_id_entidade, p_data, p_nome, COALESCE(p_recorrente_anual, false), false,
            v_user_expandido_id, v_user_expandido_id, now()
        )
        RETURNING * INTO v_item;
    ELSE
        UPDATE public.aca_feriado
        SET data = p_data,
            nome = p_nome,
            recorrente_anual = COALESCE(p_recorrente_anual, false),
            is_global = false,
            modificado_por = v_user_expandido_id,
            modificado_em = now()
        WHERE id = p_id
          AND id_entidade = p_id_entidade
        RETURNING * INTO v_item;

        IF NOT FOUND THEN
            RETURN jsonb_build_object('success', false, 'message', 'Feriado não encontrado para a entidade.');
        END IF;
    END IF;

    RETURN jsonb_build_object('success', true, 'item', to_jsonb(v_item));
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.aca_delete_feriado_calendario(
    p_id_entidade uuid,
    p_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_deleted uuid;
BEGIN
    DELETE FROM public.aca_feriado
    WHERE id = p_id
      AND id_entidade = p_id_entidade
    RETURNING id INTO v_deleted;

    IF v_deleted IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Feriado não encontrado para a entidade.');
    END IF;

    RETURN jsonb_build_object('success', true, 'message', 'Feriado excluído com sucesso');
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.aca_upsert_evento_calendario(
    p_id_entidade uuid,
    p_data_inicio date,
    p_data_fim date,
    p_nome_evento text,
    p_descricao text DEFAULT NULL,
    p_sobrescrever_calendario boolean DEFAULT false,
    p_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_user_expandido_id uuid;
    v_item public.aca_evento%ROWTYPE;
BEGIN
    SELECT ue.id
    INTO v_user_expandido_id
    FROM public.user_expandido ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;

    IF v_user_expandido_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Identidade user_expandido não encontrada.');
    END IF;

    IF p_id IS NULL THEN
        INSERT INTO public.aca_evento (
            id_entidade, data_inicio, data_fim, nome_evento, descricao,
            sobrescrever_calendario, criado_por, modificado_por, modificado_em
        ) VALUES (
            p_id_entidade, p_data_inicio, p_data_fim, p_nome_evento, p_descricao,
            COALESCE(p_sobrescrever_calendario, false),
            v_user_expandido_id, v_user_expandido_id, now()
        )
        RETURNING * INTO v_item;
    ELSE
        UPDATE public.aca_evento
        SET data_inicio = p_data_inicio,
            data_fim = p_data_fim,
            nome_evento = p_nome_evento,
            descricao = p_descricao,
            sobrescrever_calendario = COALESCE(p_sobrescrever_calendario, false),
            modificado_por = v_user_expandido_id,
            modificado_em = now()
        WHERE id = p_id
          AND id_entidade = p_id_entidade
        RETURNING * INTO v_item;

        IF NOT FOUND THEN
            RETURN jsonb_build_object('success', false, 'message', 'Evento não encontrado para a entidade.');
        END IF;
    END IF;

    RETURN jsonb_build_object('success', true, 'item', to_jsonb(v_item));
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.aca_delete_evento_calendario(
    p_id_entidade uuid,
    p_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_deleted uuid;
BEGIN
    DELETE FROM public.aca_evento
    WHERE id = p_id
      AND id_entidade = p_id_entidade
    RETURNING id INTO v_deleted;

    IF v_deleted IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Evento não encontrado para a entidade.');
    END IF;

    RETURN jsonb_build_object('success', true);
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

REVOKE ALL ON FUNCTION public.aca_upsert_feriado_calendario(uuid, date, text, boolean, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_feriado_calendario(uuid, date, text, boolean, uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.aca_delete_feriado_calendario(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_delete_feriado_calendario(uuid, uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.aca_upsert_evento_calendario(uuid, date, date, text, text, boolean, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_evento_calendario(uuid, date, date, text, text, boolean, uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.aca_delete_evento_calendario(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_delete_evento_calendario(uuid, uuid) TO authenticated;
