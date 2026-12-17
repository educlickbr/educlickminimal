-- LMS — contrato de navegação do aluno por ciclo
--
-- Não altera lms_get_curriculo_estrutura nem a RPC de lote existente.
-- O contrato administrativo continua podendo expor aca_curso_modulo; o
-- contrato do aluno deriva a estrutura da matrícula e dos ciclos do programa.
--
-- A definição remota das RPCs existentes foi consultada com pg_get_functiondef
-- em 16/12/2026 antes desta migration. As novas funções permanecem INVOKER.

-- A RLS atual de aca_modulo_componente/aca_componente é administrativa. Este
-- helper é a única exceção DEFINER desta frente: retorna somente id/nome dos
-- componentes alcançados pelos ciclos da própria matrícula. Não expõe linhas
-- administrativas genéricas e valida entidade, programa e matrícula pelo
-- usuário autenticado antes de consultar as relações acadêmicas.
CREATE OR REPLACE FUNCTION public.lms_aluno_componentes_programa(
    p_id_entidade uuid,
    p_id_programa uuid,
    p_id_matricula uuid
) RETURNS TABLE (id uuid, nome text)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
    SELECT DISTINCT comp.id, comp.nome_componente
    FROM public.aca_matricula m
    JOIN public.aca_ciclo_programa cp
      ON cp.id_entidade = m.id_entidade
     AND cp.id_programa = m.id_programa
    JOIN public.aca_ciclo ciclo
      ON ciclo.id_entidade = cp.id_entidade
     AND ciclo.id = cp.id_ciclo
    JOIN public.aca_modulo_componente mc
      ON mc.id_entidade = ciclo.id_entidade
     AND mc.id_modulo = ciclo.id_modulo
    JOIN public.aca_componente comp
      ON comp.id_entidade = mc.id_entidade
     AND comp.id = mc.id_componente
    WHERE m.id = p_id_matricula
      AND m.id_entidade = p_id_entidade
      AND m.id_programa = p_id_programa
      AND m.id_usuario = public.lms_user_expandido_id()
      AND m.status = 'ativa'
    ORDER BY comp.nome_componente, comp.id;
$function$;

