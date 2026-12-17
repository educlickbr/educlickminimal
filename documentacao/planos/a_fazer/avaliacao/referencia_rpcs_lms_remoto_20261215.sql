-- REFERÊNCIA DE AUDITORIA: definição consultada no banco remoto em 15/12/2026.
-- NÃO EXECUTAR: estas são cópias do estado anterior às correções.
-- Reconsultar pg_get_functiondef antes de alterar qualquer RPC.

-- lms_finalizar_submissao_avaliacao(p_id_submissao uuid, p_id_entidade uuid, p_respostas jsonb)
CREATE OR REPLACE FUNCTION public.lms_finalizar_submissao_avaliacao(p_id_submissao uuid, p_id_entidade uuid, p_respostas jsonb DEFAULT '[]'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_sub RECORD;
    v_resposta RECORD;
    v_id_pergunta UUID;
    v_id_resp_possivel UUID;
    v_texto TEXT;
    v_id_arquivo_envio UUID;
    v_autoavaliacao BOOLEAN;
    v_nota NUMERIC;
BEGIN
    SELECT sa.*
    INTO v_sub
    FROM public.lms_submissao_avaliacao sa
    JOIN public.aca_matricula m ON m.id = sa.id_matricula
    WHERE sa.id = p_id_submissao
      AND m.id_usuario = public.lms_user_expandido_id();

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'code', 'SUBMISSAO_INVALIDA', 'message', 'Submissão inválida');
    END IF;

    IF v_sub.status = 'entregue' THEN
        RETURN jsonb_build_object('success', false, 'code', 'JA_ENTREGUE', 'message', 'Avaliação já entregue');
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.lms_conteudo_operacional op
        WHERE op.id_conteudo = v_sub.id_conteudo
          AND op.data_entrega_limite IS NOT NULL
          AND op.data_entrega_limite < NOW()
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'PRAZO_EXPIRADO', 'message', 'prazo de envio expirado');
    END IF;

    -- Autoavaliação? (para calcular a nota na hora)
    SELECT COALESCE(av.autoavaliacao, false)
    INTO v_autoavaliacao
    FROM public.lms_avaliacao av
    WHERE av.id_conteudo = v_sub.id_conteudo;

    DELETE FROM public.lms_resposta_aluno WHERE id_submissao_avaliacao = p_id_submissao;

    FOR v_resposta IN SELECT value AS r FROM jsonb_array_elements(p_respostas)
    LOOP
        v_id_pergunta := NULLIF(v_resposta.r->>'id_pergunta', '')::UUID;
        v_id_resp_possivel := NULLIF(v_resposta.r->>'id_resposta_possivel', '')::UUID;
        v_texto := NULLIF(v_resposta.r->>'texto_resposta', '');
        v_id_arquivo_envio := NULLIF(v_resposta.r->>'id_arquivo_envio', '')::UUID;

        IF v_id_pergunta IS NULL THEN CONTINUE; END IF;

        INSERT INTO public.lms_resposta_aluno
            (id_submissao_avaliacao, id_pergunta, id_resposta_possivel, texto_resposta, id_arquivo_envio)
        VALUES
            (p_id_submissao, v_id_pergunta, v_id_resp_possivel, v_texto, v_id_arquivo_envio);
    END LOOP;

    -- Autoavaliação: soma as pontuações das respostas corretas
    IF v_autoavaliacao THEN
        SELECT COALESCE(SUM(p.pontuacao), 0)
        INTO v_nota
        FROM public.lms_resposta_aluno ra
        JOIN public.lms_pergunta p ON p.id = ra.id_pergunta
        JOIN public.lms_resposta_possivel rp ON rp.id = ra.id_resposta_possivel
        WHERE ra.id_submissao_avaliacao = p_id_submissao
          AND rp.correta = true;
    END IF;

    UPDATE public.lms_submissao_avaliacao
    SET data_entrega = NOW(),
        status = 'entregue',
        nota_total = v_nota,
        modificado_em = NOW()
    WHERE id = p_id_submissao;

    INSERT INTO public.lms_progresso_aluno (id_entidade, id_conteudo, id_matricula, concluido, visto_em)
    VALUES (v_sub.id_entidade, v_sub.id_conteudo, v_sub.id_matricula, true, NOW())
    ON CONFLICT (id_conteudo, id_matricula) DO UPDATE
        SET concluido = true, modificado_em = NOW();

    RETURN jsonb_build_object('success', true, 'id', p_id_submissao, 'qtd_respostas', jsonb_array_length(p_respostas), 'nota_total', v_nota);
