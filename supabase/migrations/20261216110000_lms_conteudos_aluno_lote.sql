-- Reúne os escopos solicitados em uma consulta, mantendo SECURITY INVOKER e
-- as policies das tabelas. A lógica e os campos seguem a definição remota de
-- lms_get_conteudos_do_aluno consultada em 16/12/2026; a RPC antiga permanece.
CREATE OR REPLACE FUNCTION public.lms_get_conteudos_do_aluno_lote(
    p_id_programa uuid, p_id_entidade uuid, p_id_matricula uuid, p_escopos jsonb
) RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_resultado jsonb;
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM public.aca_matricula
        WHERE id = p_id_matricula AND id_programa = p_id_programa
          AND id_entidade = p_id_entidade AND id_usuario = public.lms_user_expandido_id()
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    END IF;
    IF jsonb_typeof(p_escopos) IS DISTINCT FROM 'array' THEN
        RETURN jsonb_build_object('success', false, 'code', 'ESCOPOS_INVALIDOS', 'message', 'Escopos inválidos');
    END IF;
    IF jsonb_array_length(p_escopos) > 200 THEN
        RETURN jsonb_build_object('success', false, 'code', 'ESCOPOS_INVALIDOS', 'message', 'Escopos inválidos');
    END IF;
    IF EXISTS (
        SELECT 1 FROM jsonb_array_elements(p_escopos) e
        WHERE jsonb_typeof(e) IS DISTINCT FROM 'object'
          OR e->>'tipo' NOT IN ('programa','area','componente','modulo','ciclo','calendario')
          OR e->>'tipo' IS NULL OR e->>'id' IS NULL OR e->>'chave' IS NULL
    ) OR (SELECT count(*) <> count(DISTINCT e->>'chave') FROM jsonb_array_elements(p_escopos) e) THEN
        RETURN jsonb_build_object('success', false, 'code', 'ESCOPOS_INVALIDOS', 'message', 'Escopos inválidos');
    END IF;

    WITH escopos AS MATERIALIZED (
        SELECT e->>'chave' AS chave, e->>'tipo' AS tipo, (e->>'id')::uuid AS id
        FROM jsonb_array_elements(p_escopos) e
    ), operacionais AS MATERIALIZED (
        SELECT e.chave, op.*
        FROM escopos e
        JOIN public.lms_conteudo_operacional op ON op.id_entidade = p_id_entidade
          AND (op.id_programa = p_id_programa
            OR (op.id_programa IS NULL
              AND EXISTS (SELECT 1 FROM public.lms_conteudo item WHERE item.id = op.id_conteudo AND item.tipo = 'avaliacao')
              AND (op.id_ciclo IN (SELECT cp.id_ciclo FROM public.aca_ciclo_programa cp WHERE cp.id_programa = p_id_programa)
                OR op.id_calendario IN (SELECT cal.id FROM public.aca_calendario cal JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = cal.id_ciclo WHERE cp.id_programa = p_id_programa))))
          AND ((e.tipo = 'programa' AND op.id_area IS NULL AND op.id_componente IS NULL AND op.id_modulo IS NULL AND op.id_ciclo IS NULL AND op.id_calendario IS NULL)
            OR (e.tipo = 'area' AND op.id_area = e.id)
            OR (e.tipo = 'componente' AND op.id_componente = e.id)
            OR (e.tipo = 'modulo' AND op.id_modulo = e.id)
            OR (e.tipo = 'ciclo' AND op.id_ciclo = e.id)
            OR (e.tipo = 'calendario' AND op.id_calendario = e.id))
    ), fonte AS (
        SELECT op.chave, CASE WHEN c.tipo = 'avaliacao' THEN op.id ELSE NULL::uuid END AS id_conteudo_operacional,
               op.id_conteudo, c.titulo, c.tipo, c.descricao, c.id_arquivo, c.url,
               op.ativo, op.data_disponivel, op.data_entrega_limite, op.duracao_minutos, op.tentativas_permitidas, 0 AS prioridade
        FROM operacionais op JOIN public.lms_conteudo c ON c.id = op.id_conteudo
        UNION ALL
        SELECT e.chave, NULL::uuid, d.id_conteudo, c.titulo, c.tipo, c.descricao, c.id_arquivo, c.url,
               true, NULL::timestamptz, NULL::timestamptz, NULL::integer, NULL::integer, 1
        FROM escopos e
        JOIN public.lms_distribuicao d ON d.id_entidade = p_id_entidade
          AND ((e.tipo = 'area' AND d.id_area = e.id) OR (e.tipo = 'componente' AND d.id_componente = e.id) OR (e.tipo = 'modulo' AND d.id_modulo = e.id))
        JOIN public.lms_conteudo c ON c.id = d.id_conteudo
        WHERE c.tipo <> 'avaliacao' OR NOT EXISTS (
            SELECT 1 FROM operacionais op WHERE op.chave = e.chave AND op.id_conteudo = d.id_conteudo AND op.ativo = true
        )
    ), conteudos_escopo AS MATERIALIZED (
        SELECT DISTINCT ON (chave,id_conteudo,id_conteudo_operacional) * FROM fonte
        ORDER BY chave,id_conteudo,id_conteudo_operacional,prioridade
    ), agrupados AS (
        SELECT ce.chave, jsonb_agg(jsonb_build_object(
            'id_conteudo',ce.id_conteudo,'id_conteudo_operacional',ce.id_conteudo_operacional,
            'titulo',ce.titulo,'tipo',ce.tipo,'descricao',ce.descricao,'id_arquivo',ce.id_arquivo,'url',ce.url,
            'status_visibilidade',CASE WHEN ce.data_disponivel IS NOT NULL AND ce.data_disponivel > now() THEN 'agendado'
                WHEN ce.tipo IN ('atividade','avaliacao') AND ce.data_entrega_limite IS NOT NULL AND ce.data_entrega_limite < now() THEN 'prazo_encerrado'
                ELSE 'disponivel' END,
            'data_disponivel',ce.data_disponivel,'data_entrega_limite',ce.data_entrega_limite,
            'duracao_minutos',ce.duracao_minutos,'tentativas_permitidas',ce.tentativas_permitidas,
            'atividade_status',atividade.status,'atividade_nota',atividade.nota,'atividade_tentativa',atividade.tentativa,
            'atividade_texto',atividade.texto_resposta,'atividade_arquivo',atividade.id_arquivo_envio,
            'avaliacao_status',avaliacao.status,'avaliacao_nota',avaliacao.nota_total,'avaliacao_tentativa',avaliacao.tentativa,
            'concluido',CASE WHEN ce.tipo = 'avaliacao' THEN COALESCE(avaliacao.status IN ('entregue','corrigido'),false) ELSE COALESCE(progresso.concluido,false) END
        ) ORDER BY ce.titulo) AS conteudos
        FROM conteudos_escopo ce
        LEFT JOIN LATERAL (
            SELECT status,nota,tentativa,texto_resposta,id_arquivo_envio FROM public.lms_submissao_atividade
            WHERE id_conteudo = ce.id_conteudo AND id_matricula = p_id_matricula ORDER BY tentativa DESC LIMIT 1
        ) atividade ON true
        LEFT JOIN LATERAL (
            SELECT status,nota_total,tentativa FROM public.lms_submissao_avaliacao
            WHERE id_conteudo = ce.id_conteudo AND id_matricula = p_id_matricula
              AND id_conteudo_operacional IS NOT DISTINCT FROM ce.id_conteudo_operacional ORDER BY tentativa DESC LIMIT 1
        ) avaliacao ON true
        LEFT JOIN public.lms_progresso_aluno progresso ON progresso.id_conteudo = ce.id_conteudo AND progresso.id_matricula = p_id_matricula
        WHERE ce.ativo = true
        GROUP BY ce.chave
    )
    SELECT COALESCE(jsonb_object_agg(e.chave,COALESCE(a.conteudos,'[]'::jsonb)),'{}'::jsonb)
    INTO v_resultado FROM escopos e LEFT JOIN agrupados a ON a.chave = e.chave;
    RETURN jsonb_build_object('success',true,'escopos',v_resultado);
END;
$function$;

REVOKE ALL ON FUNCTION public.lms_get_conteudos_do_aluno_lote(uuid,uuid,uuid,jsonb) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_conteudos_do_aluno_lote(uuid,uuid,uuid,jsonb) TO authenticated;
