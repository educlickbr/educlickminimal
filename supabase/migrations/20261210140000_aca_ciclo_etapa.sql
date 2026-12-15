-- Etapas são janelas opcionais do ciclo, distintas dos períodos de aula.
CREATE TABLE public.aca_ciclo_etapa (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_entidade uuid NOT NULL REFERENCES public.user_entidades(id),
    id_ciclo uuid NOT NULL REFERENCES public.aca_ciclo(id),
    nome text NOT NULL CHECK (length(btrim(nome)) > 0),
    descricao text,
    data_inicio date NOT NULL,
    data_fim date NOT NULL,
    ordem integer NOT NULL DEFAULT 0 CHECK (ordem >= 0),
    ativo boolean NOT NULL DEFAULT true,
    criado_por uuid NOT NULL REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    modificado_por uuid REFERENCES public.user_expandido(id),
    modificado_em timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT aca_ciclo_etapa_datas_check CHECK (data_inicio <= data_fim)
);

CREATE INDEX aca_ciclo_etapa_ciclo_idx ON public.aca_ciclo_etapa (id_entidade, id_ciclo, ordem, data_inicio);
ALTER TABLE public.aca_ciclo_etapa ENABLE ROW LEVEL SECURITY;
GRANT SELECT ON public.aca_ciclo_etapa TO authenticated;
GRANT INSERT (id_entidade, id_ciclo, nome, descricao, data_inicio, data_fim, ordem, ativo, criado_por, modificado_por) ON public.aca_ciclo_etapa TO authenticated;
GRANT UPDATE (nome, descricao, data_inicio, data_fim, ordem, ativo, modificado_por, modificado_em) ON public.aca_ciclo_etapa TO authenticated;
REVOKE ALL ON public.aca_ciclo_etapa FROM anon, PUBLIC;

CREATE POLICY aca_ciclo_etapa_manager_select ON public.aca_ciclo_etapa FOR SELECT TO authenticated
USING (public.app_current_user_can_manage_entity(id_entidade));
CREATE POLICY aca_ciclo_etapa_manager_insert ON public.aca_ciclo_etapa FOR INSERT TO authenticated
WITH CHECK (public.app_current_user_can_manage_entity(id_entidade) AND criado_por = public.app_current_user_expandido_id()
    AND EXISTS (SELECT 1 FROM public.aca_ciclo c WHERE c.id = aca_ciclo_etapa.id_ciclo AND c.id_entidade = aca_ciclo_etapa.id_entidade));
CREATE POLICY aca_ciclo_etapa_manager_update ON public.aca_ciclo_etapa FOR UPDATE TO authenticated
USING (public.app_current_user_can_manage_entity(id_entidade))
WITH CHECK (public.app_current_user_can_manage_entity(id_entidade) AND modificado_por = public.app_current_user_expandido_id()
    AND EXISTS (SELECT 1 FROM public.aca_ciclo c WHERE c.id = aca_ciclo_etapa.id_ciclo AND c.id_entidade = aca_ciclo_etapa.id_entidade));

CREATE OR REPLACE FUNCTION public.aca_listar_ciclo_etapas(p_id_entidade uuid, p_id_ciclo uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path = public, pg_temp AS $$
BEGIN
    IF NOT public.app_current_user_can_manage_entity(p_id_entidade) OR NOT EXISTS (
        SELECT 1 FROM public.aca_ciclo WHERE id = p_id_ciclo AND id_entidade = p_id_entidade
    ) THEN RAISE EXCEPTION 'Ciclo não encontrado ou acesso negado'; END IF;
    RETURN COALESCE((SELECT jsonb_agg(to_jsonb(e) ORDER BY e.ordem, e.data_inicio, e.id)
        FROM public.aca_ciclo_etapa e WHERE e.id_entidade = p_id_entidade AND e.id_ciclo = p_id_ciclo), '[]'::jsonb);
END; $$;

CREATE OR REPLACE FUNCTION public.aca_salvar_ciclo_etapa(
    p_id_entidade uuid, p_id_ciclo uuid, p_nome text, p_data_inicio date, p_data_fim date,
    p_id uuid DEFAULT NULL, p_descricao text DEFAULT NULL, p_ordem integer DEFAULT 0, p_ativo boolean DEFAULT true
) RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path = public, pg_temp AS $$
DECLARE v_id uuid; v_ator uuid := public.app_current_user_expandido_id();
BEGIN
    IF v_ator IS NULL OR NOT public.app_current_user_can_manage_entity(p_id_entidade) OR NOT EXISTS (
        SELECT 1 FROM public.aca_ciclo WHERE id = p_id_ciclo AND id_entidade = p_id_entidade
    ) THEN RAISE EXCEPTION 'Ciclo não encontrado ou acesso negado'; END IF;
    IF p_nome IS NULL OR btrim(p_nome) = '' OR p_data_inicio IS NULL OR p_data_fim IS NULL
        OR p_data_inicio > p_data_fim OR p_ordem IS NULL OR p_ordem < 0 OR p_ativo IS NULL THEN
        RAISE EXCEPTION 'Dados da etapa inválidos';
    END IF;
    IF p_id IS NULL THEN
        INSERT INTO public.aca_ciclo_etapa (id_entidade, id_ciclo, nome, descricao, data_inicio, data_fim, ordem, ativo, criado_por, modificado_por)
        VALUES (p_id_entidade, p_id_ciclo, btrim(p_nome), p_descricao, p_data_inicio, p_data_fim, p_ordem, p_ativo, v_ator, v_ator)
        RETURNING id INTO v_id;
    ELSE
        UPDATE public.aca_ciclo_etapa SET nome = btrim(p_nome), descricao = p_descricao,
            data_inicio = p_data_inicio, data_fim = p_data_fim, ordem = p_ordem, ativo = p_ativo,
            modificado_por = v_ator, modificado_em = now()
        WHERE id = p_id AND id_ciclo = p_id_ciclo AND id_entidade = p_id_entidade RETURNING id INTO v_id;
        IF v_id IS NULL THEN RAISE EXCEPTION 'Etapa não encontrada ou acesso negado'; END IF;
    END IF;
    RETURN jsonb_build_object('success', true, 'id', v_id);
END; $$;

REVOKE ALL ON FUNCTION public.aca_listar_ciclo_etapas(uuid, uuid) FROM PUBLIC, anon, service_role;
REVOKE ALL ON FUNCTION public.aca_salvar_ciclo_etapa(uuid, uuid, text, date, date, uuid, text, integer, boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_listar_ciclo_etapas(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.aca_salvar_ciclo_etapa(uuid, uuid, text, date, date, uuid, text, integer, boolean) TO authenticated;