END;
$function$


-- lms_get_avaliacao_completa(p_id_conteudo uuid, p_id_entidade uuid)
CREATE OR REPLACE FUNCTION public.lms_get_avaliacao_completa(p_id_conteudo uuid, p_id_entidade uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_avaliacao RECORD;
    v_perguntas JSONB;
    v_result JSONB;
BEGIN
    SELECT av.*
    INTO v_avaliacao
    FROM public.lms_avaliacao av
    JOIN public.lms_conteudo c ON c.id = av.id_conteudo
    WHERE av.id_conteudo = p_id_conteudo
      AND c.id_entidade = p_id_entidade;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('avaliacao', 'null'::jsonb, 'perguntas', '[]'::jsonb);
    END IF;

    SELECT COALESCE((
        SELECT jsonb_agg(sub ORDER BY sub.ordem, sub.criado_em) FROM (
            SELECT
                p.id, p.tipo, p.enunciado, p.pontuacao, p.obrigatoria, p.ordem, p.id_arquivo,
                COALESCE((
                    SELECT jsonb_agg(alt ORDER BY alt.ordem, alt.criado_em) FROM (
                        SELECT rp.id, rp.texto, rp.correta, rp.ordem, rp.id_arquivo
                        FROM public.lms_resposta_possivel rp
                        WHERE rp.id_pergunta = p.id
                    ) alt
                ), '[]'::jsonb) AS alternativas
            FROM public.lms_pergunta p
            WHERE p.id_avaliacao = v_avaliacao.id
        ) sub
    ), '[]'::jsonb)
    INTO v_perguntas;

    SELECT jsonb_build_object(
        'avaliacao', jsonb_build_object(
            'id', v_avaliacao.id,
            'nome', v_avaliacao.nome,
            'descricao', v_avaliacao.descricao,
            'id_arquivo_referencia', v_avaliacao.id_arquivo_referencia,
            'ordem_perguntas', v_avaliacao.ordem_perguntas,
            'ambiente_seguro', COALESCE(v_avaliacao.ambiente_seguro, false),
            'autoavaliacao', COALESCE(v_avaliacao.autoavaliacao, false)
        ),
        'perguntas', v_perguntas
    ) INTO v_result;

    RETURN v_result;
END;
$function$


-- lms_get_avaliacao_para_aluno(p_id_conteudo uuid, p_id_entidade uuid, p_id_matricula uuid)
CREATE OR REPLACE FUNCTION public.lms_get_avaliacao_para_aluno(p_id_conteudo uuid, p_id_entidade uuid, p_id_matricula uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_avaliacao RECORD;
    v_perguntas JSONB;
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM public.aca_matricula
        WHERE id = p_id_matricula AND id_usuario = public.lms_user_expandido_id()
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    END IF;

    SELECT av.id, av.ordem_perguntas, av.ambiente_seguro, av.autoavaliacao
    INTO v_avaliacao
    FROM public.lms_avaliacao av
    JOIN public.lms_conteudo c ON c.id = av.id_conteudo
    WHERE av.id_conteudo = p_id_conteudo
      AND c.id_entidade = p_id_entidade
      AND EXISTS (
          SELECT 1 FROM public.lms_conteudo_operacional op
          JOIN public.aca_matricula m ON m.id = p_id_matricula
          WHERE op.id_conteudo = p_id_conteudo
            AND op.ativo = true
            AND (
                op.id_programa = m.id_programa
                OR op.id_ciclo IN (SELECT cp.id_ciclo FROM public.aca_ciclo_programa cp WHERE cp.id_programa = m.id_programa)
                OR op.id_calendario IN (
                    SELECT cal.id FROM public.aca_calendario cal
                    JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = cal.id_ciclo
                    WHERE cp.id_programa = m.id_programa
                )
            )
      );

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'code', 'NAO_DISPONIVEL', 'message', 'Avaliação não encontrada');
    END IF;

    SELECT COALESCE((
        SELECT jsonb_agg(sub ORDER BY (
            CASE WHEN v_avaliacao.ordem_perguntas = 'aleatoria'
                 THEN random() ELSE sub.ordem::double precision END
        )) FROM (
            SELECT
                p.id AS id_pergunta, p.tipo, p.enunciado, p.pontuacao, p.obrigatoria, p.ordem, p.id_arquivo,
                COALESCE((
                    SELECT jsonb_agg(alt ORDER BY (
                        CASE WHEN v_avaliacao.ordem_perguntas = 'aleatoria'
                             THEN random() ELSE alt.ordem::double precision END
                    )) FROM (
                        SELECT rp.id AS id_resposta_possivel, rp.texto, rp.ordem, rp.id_arquivo
                        FROM public.lms_resposta_possivel rp
                        WHERE rp.id_pergunta = p.id
                    ) alt
                ), '[]'::jsonb) AS alternativas
            FROM public.lms_pergunta p
            WHERE p.id_avaliacao = v_avaliacao.id
        ) sub
    ), '[]'::jsonb)
    INTO v_perguntas;

    RETURN jsonb_build_object(
        'success', true,
        'id_avaliacao', v_avaliacao.id,
        'ordem_perguntas', v_avaliacao.ordem_perguntas,
        'ambiente_seguro', COALESCE(v_avaliacao.ambiente_seguro, false),
        'autoavaliacao', COALESCE(v_avaliacao.autoavaliacao, false),
        'perguntas', v_perguntas
    );
END;
$function$


-- lms_get_conteudos_do_aluno(p_id_programa uuid, p_id_entidade uuid, p_id_matricula uuid, p_escopo_tipo text, p_escopo_id uuid)
CREATE OR REPLACE FUNCTION public.lms_get_conteudos_do_aluno(p_id_programa uuid, p_id_entidade uuid, p_id_matricula uuid, p_escopo_tipo text, p_escopo_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_conteudos JSONB;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.aca_matricula
        WHERE id = p_id_matricula
          AND id_programa = p_id_programa
          AND id_usuario = public.lms_user_expandido_id()
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    END IF;

    WITH escopo_operacional AS MATERIALIZED (
        SELECT op.*
        FROM public.lms_conteudo_operacional op
        WHERE op.id_entidade = p_id_entidade
          AND op.id_programa = p_id_programa
          AND (
              (p_escopo_tipo = 'programa' AND op.id_area IS NULL AND op.id_componente IS NULL AND op.id_modulo IS NULL AND op.id_ciclo IS NULL AND op.id_calendario IS NULL)
              OR (p_escopo_tipo = 'area' AND op.id_area = p_escopo_id)
              OR (p_escopo_tipo = 'componente' AND op.id_componente = p_escopo_id)
              OR (p_escopo_tipo = 'modulo' AND op.id_modulo = p_escopo_id)
              OR (p_escopo_tipo = 'ciclo' AND op.id_ciclo = p_escopo_id)
              OR (p_escopo_tipo = 'calendario' AND op.id_calendario = p_escopo_id)
          )
    ),
    fonte AS (
        SELECT
            op.id_conteudo, c.titulo, c.tipo, c.descricao, c.id_arquivo, c.url,
            op.ativo, op.data_disponivel, op.data_entrega_limite,
            op.duracao_minutos, op.tentativas_permitidas, 0 AS prioridade
        FROM escopo_operacional op
        JOIN public.lms_conteudo c ON c.id = op.id_conteudo

        UNION ALL

        SELECT
            d.id_conteudo, c.titulo, c.tipo, c.descricao, c.id_arquivo, c.url,
            true AS ativo, NULL::TIMESTAMPTZ, NULL::TIMESTAMPTZ,
            NULL::INTEGER, NULL::INTEGER, 1 AS prioridade
        FROM public.lms_distribuicao d
        JOIN public.lms_conteudo c ON c.id = d.id_conteudo
        WHERE d.id_entidade = p_id_entidade
          AND (
              (p_escopo_tipo = 'area' AND d.id_area = p_escopo_id)
              OR (p_escopo_tipo = 'componente' AND d.id_componente = p_escopo_id)
              OR (p_escopo_tipo = 'modulo' AND d.id_modulo = p_escopo_id)
          )
    ),
    conteudos_escopo AS MATERIALIZED (
        SELECT DISTINCT ON (id_conteudo) *
        FROM fonte
        ORDER BY id_conteudo, prioridade
    )
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
        'id_conteudo', ce.id_conteudo,
        'titulo', ce.titulo,
        'tipo', ce.tipo,
        'descricao', ce.descricao,
        'id_arquivo', ce.id_arquivo,
        'url', ce.url,
        'status_visibilidade', CASE
            WHEN ce.data_disponivel IS NOT NULL AND ce.data_disponivel > NOW() THEN 'agendado'
            WHEN ce.tipo IN ('atividade', 'avaliacao') AND ce.data_entrega_limite IS NOT NULL AND ce.data_entrega_limite < NOW() THEN 'prazo_encerrado'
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
        'concluido', COALESCE(progresso.concluido, false)
    ) ORDER BY ce.titulo), '[]'::JSONB)
    INTO v_conteudos
    FROM conteudos_escopo ce
    LEFT JOIN LATERAL (
        SELECT status, nota, tentativa, texto_resposta, id_arquivo_envio
        FROM public.lms_submissao_atividade
        WHERE id_conteudo = ce.id_conteudo AND id_matricula = p_id_matricula
        ORDER BY tentativa DESC
        LIMIT 1
    ) atividade ON true
    LEFT JOIN LATERAL (
        SELECT status, nota_total, tentativa
        FROM public.lms_submissao_avaliacao
        WHERE id_conteudo = ce.id_conteudo AND id_matricula = p_id_matricula
        ORDER BY tentativa DESC
        LIMIT 1
    ) avaliacao ON true
    LEFT JOIN public.lms_progresso_aluno progresso
        ON progresso.id_conteudo = ce.id_conteudo
       AND progresso.id_matricula = p_id_matricula
    WHERE ce.ativo = true;

    RETURN jsonb_build_object('conteudos', v_conteudos);