REVOKE ALL ON FUNCTION public.lms_aluno_componentes_programa(uuid, uuid, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_aluno_componentes_programa(uuid, uuid, uuid)
    TO authenticated;

-- Estrutura mínima do portal do aluno. Módulos são metadados derivados dos
-- ciclos; a árvore do aluno usa ciclos e aulas como escopos navegáveis.
CREATE OR REPLACE FUNCTION public.lms_get_curriculo_estrutura_aluno(
    p_id_programa uuid,
    p_id_entidade uuid,
    p_id_matricula uuid
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_programa record;
    v_area jsonb;
    v_componentes jsonb;
    v_modulos jsonb;
    v_ciclos jsonb;
    v_aulas jsonb;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.aca_matricula m
        WHERE m.id = p_id_matricula
          AND m.id_entidade = p_id_entidade
          AND m.id_programa = p_id_programa
          AND m.id_usuario = public.lms_user_expandido_id()
          AND m.status = 'ativa'
    ) THEN
        RETURN jsonb_build_object(
            'success', false,
            'code', 'ACESSO_NEGADO',
            'message', 'Acesso negado'
        );
    END IF;

    SELECT p.*, c.nome_curso, a.nome_area
    INTO v_programa
    FROM public.aca_programa p
    JOIN public.aca_curso c ON c.id = p.id_curso
    LEFT JOIN public.aca_area a ON a.id = p.id_area
    WHERE p.id = p_id_programa
      AND p.id_entidade = p_id_entidade;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'success', false,
            'code', 'PROGRAMA_NAO_ENCONTRADO',
            'message', 'Programa não encontrado'
        );
    END IF;

    IF v_programa.id_area IS NOT NULL THEN
        v_area := jsonb_build_object('id', v_programa.id_area, 'nome', v_programa.nome_area);
    ELSE
        v_area := 'null'::jsonb;
    END IF;

    SELECT COALESCE(jsonb_agg(
        jsonb_build_object('id', c.id, 'nome', c.nome)
        ORDER BY c.nome
    ), '[]'::jsonb)
    INTO v_componentes
    FROM public.lms_aluno_componentes_programa(
        p_id_entidade, p_id_programa, p_id_matricula
    ) c;

    SELECT COALESCE(jsonb_agg(
        jsonb_build_object('id', x.id, 'nome', x.nome)
        ORDER BY x.nome
    ), '[]'::jsonb)
    INTO v_modulos
    FROM (
        SELECT DISTINCT m.id, m.nome_modulo AS nome
        FROM public.aca_ciclo_programa cp
        JOIN public.aca_ciclo ciclo ON ciclo.id = cp.id_ciclo
        JOIN public.aca_modulo m ON m.id = ciclo.id_modulo
        WHERE cp.id_entidade = p_id_entidade
          AND cp.id_programa = p_id_programa
          AND ciclo.id_entidade = p_id_entidade
          AND m.id_entidade = p_id_entidade
    ) x;

    SELECT COALESCE(jsonb_agg(jsonb_build_object(
        'id', ciclo.id,
        'nome', COALESCE(ciclo.descricao, 'Ciclo'),
        'id_modulo', ciclo.id_modulo,
        'data_ini', ciclo.data_ini,
        'data_fim', ciclo.data_fim
    ) ORDER BY ciclo.data_ini, ciclo.id), '[]'::jsonb)
    INTO v_ciclos
    FROM public.aca_ciclo_programa cp
    JOIN public.aca_ciclo ciclo ON ciclo.id = cp.id_ciclo
    WHERE cp.id_entidade = p_id_entidade
      AND cp.id_programa = p_id_programa
      AND ciclo.id_entidade = p_id_entidade;

    SELECT COALESCE(jsonb_agg(jsonb_build_object(
        'id', cal.id,
        'nome', 'Aula ' || to_char(cal.dt_hora_ini, 'DD/MM/YYYY'),
        'dt_hora_ini', cal.dt_hora_ini,
        'dt_hora_fim', cal.dt_hora_fim,
        'id_ciclo', cal.id_ciclo
    ) ORDER BY cal.dt_hora_ini, cal.id), '[]'::jsonb)
    INTO v_aulas
    FROM public.aca_calendario cal
    JOIN public.aca_ciclo_programa cp
      ON cp.id_entidade = cal.id_entidade
     AND cp.id_ciclo = cal.id_ciclo
     AND cp.id_programa = p_id_programa
    WHERE cal.id_entidade = p_id_entidade;

    RETURN jsonb_build_object(
        'programa', jsonb_build_object(
            'id', v_programa.id,
            'descricao', v_programa.descricao,
            'curso_nome', v_programa.nome_curso
        ),
        'area', v_area,
        'componentes', v_componentes,
        'modulos', v_modulos,
        'ciclos', v_ciclos,
        'aulas', v_aulas
    );
END;
$function$;

