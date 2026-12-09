-- ============================================================================
-- Diário de Classe — fotos dos alunos da pauta
--
-- Mantém a leitura da pauta separada da assinatura dos arquivos. A RPC apenas
-- devolve o id do arquivo global; o BFF assina cada arquivo pela rota R2.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.aca_get_diario_fotos(
    p_id_entidade uuid,
    p_id_ciclo uuid,
    p_data_aula date
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_actor_id uuid;
    v_papel text := COALESCE(auth.jwt() ->> 'papel', '');
    v_has_entity boolean;
    v_id_pergunta_foto uuid;
    v_itens jsonb;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Usuário não autenticado.');
    END IF;

    IF p_id_entidade IS NULL OR p_id_ciclo IS NULL OR p_data_aula IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Entidade, ciclo e data da aula são obrigatórios.'
        );
    END IF;

    IF v_papel NOT IN ('admin', 'aca_admin_plataforma', 'aca_coordenador', 'aca_docente') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Sem permissão para consultar fotos da pauta.');
    END IF;

    SELECT EXISTS (
        SELECT 1
        FROM public.user_entidade_user ueu
        JOIN public.user_expandido ue ON ue.id = ueu.id_user
        WHERE ue.id_user = auth.uid()
          AND ueu.id_entidade = p_id_entidade
    )
    INTO v_has_entity;

    IF v_papel <> 'admin' AND NOT v_has_entity THEN
        RETURN jsonb_build_object('success', false, 'message', 'Usuário não pertence à entidade informada.');
    END IF;

    SELECT ue.id
    INTO v_actor_id
    FROM public.user_expandido ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;

    IF v_actor_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Identidade user_expandido não encontrada.');
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.aca_ciclo c
        WHERE c.id = p_id_ciclo
          AND c.id_entidade = p_id_entidade
    ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Ciclo não encontrado para a entidade.');
    END IF;

    IF v_papel = 'aca_docente'
       AND NOT EXISTS (
           SELECT 1
           FROM public.aca_docente d
           JOIN public.aca_docente_modulo_componente_ciclo a
             ON a.id_docente = d.id
           WHERE d.id_entidade = p_id_entidade
             AND d.id_user_expandido = v_actor_id
             AND d.ativo IS TRUE
             AND a.id_ciclo = p_id_ciclo
       ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Docente não atribuído a este ciclo.');
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.aca_calendario c
        WHERE c.id_entidade = p_id_entidade
          AND c.id_ciclo = p_id_ciclo
          AND (c.dt_hora_ini AT TIME ZONE 'UTC')::date = p_data_aula
          AND COALESCE(c.status, 'agendada') <> 'cancelada'
    ) THEN
        RETURN jsonb_build_object('success', true, 'itens', '[]'::jsonb);
    END IF;

    SELECT q.id
    INTO v_id_pergunta_foto
    FROM public.cmct_pergunta_form q
    WHERE q.nome_interno = 'sua_foto'
      AND q.global IS TRUE
    LIMIT 1;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_matricula', m.id,
                'id_foto', resposta.id_arquivo
            )
            ORDER BY m.id
        ),
        '[]'::jsonb
    )
    INTO v_itens
    FROM public.aca_matricula m
    JOIN public.aca_ciclo_programa cp
      ON cp.id_ciclo = p_id_ciclo
     AND cp.id_programa = m.id_programa
     AND cp.id_entidade = p_id_entidade
    LEFT JOIN public.aca_resposta_form resposta
      ON resposta.id_user_expandido = m.id_usuario
     AND resposta.id_pergunta = v_id_pergunta_foto
     AND resposta.id_entidade = p_id_entidade
    WHERE m.id_entidade = p_id_entidade;

    RETURN jsonb_build_object('success', true, 'itens', v_itens);
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

REVOKE ALL ON FUNCTION public.aca_get_diario_fotos(uuid, uuid, date)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_diario_fotos(uuid, uuid, date)
    TO authenticated;

COMMENT ON FUNCTION public.aca_get_diario_fotos(uuid, uuid, date)
    IS 'Lista os ids de arquivos de foto dos alunos da pauta, respeitando o escopo do ciclo e da entidade.';

NOTIFY pgrst, 'reload schema';