END;
$function$


-- lms_get_entrega_detalhe(p_id_submissao uuid, p_tipo text, p_id_entidade uuid, p_id_usuario uuid)
CREATE OR REPLACE FUNCTION public.lms_get_entrega_detalhe(p_id_submissao uuid, p_tipo text, p_id_entidade uuid, p_id_usuario uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_conteudo_id UUID;
    v_pode_ver BOOLEAN;
    v_entrega JSONB;
    v_perguntas JSONB;
    v_result JSONB;
BEGIN
    IF p_id_usuario IS DISTINCT FROM public.lms_user_expandido_id() THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    END IF;

    IF p_tipo = 'atividade' THEN
        SELECT id_conteudo INTO v_conteudo_id FROM public.lms_submissao_atividade WHERE id = p_id_submissao;
    ELSE
        SELECT id_conteudo INTO v_conteudo_id FROM public.lms_submissao_avaliacao WHERE id = p_id_submissao;
    END IF;

    IF v_conteudo_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'code', 'SUBMISSAO_INVALIDA', 'message', 'Submissão inválida');
    END IF;

    SELECT EXISTS (
        SELECT 1 FROM public.lms_conteudo c
        WHERE c.id = v_conteudo_id AND c.id_entidade = p_id_entidade
          AND (
              c.criado_por = p_id_usuario
              OR EXISTS (
                  SELECT 1 FROM public.lms_conteudo_operacional op
                  WHERE op.id_conteudo = c.id
                    AND op.id_programa IN (SELECT * FROM public.lms_programas_do_docente(p_id_usuario))
              )
          )
    ) INTO v_pode_ver;

    IF NOT v_pode_ver THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Sem acesso a este conteúdo');
    END IF;

    IF p_tipo = 'atividade' THEN
        SELECT jsonb_build_object(
            'tipo', 'atividade',
            'id_submissao', sa.id,
            'titulo', c.titulo,
            'texto_resposta', sa.texto_resposta,
            'id_arquivo_envio', sa.id_arquivo_envio,
            'nota', sa.nota,
            'comentario', sa.comentario,
            'tentativa', sa.tentativa,
            'corrigido_por', sa.corrigido_por,
            'corrigido_em', sa.corrigido_em,
            'corrigido_por_nome', uec.nome_completo,
            'eh_meu', (c.criado_por = p_id_usuario)
        )
        INTO v_result
        FROM public.lms_submissao_atividade sa
        JOIN public.lms_conteudo c ON c.id = sa.id_conteudo
        LEFT JOIN public.user_expandido uec ON uec.id = sa.corrigido_por
        WHERE sa.id = p_id_submissao;

        RETURN v_result;
    END IF;

    -- Avaliação: entrega + perguntas com resposta do aluno + gabarito
    SELECT jsonb_build_object(
        'tipo', 'avaliacao',
        'id_submissao', sav.id,
        'titulo', c.titulo,
        'nome', av.nome,
        'nota', sav.nota_total,
        'comentario', sav.comentario,
        'tentativa', sav.tentativa,
        'corrigido_por', sav.corrigido_por,
        'corrigido_em', sav.corrigido_em,
        'corrigido_por_nome', uec.nome_completo,
        'eh_meu', (c.criado_por = p_id_usuario)
    )
    INTO v_entrega
    FROM public.lms_submissao_avaliacao sav
    JOIN public.lms_conteudo c ON c.id = sav.id_conteudo
    JOIN public.lms_avaliacao av ON av.id_conteudo = c.id
    LEFT JOIN public.user_expandido uec ON uec.id = sav.corrigido_por
    WHERE sav.id = p_id_submissao;

    SELECT COALESCE(jsonb_agg(sub ORDER BY sub.ordem), '[]'::jsonb)
    INTO v_perguntas
    FROM (
        SELECT
            p.id AS id_pergunta,
            p.enunciado,
            p.tipo,
            p.pontuacao,
            p.ordem,
            ra.texto_resposta AS resposta_texto,
            ra.id_resposta_possivel AS resposta_escolhida_id,
            COALESCE((
                SELECT jsonb_agg(alt ORDER BY alt.ordem) FROM (
                    SELECT
                        rp.id AS id_resposta_possivel,
                        rp.texto,
                        rp.correta,
                        rp.ordem,
                        (rp.id = ra.id_resposta_possivel) AS escolhida
                    FROM public.lms_resposta_possivel rp
                    WHERE rp.id_pergunta = p.id
                ) alt
            ), '[]'::jsonb) AS alternativas
        FROM public.lms_pergunta p
        LEFT JOIN public.lms_resposta_aluno ra
            ON ra.id_pergunta = p.id AND ra.id_submissao_avaliacao = p_id_submissao
        WHERE p.id_avaliacao = (SELECT id FROM public.lms_avaliacao WHERE id_conteudo = v_conteudo_id)
        ORDER BY p.ordem
    ) sub;

    RETURN v_entrega || jsonb_build_object('perguntas', v_perguntas);