REVOKE ALL ON FUNCTION public.lms_get_curriculo_estrutura_aluno(uuid, uuid, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_curriculo_estrutura_aluno(uuid, uuid, uuid)
    TO authenticated;

-- Lote compatível com lms_get_conteudos_do_aluno_lote, acrescentando a
-- resolução de distribuição de módulo no escopo ciclo. O conteúdo direto do
-- ciclo continua restrito ao próprio ciclo; ele não é copiado para os demais.
CREATE OR REPLACE FUNCTION public.lms_get_conteudos_do_aluno_lote_contexto(
    p_id_programa uuid,
    p_id_entidade uuid,
    p_id_matricula uuid,
    p_escopos jsonb
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_resultado jsonb;
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM public.aca_matricula
        WHERE id = p_id_matricula
          AND id_programa = p_id_programa
          AND id_entidade = p_id_entidade
          AND id_usuario = public.lms_user_expandido_id()
          AND status = 'ativa'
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
              AND EXISTS (
                  SELECT 1 FROM public.lms_conteudo item
                  WHERE item.id = op.id_conteudo AND item.tipo = 'avaliacao'
              )
              AND (
                  op.id_ciclo IN (
                      SELECT cp.id_ciclo
                      FROM public.aca_ciclo_programa cp
                      WHERE cp.id_entidade = p_id_entidade
                        AND cp.id_programa = p_id_programa
                  )
                  OR op.id_calendario IN (
                      SELECT cal.id
                      FROM public.aca_calendario cal
                      JOIN public.aca_ciclo_programa cp
                        ON cp.id_entidade = cal.id_entidade
                       AND cp.id_ciclo = cal.id_ciclo
                      WHERE cp.id_entidade = p_id_entidade
                        AND cp.id_programa = p_id_programa
                  )
              )
            )
          )
          AND (
              (e.tipo = 'programa' AND op.id_area IS NULL AND op.id_componente IS NULL AND op.id_modulo IS NULL AND op.id_ciclo IS NULL AND op.id_calendario IS NULL)
              OR (e.tipo = 'area' AND op.id_area = e.id)
              OR (e.tipo = 'componente' AND op.id_componente = e.id)
              OR (e.tipo = 'modulo' AND op.id_modulo = e.id)
              OR (e.tipo = 'ciclo' AND op.id_ciclo = e.id)
              OR (e.tipo = 'calendario' AND op.id_calendario = e.id)
          )
    ), fonte AS (
        SELECT op.chave,
               CASE WHEN c.tipo = 'avaliacao' THEN op.id ELSE NULL::uuid END AS id_conteudo_operacional,
               op.id_conteudo, c.titulo, c.tipo, c.descricao, c.id_arquivo, c.url,
               op.ativo, op.data_disponivel, op.data_entrega_limite,
               op.duracao_minutos, op.tentativas_permitidas, 0 AS prioridade
        FROM operacionais op
        JOIN public.lms_conteudo c ON c.id = op.id_conteudo

        UNION ALL

        SELECT e.chave, NULL::uuid, d.id_conteudo, c.titulo, c.tipo, c.descricao,
               c.id_arquivo, c.url, true, NULL::timestamptz, NULL::timestamptz,
               NULL::integer, NULL::integer, 1
        FROM escopos e
        JOIN public.lms_distribuicao d
          ON d.id_entidade = p_id_entidade
         AND (
             (e.tipo = 'area' AND d.id_area = e.id)
             OR (e.tipo = 'componente' AND d.id_componente = e.id)
             OR (e.tipo = 'modulo' AND d.id_modulo = e.id)
             OR (
                 e.tipo = 'ciclo'
                 AND d.id_modulo = (
                     SELECT ciclo.id_modulo
                     FROM public.aca_ciclo ciclo
                     WHERE ciclo.id_entidade = p_id_entidade
                       AND ciclo.id = e.id
                 )
                 AND EXISTS (
                     SELECT 1
                     FROM public.aca_ciclo_programa cp
                     WHERE cp.id_entidade = p_id_entidade
                       AND cp.id_ciclo = e.id
                       AND cp.id_programa = p_id_programa
                 )
             )
             OR (
                 e.tipo = 'ciclo'
                 AND d.id_componente IN (
                     SELECT mc.id_componente
                     FROM public.aca_ciclo ciclo
                     JOIN public.aca_modulo_componente mc
                       ON mc.id_entidade = ciclo.id_entidade
                      AND mc.id_modulo = ciclo.id_modulo
                     WHERE ciclo.id_entidade = p_id_entidade
                       AND ciclo.id = e.id
                 )
                 AND EXISTS (
                     SELECT 1
                     FROM public.aca_ciclo_programa cp
                     WHERE cp.id_entidade = p_id_entidade
                       AND cp.id_ciclo = e.id
                       AND cp.id_programa = p_id_programa
                 )
             )
         )
        JOIN public.lms_conteudo c ON c.id = d.id_conteudo
        WHERE c.tipo <> 'avaliacao' OR NOT EXISTS (
            SELECT 1
            FROM operacionais op
            WHERE op.chave = e.chave
              AND op.id_conteudo = d.id_conteudo
              AND op.ativo = true
        )
    ), conteudos_escopo AS MATERIALIZED (
        SELECT DISTINCT ON (chave, id_conteudo, id_conteudo_operacional) *
        FROM fonte
        ORDER BY chave, id_conteudo, id_conteudo_operacional, prioridade
    ), agrupados AS (
        SELECT ce.chave, jsonb_agg(jsonb_build_object(
            'id_conteudo', ce.id_conteudo,
            'id_conteudo_operacional', ce.id_conteudo_operacional,
            'titulo', ce.titulo, 'tipo', ce.tipo, 'descricao', ce.descricao,
            'id_arquivo', ce.id_arquivo, 'url', ce.url,
            'status_visibilidade', CASE
                WHEN ce.data_disponivel IS NOT NULL AND ce.data_disponivel > now() THEN 'agendado'
                WHEN ce.tipo IN ('atividade','avaliacao')
                     AND ce.data_entrega_limite IS NOT NULL
                     AND ce.data_entrega_limite < now() THEN 'prazo_encerrado'
                ELSE 'disponivel'
            END,
            'data_disponivel', ce.data_disponivel,
            'data_entrega_limite', ce.data_entrega_limite,
            'duracao_minutos', ce.duracao_minutos,
            'tentativas_permitidas', ce.tentativas_permitidas,
            'atividade_status', atividade.status,
            'atividade_nota', atividade.nota,
            'atividade_tentativa', atividade.tentativa,
            'atividade_texto', atividade.texto_resposta,
            'atividade_arquivo', atividade.id_arquivo_envio,
            'avaliacao_status', avaliacao.status,
            'avaliacao_nota', avaliacao.nota_total,
            'avaliacao_tentativa', avaliacao.tentativa,
            'concluido', CASE
                WHEN ce.tipo = 'avaliacao'
                    THEN COALESCE(avaliacao.status IN ('entregue','corrigido'), false)
                ELSE COALESCE(progresso.concluido, false)
            END
        ) ORDER BY ce.titulo) AS conteudos
        FROM conteudos_escopo ce
        LEFT JOIN LATERAL (
            SELECT status, nota, tentativa, texto_resposta, id_arquivo_envio
            FROM public.lms_submissao_atividade
            WHERE id_conteudo = ce.id_conteudo
              AND id_matricula = p_id_matricula
            ORDER BY tentativa DESC
            LIMIT 1
        ) atividade ON true
        LEFT JOIN LATERAL (
            SELECT status, nota_total, tentativa
            FROM public.lms_submissao_avaliacao
            WHERE id_conteudo = ce.id_conteudo
              AND id_matricula = p_id_matricula
              AND id_conteudo_operacional IS NOT DISTINCT FROM ce.id_conteudo_operacional
            ORDER BY tentativa DESC
            LIMIT 1
        ) avaliacao ON true
        LEFT JOIN public.lms_progresso_aluno progresso
          ON progresso.id_conteudo = ce.id_conteudo
         AND progresso.id_matricula = p_id_matricula
        WHERE ce.ativo = true
        GROUP BY ce.chave
    )
    SELECT COALESCE(
        jsonb_object_agg(e.chave, COALESCE(a.conteudos, '[]'::jsonb)),
        '{}'::jsonb
    )
    INTO v_resultado
    FROM escopos e
    LEFT JOIN agrupados a ON a.chave = e.chave;

    RETURN jsonb_build_object('success', true, 'escopos', v_resultado);