END;
$function$


-- lms_iniciar_submissao_avaliacao(p_id_conteudo uuid, p_id_entidade uuid, p_id_matricula uuid)
CREATE OR REPLACE FUNCTION public.lms_iniciar_submissao_avaliacao(p_id_conteudo uuid, p_id_entidade uuid, p_id_matricula uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_op RECORD;
    v_tentativa INTEGER;
    v_sub_id UUID;
    v_qtd_submissoes INTEGER;
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM public.aca_matricula
        WHERE id = p_id_matricula AND id_usuario = public.lms_user_expandido_id()
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'MATRICULA_INVALIDA', 'message', 'Matrícula inválida');
    END IF;

    SELECT op.*, c.tipo
    INTO v_op
    FROM public.lms_conteudo_operacional op
    JOIN public.lms_conteudo c ON c.id = op.id_conteudo
    WHERE op.id_conteudo = p_id_conteudo
      AND op.id_entidade = p_id_entidade
      AND op.ativo = true
    LIMIT 1;

    IF NOT FOUND OR v_op.tipo <> 'avaliacao' THEN
        RETURN jsonb_build_object('success', false, 'code', 'NAO_DISPONIVEL', 'message', 'Conteúdo não disponível');
    END IF;

    IF v_op.data_disponivel IS NOT NULL AND v_op.data_disponivel > NOW() THEN
        RETURN jsonb_build_object('success', false, 'code', 'NAO_DISPONIVEL', 'message', 'Avaliação ainda não disponível');
    END IF;

    IF v_op.data_entrega_limite IS NOT NULL AND v_op.data_entrega_limite < NOW() THEN
        RETURN jsonb_build_object('success', false, 'code', 'PRAZO_EXPIRADO', 'message', 'prazo de envio expirado');
    END IF;

    SELECT COUNT(*) INTO v_qtd_submissoes
    FROM public.lms_submissao_avaliacao
    WHERE id_conteudo = p_id_conteudo AND id_matricula = p_id_matricula
      AND status <> 'rascunho';

    IF v_op.tentativas_permitidas IS NOT NULL AND v_qtd_submissoes >= v_op.tentativas_permitidas THEN
        RETURN jsonb_build_object('success', false, 'code', 'SEM_TENTATIVAS', 'message', 'Número máximo de tentativas atingido');
    END IF;

    SELECT COALESCE(MAX(tentativa), 0) + 1 INTO v_tentativa
    FROM public.lms_submissao_avaliacao
    WHERE id_conteudo = p_id_conteudo AND id_matricula = p_id_matricula;

    INSERT INTO public.lms_submissao_avaliacao
        (id_entidade, id_conteudo, id_matricula, tentativa, data_inicio, status)
    VALUES
        (p_id_entidade, p_id_conteudo, p_id_matricula, v_tentativa, NOW(), 'em_andamento')
    RETURNING id INTO v_sub_id;

    RETURN jsonb_build_object(
        'success', true,
        'id', v_sub_id,
        'tentativa', v_tentativa,
        'duracao_minutos', v_op.duracao_minutos,
        'data_entrega_limite', v_op.data_entrega_limite
    );
END;
$function$


-- lms_upsert_avaliacao_completa(p_id_conteudo uuid, p_id_entidade uuid, p_nome text, p_descricao text, p_perguntas jsonb, p_usuario_id uuid, p_ordem_perguntas text, p_ambiente_seguro boolean, p_autoavaliacao boolean)
CREATE OR REPLACE FUNCTION public.lms_upsert_avaliacao_completa(p_id_conteudo uuid, p_id_entidade uuid, p_nome text, p_descricao text DEFAULT NULL::text, p_perguntas jsonb DEFAULT '[]'::jsonb, p_usuario_id uuid DEFAULT NULL::uuid, p_ordem_perguntas text DEFAULT 'fixa'::text, p_ambiente_seguro boolean DEFAULT false, p_autoavaliacao boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_avaliacao_id UUID;
    v_pergunta RECORD;
    v_alternativa RECORD;
    v_nome TEXT;
    v_descricao TEXT;
    v_tipo TEXT;
    v_enunciado TEXT;
    v_pontuacao NUMERIC;
    v_obrigatoria BOOLEAN;
    v_ordem INTEGER;
    v_id_arquivo UUID;
    v_pergunta_id UUID;
    v_alt_ordem INTEGER;
BEGIN
    -- Garante que o conteúdo pertence à entidade
    IF NOT EXISTS (
        SELECT 1 FROM public.lms_conteudo
        WHERE id = p_id_conteudo AND id_entidade = p_id_entidade
    ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Conteúdo não encontrado');
    END IF;

    -- Autoavaliação não permite perguntas dissertativas
    IF p_autoavaliacao AND EXISTS (
        SELECT 1 FROM jsonb_array_elements(p_perguntas) AS q
        WHERE q->>'tipo' = 'dissertativa'
    ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Autoavaliação não permite perguntas dissertativas');
    END IF;

    -- Nome/descrição: usa os valores enviados ou os do conteúdo
    SELECT COALESCE(p_nome, titulo), COALESCE(p_descricao, descricao)
    INTO v_nome, v_descricao
    FROM public.lms_conteudo
    WHERE id = p_id_conteudo;

    -- Upsert da avaliação (1:1 com conteúdo)
    INSERT INTO public.lms_avaliacao (id_conteudo, nome, descricao, ordem_perguntas, ambiente_seguro, autoavaliacao)
    VALUES (p_id_conteudo, v_nome, v_descricao,
            CASE WHEN p_ordem_perguntas = 'aleatoria' THEN 'aleatoria' ELSE 'fixa' END,
            p_ambiente_seguro, p_autoavaliacao)
    ON CONFLICT (id_conteudo) DO UPDATE
        SET nome = EXCLUDED.nome,
            descricao = EXCLUDED.descricao,
            ordem_perguntas = EXCLUDED.ordem_perguntas,
            ambiente_seguro = EXCLUDED.ambiente_seguro,
            autoavaliacao = EXCLUDED.autoavaliacao,
            modificado_em = NOW()
    RETURNING id INTO v_avaliacao_id;

    -- REPLACE: remove perguntas antigas (CASCADE apaga alternativas)
    DELETE FROM public.lms_pergunta WHERE id_avaliacao = v_avaliacao_id;

    -- Insere as novas perguntas (value AS p: alias correto do jsonb_array_elements)
    v_ordem := 0;
    FOR v_pergunta IN SELECT value AS p FROM jsonb_array_elements(p_perguntas)
    LOOP
        v_tipo := v_pergunta.p->>'tipo';
        v_enunciado := v_pergunta.p->>'enunciado';
        v_pontuacao := COALESCE((v_pergunta.p->>'pontuacao')::NUMERIC, 0);
        v_obrigatoria := COALESCE((v_pergunta.p->>'obrigatoria')::BOOLEAN, true);
        v_id_arquivo := NULLIF(v_pergunta.p->>'id_arquivo', '')::UUID;

        INSERT INTO public.lms_pergunta (
            id_avaliacao, tipo, enunciado, pontuacao, obrigatoria, ordem, id_arquivo
        )
        VALUES (
            v_avaliacao_id,
            COALESCE(v_tipo, 'dissertativa')::lms_tipo_pergunta,
            COALESCE(v_enunciado, ''),
            v_pontuacao,
            v_obrigatoria,
            v_ordem,
            v_id_arquivo
        )
        RETURNING id INTO v_pergunta_id;

        -- Alternativas (se múltipla escolha)
        IF v_tipo = 'multipla_escolha' THEN
            v_alt_ordem := 0;
            FOR v_alternativa IN SELECT value AS alt FROM jsonb_array_elements(
                COALESCE(v_pergunta.p->'alternativas', '[]'::jsonb)
            )
            LOOP
                INSERT INTO public.lms_resposta_possivel (
                    id_pergunta, texto, correta, ordem
                )
                VALUES (
                    v_pergunta_id,
                    COALESCE(v_alternativa.alt->>'texto', ''),
                    COALESCE((v_alternativa.alt->>'correta')::BOOLEAN, false),
                    v_alt_ordem
                );
                v_alt_ordem := v_alt_ordem + 1;
            END LOOP;
        END IF;

        v_ordem := v_ordem + 1;
    END LOOP;

    RETURN jsonb_build_object('success', true, 'id', v_avaliacao_id, 'qtd_perguntas', jsonb_array_length(p_perguntas));
END;
$function$