END;
$function$;

REVOKE ALL ON FUNCTION public.lms_get_conteudos_do_aluno_lote_contexto(uuid, uuid, uuid, jsonb)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_conteudos_do_aluno_lote_contexto(uuid, uuid, uuid, jsonb)
    TO authenticated;

-- Compatibilidade para o carregamento de um único escopo. Mantém o formato
-- antigo { conteudos: [...] }, mas usa o mesmo contexto de aluno e as mesmas
-- regras de herança do lote.
CREATE OR REPLACE FUNCTION public.lms_get_conteudos_do_aluno_contexto(
    p_id_programa uuid,
    p_id_entidade uuid,
    p_id_matricula uuid,
    p_escopo_tipo text,
    p_escopo_id uuid
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_lote jsonb;
    v_chave text := p_escopo_tipo || ':' || p_escopo_id::text;
BEGIN
    v_lote := public.lms_get_conteudos_do_aluno_lote_contexto(
        p_id_programa,
        p_id_entidade,
        p_id_matricula,
        jsonb_build_array(jsonb_build_object(
            'chave', v_chave,
            'tipo', p_escopo_tipo,
            'id', p_escopo_id
        ))
    );

    IF v_lote->>'success' IS DISTINCT FROM 'true' THEN
        RETURN v_lote;
    END IF;

    RETURN jsonb_build_object(
        'conteudos', COALESCE(v_lote->'escopos'->v_chave, '[]'::jsonb)
    );
END;
$function$;

REVOKE ALL ON FUNCTION public.lms_get_conteudos_do_aluno_contexto(uuid, uuid, uuid, text, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_conteudos_do_aluno_contexto(uuid, uuid, uuid, text, uuid)
    TO authenticated;
