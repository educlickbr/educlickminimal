-- Segurança do gabarito e vinculação inicial da submissão à aplicação.
-- SECURITY DEFINER em iniciar/finalizar: o aluno não tem escrita direta em
-- notas/submissões nem leitura de gabarito. Ambas validam identidade e entidade,
-- têm search_path protegido e não são acessíveis ao papel anon.
-- A nova RPC exige a aplicação escolhida; o contrato legado bloqueia ambiguidades.

CREATE TABLE public.lms_gabarito (
    id_resposta_possivel uuid PRIMARY KEY REFERENCES public.lms_resposta_possivel(id) ON DELETE CASCADE,
    correta boolean
);
INSERT INTO public.lms_gabarito (id_resposta_possivel, correta)
SELECT id, correta FROM public.lms_resposta_possivel;
ALTER TABLE public.lms_gabarito ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.lms_gabarito FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.lms_gabarito TO authenticated;

CREATE OR REPLACE FUNCTION public.lms_pode_gerir_gabarito(p_alternativa uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $function$
    SELECT public.lms_usuario_eh_gestor() IS TRUE AND EXISTS (
        SELECT 1 FROM public.lms_resposta_possivel rp
        JOIN public.lms_pergunta p ON p.id = rp.id_pergunta
        JOIN public.lms_avaliacao av ON av.id = p.id_avaliacao
        JOIN public.lms_conteudo c ON c.id = av.id_conteudo
        WHERE rp.id = p_alternativa
          AND public.lms_usuario_pertence_entidade(c.id_entidade) IS TRUE
    );
$function$;
REVOKE ALL ON FUNCTION public.lms_pode_gerir_gabarito(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.lms_pode_gerir_gabarito(uuid) TO authenticated;
CREATE POLICY lms_gabarito_select ON public.lms_gabarito FOR SELECT TO authenticated
USING (public.lms_pode_gerir_gabarito(id_resposta_possivel));
CREATE POLICY lms_gabarito_insert ON public.lms_gabarito FOR INSERT TO authenticated
WITH CHECK (public.lms_pode_gerir_gabarito(id_resposta_possivel));
CREATE POLICY lms_gabarito_update ON public.lms_gabarito FOR UPDATE TO authenticated
USING (public.lms_pode_gerir_gabarito(id_resposta_possivel))
WITH CHECK (public.lms_pode_gerir_gabarito(id_resposta_possivel));
CREATE POLICY lms_gabarito_delete ON public.lms_gabarito FOR DELETE TO authenticated
USING (public.lms_pode_gerir_gabarito(id_resposta_possivel));

ALTER TABLE public.lms_submissao_avaliacao
ADD COLUMN id_conteudo_operacional uuid REFERENCES public.lms_conteudo_operacional(id);

-- Preencher somente quando existe exatamente uma aplicação compatível.
WITH candidatas AS (
 SELECT sa.id AS id_submissao, op.id AS id_operacional,
        count(*) OVER (PARTITION BY sa.id) AS quantidade
 FROM public.lms_submissao_avaliacao sa
 JOIN public.aca_matricula m ON m.id = sa.id_matricula AND m.id_entidade = sa.id_entidade
 JOIN public.lms_conteudo_operacional op ON op.id_conteudo = sa.id_conteudo AND op.id_entidade = sa.id_entidade
 WHERE op.id_programa = m.id_programa
    OR (op.id_programa IS NULL AND (
      op.id_ciclo IN (SELECT cp.id_ciclo FROM public.aca_ciclo_programa cp WHERE cp.id_programa = m.id_programa)
      OR op.id_calendario IN (SELECT cal.id FROM public.aca_calendario cal JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = cal.id_ciclo WHERE cp.id_programa = m.id_programa)))
)
UPDATE public.lms_submissao_avaliacao sa SET id_conteudo_operacional = c.id_operacional
FROM candidatas c WHERE sa.id = c.id_submissao AND c.quantidade = 1;
ALTER TABLE public.lms_submissao_avaliacao
DROP CONSTRAINT lms_submissao_avaliacao_id_conteudo_id_matricula_tentativa_key;
CREATE UNIQUE INDEX lms_submissao_avaliacao_operacional_tentativa_key
ON public.lms_submissao_avaliacao (id_conteudo_operacional, id_matricula, tentativa)
WHERE id_conteudo_operacional IS NOT NULL;
CREATE UNIQUE INDEX lms_submissao_avaliacao_legada_tentativa_key
ON public.lms_submissao_avaliacao (id_conteudo, id_matricula, tentativa)
WHERE id_conteudo_operacional IS NULL;

-- O aluno escreve exclusivamente por RPC autenticada, nunca diretamente.
DROP POLICY "lms_submissao_avaliacao: estudante insert own" ON public.lms_submissao_avaliacao;
DROP POLICY "lms_submissao_avaliacao: estudante update own" ON public.lms_submissao_avaliacao;
DROP POLICY "lms_resposta_aluno: estudante insert own" ON public.lms_resposta_aluno;
DROP POLICY "lms_resposta_aluno: estudante delete own" ON public.lms_resposta_aluno;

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
    IF public.lms_usuario_eh_gestor() IS NOT TRUE
       OR public.lms_usuario_pertence_entidade(p_id_entidade) IS NOT TRUE THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    END IF;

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
        SELECT jsonb_agg(sub ORDER BY sub.ordem) FROM (
            SELECT
                p.id, p.tipo, p.enunciado, p.pontuacao, p.obrigatoria, p.ordem, p.id_arquivo,
                COALESCE((
                    SELECT jsonb_agg(alt ORDER BY alt.ordem) FROM (
                        SELECT rp.id, rp.texto, gab.correta, rp.ordem, rp.id_arquivo
                        FROM public.lms_resposta_possivel rp
                        LEFT JOIN public.lms_gabarito gab ON gab.id_resposta_possivel = rp.id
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
;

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
    v_alternativa_id UUID;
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
                    id_pergunta, texto, ordem
                )
                VALUES (
                    v_pergunta_id,
                    COALESCE(v_alternativa.alt->>'texto', ''),
                    v_alt_ordem
                ) RETURNING id INTO v_alternativa_id;
                INSERT INTO public.lms_gabarito (id_resposta_possivel, correta)
                VALUES (v_alternativa_id, COALESCE((v_alternativa.alt->>'correta')::BOOLEAN, false));
                v_alt_ordem := v_alt_ordem + 1;
            END LOOP;
        END IF;

        v_ordem := v_ordem + 1;
    END LOOP;

    RETURN jsonb_build_object('success', true, 'id', v_avaliacao_id, 'qtd_perguntas', jsonb_array_length(p_perguntas));
END;
$function$
;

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
                        gab.correta,
                        rp.ordem,
                        (rp.id = ra.id_resposta_possivel) AS escolhida
                    FROM public.lms_resposta_possivel rp
                    LEFT JOIN public.lms_gabarito gab ON gab.id_resposta_possivel = rp.id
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
;

CREATE OR REPLACE FUNCTION public.lms_iniciar_submissao_avaliacao(p_id_conteudo uuid, p_id_entidade uuid, p_id_matricula uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_op RECORD;
    v_tentativa INTEGER;
    v_sub_id UUID;
    v_qtd_submissoes INTEGER;
    v_qtd_aplicacoes INTEGER;
BEGIN
    IF public.lms_usuario_eh_estudante() IS NOT TRUE
       OR public.lms_usuario_pertence_entidade(p_id_entidade) IS NOT TRUE
       OR NOT EXISTS (
        SELECT 1 FROM public.aca_matricula
        WHERE id = p_id_matricula AND id_usuario = public.lms_user_expandido_id()
          AND id_entidade = p_id_entidade
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'MATRICULA_INVALIDA', 'message', 'Matrícula inválida');
    END IF;

    -- Serializa tentativas da mesma matrícula.
    PERFORM 1 FROM public.aca_matricula WHERE id = p_id_matricula FOR UPDATE;

    -- Não inferir qual aplicação corresponde a uma tentativa histórica ambígua.
    IF EXISTS (
        SELECT 1 FROM public.lms_submissao_avaliacao
        WHERE id_conteudo = p_id_conteudo AND id_matricula = p_id_matricula
          AND id_conteudo_operacional IS NULL AND status <> 'rascunho'
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'APLICACAO_LEGADA_PENDENTE', 'message', 'A submissão anterior precisa ter a aplicação identificada');
    END IF;

    SELECT count(*) INTO v_qtd_aplicacoes
    FROM public.lms_conteudo_operacional op
    JOIN public.lms_conteudo c ON c.id = op.id_conteudo
    JOIN public.aca_matricula m ON m.id = p_id_matricula
    WHERE op.id_conteudo = p_id_conteudo AND op.id_entidade = p_id_entidade
      AND c.id_entidade = p_id_entidade AND c.tipo = 'avaliacao' AND op.ativo = true
      AND (op.id_programa = m.id_programa
        OR (op.id_programa IS NULL AND (op.id_ciclo IN (SELECT cp.id_ciclo FROM public.aca_ciclo_programa cp WHERE cp.id_programa = m.id_programa)
        OR op.id_calendario IN (SELECT cal.id FROM public.aca_calendario cal JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = cal.id_ciclo WHERE cp.id_programa = m.id_programa))));
    IF v_qtd_aplicacoes <> 1 THEN
        RETURN jsonb_build_object('success', false, 'code', 'APLICACAO_INDEFINIDA', 'message', 'Aplicação não encontrada ou ambígua');
    END IF;

    SELECT op.*, c.tipo
    INTO v_op
    FROM public.lms_conteudo_operacional op
    JOIN public.lms_conteudo c ON c.id = op.id_conteudo
    JOIN public.aca_matricula m ON m.id = p_id_matricula
    WHERE op.id_conteudo = p_id_conteudo
      AND op.id_entidade = p_id_entidade AND c.id_entidade = p_id_entidade
      AND op.ativo = true AND c.tipo = 'avaliacao'
      AND (op.id_programa = m.id_programa
        OR (op.id_programa IS NULL AND (op.id_ciclo IN (SELECT cp.id_ciclo FROM public.aca_ciclo_programa cp WHERE cp.id_programa = m.id_programa)
        OR op.id_calendario IN (SELECT cal.id FROM public.aca_calendario cal JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = cal.id_ciclo WHERE cp.id_programa = m.id_programa))));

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
    WHERE id_conteudo_operacional = v_op.id AND id_matricula = p_id_matricula
      AND status <> 'rascunho';

    IF v_op.tentativas_permitidas IS NOT NULL AND v_qtd_submissoes >= v_op.tentativas_permitidas THEN
        RETURN jsonb_build_object('success', false, 'code', 'SEM_TENTATIVAS', 'message', 'Número máximo de tentativas atingido');
    END IF;

    SELECT COALESCE(MAX(tentativa), 0) + 1 INTO v_tentativa
    FROM public.lms_submissao_avaliacao
    WHERE id_conteudo_operacional = v_op.id AND id_matricula = p_id_matricula;

    INSERT INTO public.lms_submissao_avaliacao
        (id_entidade, id_conteudo, id_matricula, id_conteudo_operacional, tentativa, data_inicio, status)
    VALUES
        (p_id_entidade, p_id_conteudo, p_id_matricula, v_op.id, v_tentativa, NOW(), 'em_andamento')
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
;

CREATE OR REPLACE FUNCTION public.lms_finalizar_submissao_avaliacao(p_id_submissao uuid, p_id_entidade uuid, p_respostas jsonb DEFAULT '[]'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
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
    IF public.lms_usuario_eh_estudante() IS NOT TRUE
       OR public.lms_usuario_pertence_entidade(p_id_entidade) IS NOT TRUE
       OR jsonb_typeof(p_respostas) IS DISTINCT FROM 'array' THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    END IF;

    SELECT sa.*
    INTO v_sub
    FROM public.lms_submissao_avaliacao sa
    JOIN public.aca_matricula m ON m.id = sa.id_matricula
    WHERE sa.id = p_id_submissao
      AND sa.id_entidade = p_id_entidade AND m.id_entidade = p_id_entidade
      AND m.id_usuario = public.lms_user_expandido_id()
    FOR UPDATE OF sa;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'code', 'SUBMISSAO_INVALIDA', 'message', 'Submissão inválida');
    END IF;

    IF v_sub.status IS DISTINCT FROM 'em_andamento' THEN
        RETURN jsonb_build_object('success', false, 'code', 'JA_ENTREGUE', 'message', 'Avaliação já entregue');
    END IF;

    IF v_sub.id_conteudo_operacional IS NULL OR NOT EXISTS (
        SELECT 1 FROM public.lms_conteudo_operacional op
        WHERE op.id = v_sub.id_conteudo_operacional AND op.id_conteudo = v_sub.id_conteudo
          AND op.id_entidade = p_id_entidade
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'APLICACAO_INDEFINIDA', 'message', 'Aplicação da submissão não identificada');
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.lms_conteudo_operacional op
        WHERE op.id = v_sub.id_conteudo_operacional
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
        IF NOT EXISTS (
            SELECT 1 FROM public.lms_pergunta p
            JOIN public.lms_avaliacao av ON av.id = p.id_avaliacao
            WHERE p.id = v_id_pergunta AND av.id_conteudo = v_sub.id_conteudo
        ) OR (v_id_resp_possivel IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM public.lms_resposta_possivel rp
            WHERE rp.id = v_id_resp_possivel AND rp.id_pergunta = v_id_pergunta
        )) OR (v_id_arquivo_envio IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM public.global_arquivos a
            WHERE a.id = v_id_arquivo_envio AND a.id_entidade = p_id_entidade
              AND a.criado_por = public.lms_user_expandido_id()
        )) THEN
            RAISE EXCEPTION 'Resposta fora da avaliação autorizada' USING ERRCODE = '42501';
        END IF;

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
        JOIN public.lms_gabarito gab ON gab.id_resposta_possivel = ra.id_resposta_possivel
        WHERE ra.id_submissao_avaliacao = p_id_submissao
          AND gab.correta = true;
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
;

REVOKE ALL ON FUNCTION public.lms_iniciar_submissao_avaliacao(uuid,uuid,uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.lms_finalizar_submissao_avaliacao(uuid,uuid,jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.lms_iniciar_submissao_avaliacao(uuid,uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.lms_finalizar_submissao_avaliacao(uuid,uuid,jsonb) TO authenticated;
ALTER TABLE public.lms_resposta_possivel DROP COLUMN correta;



-- A listagem mantém uma entrada por aplicação de avaliação.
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
          AND (
              op.id_programa = p_id_programa
              OR (op.id_programa IS NULL AND EXISTS (SELECT 1 FROM public.lms_conteudo item WHERE item.id = op.id_conteudo AND item.tipo = 'avaliacao')
                AND (
                  op.id_ciclo IN (SELECT cp.id_ciclo FROM public.aca_ciclo_programa cp WHERE cp.id_programa = p_id_programa)
                  OR op.id_calendario IN (
                      SELECT cal.id FROM public.aca_calendario cal
                      JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = cal.id_ciclo
                      WHERE cp.id_programa = p_id_programa
                  )
                )
              )
          )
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
            CASE WHEN c.tipo = 'avaliacao' THEN op.id ELSE NULL::uuid END AS id_conteudo_operacional,
            op.id_conteudo, c.titulo, c.tipo, c.descricao, c.id_arquivo, c.url,
            op.ativo, op.data_disponivel, op.data_entrega_limite,
            op.duracao_minutos, op.tentativas_permitidas, 0 AS prioridade
        FROM escopo_operacional op
        JOIN public.lms_conteudo c ON c.id = op.id_conteudo

        UNION ALL

        SELECT
            NULL::uuid AS id_conteudo_operacional,
            d.id_conteudo, c.titulo, c.tipo, c.descricao, c.id_arquivo, c.url,
            true AS ativo, NULL::TIMESTAMPTZ, NULL::TIMESTAMPTZ,
            NULL::INTEGER, NULL::INTEGER, 1 AS prioridade
        FROM public.lms_distribuicao d
        JOIN public.lms_conteudo c ON c.id = d.id_conteudo
        WHERE d.id_entidade = p_id_entidade
          AND (c.tipo <> 'avaliacao' OR NOT EXISTS (SELECT 1 FROM escopo_operacional eo WHERE eo.id_conteudo = d.id_conteudo AND eo.ativo = true))
          AND (
              (p_escopo_tipo = 'area' AND d.id_area = p_escopo_id)
              OR (p_escopo_tipo = 'componente' AND d.id_componente = p_escopo_id)
              OR (p_escopo_tipo = 'modulo' AND d.id_modulo = p_escopo_id)
          )
    ),
    conteudos_escopo AS MATERIALIZED (
        SELECT DISTINCT ON (id_conteudo, id_conteudo_operacional) *
        FROM fonte
        ORDER BY id_conteudo, id_conteudo_operacional, prioridade
    )
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
        'id_conteudo', ce.id_conteudo,
        'id_conteudo_operacional', ce.id_conteudo_operacional,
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
        'concluido', CASE WHEN ce.tipo = 'avaliacao' THEN COALESCE(avaliacao.status IN ('entregue', 'corrigido'), false) ELSE COALESCE(progresso.concluido, false) END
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
          AND id_conteudo_operacional IS NOT DISTINCT FROM ce.id_conteudo_operacional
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

;

-- A função contextual só inicia a aplicação identificada e conferida no banco.
CREATE OR REPLACE FUNCTION public.lms_iniciar_submissao_avaliacao_contextual(p_id_conteudo uuid, p_id_entidade uuid, p_id_matricula uuid, p_id_conteudo_operacional uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_op RECORD;
    v_tentativa INTEGER;
    v_sub_id UUID;
    v_qtd_submissoes INTEGER;
    v_qtd_aplicacoes INTEGER;
BEGIN
    IF public.lms_usuario_eh_estudante() IS NOT TRUE
       OR public.lms_usuario_pertence_entidade(p_id_entidade) IS NOT TRUE
       OR NOT EXISTS (
        SELECT 1 FROM public.aca_matricula
        WHERE id = p_id_matricula AND id_usuario = public.lms_user_expandido_id()
          AND id_entidade = p_id_entidade
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'MATRICULA_INVALIDA', 'message', 'Matrícula inválida');
    END IF;

    -- Serializa tentativas da mesma matrícula.
    PERFORM 1 FROM public.aca_matricula WHERE id = p_id_matricula FOR UPDATE;

    -- Não inferir qual aplicação corresponde a uma tentativa histórica ambígua.
    IF EXISTS (
        SELECT 1 FROM public.lms_submissao_avaliacao
        WHERE id_conteudo = p_id_conteudo AND id_matricula = p_id_matricula
          AND id_conteudo_operacional IS NULL AND status <> 'rascunho'
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'APLICACAO_LEGADA_PENDENTE', 'message', 'A submissão anterior precisa ter a aplicação identificada');
    END IF;

    SELECT count(*) INTO v_qtd_aplicacoes
    FROM public.lms_conteudo_operacional op
    JOIN public.lms_conteudo c ON c.id = op.id_conteudo
    JOIN public.aca_matricula m ON m.id = p_id_matricula
    WHERE op.id = p_id_conteudo_operacional AND op.id_conteudo = p_id_conteudo AND op.id_entidade = p_id_entidade
      AND c.id_entidade = p_id_entidade AND c.tipo = 'avaliacao' AND op.ativo = true
      AND (op.id_programa = m.id_programa
        OR (op.id_programa IS NULL AND (op.id_ciclo IN (SELECT cp.id_ciclo FROM public.aca_ciclo_programa cp WHERE cp.id_programa = m.id_programa)
        OR op.id_calendario IN (SELECT cal.id FROM public.aca_calendario cal JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = cal.id_ciclo WHERE cp.id_programa = m.id_programa))));
    IF v_qtd_aplicacoes <> 1 THEN
        RETURN jsonb_build_object('success', false, 'code', 'APLICACAO_INDEFINIDA', 'message', 'Aplicação não encontrada ou ambígua');
    END IF;

    SELECT op.*, c.tipo
    INTO v_op
    FROM public.lms_conteudo_operacional op
    JOIN public.lms_conteudo c ON c.id = op.id_conteudo
    JOIN public.aca_matricula m ON m.id = p_id_matricula
    WHERE op.id = p_id_conteudo_operacional AND op.id_conteudo = p_id_conteudo
      AND op.id_entidade = p_id_entidade AND c.id_entidade = p_id_entidade
      AND op.ativo = true AND c.tipo = 'avaliacao'
      AND (op.id_programa = m.id_programa
        OR (op.id_programa IS NULL AND (op.id_ciclo IN (SELECT cp.id_ciclo FROM public.aca_ciclo_programa cp WHERE cp.id_programa = m.id_programa)
        OR op.id_calendario IN (SELECT cal.id FROM public.aca_calendario cal JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = cal.id_ciclo WHERE cp.id_programa = m.id_programa))));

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
    WHERE id_conteudo_operacional = v_op.id AND id_matricula = p_id_matricula
      AND status <> 'rascunho';

    IF v_op.tentativas_permitidas IS NOT NULL AND v_qtd_submissoes >= v_op.tentativas_permitidas THEN
        RETURN jsonb_build_object('success', false, 'code', 'SEM_TENTATIVAS', 'message', 'Número máximo de tentativas atingido');
    END IF;

    SELECT COALESCE(MAX(tentativa), 0) + 1 INTO v_tentativa
    FROM public.lms_submissao_avaliacao
    WHERE id_conteudo_operacional = v_op.id AND id_matricula = p_id_matricula;

    INSERT INTO public.lms_submissao_avaliacao
        (id_entidade, id_conteudo, id_matricula, id_conteudo_operacional, tentativa, data_inicio, status)
    VALUES
        (p_id_entidade, p_id_conteudo, p_id_matricula, v_op.id, v_tentativa, NOW(), 'em_andamento')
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
;
REVOKE ALL ON FUNCTION public.lms_iniciar_submissao_avaliacao_contextual(uuid,uuid,uuid,uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.lms_iniciar_submissao_avaliacao_contextual(uuid,uuid,uuid,uuid) TO authenticated;

-- O aluno precisa ter iniciado uma submissão da própria matrícula.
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
          JOIN public.lms_submissao_avaliacao sa ON sa.id_conteudo_operacional = op.id
             AND sa.id_matricula = m.id AND sa.id_entidade = p_id_entidade
             AND sa.id_conteudo = p_id_conteudo AND sa.status = 'em_andamento'
          WHERE op.id_conteudo = p_id_conteudo
            AND op.ativo = true
            AND (
                op.id_programa = m.id_programa
                OR (op.id_programa IS NULL AND (
                  op.id_ciclo IN (SELECT cp.id_ciclo FROM public.aca_ciclo_programa cp WHERE cp.id_programa = m.id_programa)
                  OR op.id_calendario IN (
                    SELECT cal.id FROM public.aca_calendario cal
                    JOIN public.aca_ciclo_programa cp ON cp.id_ciclo = cal.id_ciclo
                    WHERE cp.id_programa = m.id_programa
                  )
                ))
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

;

CREATE OR REPLACE FUNCTION public.lms_estudante_pode_ler_avaliacao(p_avaliacao uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $function$
 SELECT public.lms_usuario_eh_estudante() IS TRUE AND EXISTS (
   SELECT 1 FROM public.lms_avaliacao av
   JOIN public.lms_submissao_avaliacao sa ON sa.id_conteudo = av.id_conteudo
   JOIN public.aca_matricula m ON m.id = sa.id_matricula
   JOIN public.lms_conteudo_operacional op ON op.id = sa.id_conteudo_operacional
      AND op.id_conteudo = sa.id_conteudo AND op.id_entidade = sa.id_entidade
   WHERE av.id = p_avaliacao AND m.id_usuario = public.lms_user_expandido_id()
     AND m.id_entidade = sa.id_entidade AND sa.status = 'em_andamento'
     AND op.ativo IS TRUE AND (op.data_disponivel IS NULL OR op.data_disponivel <= now())
     AND (op.data_entrega_limite IS NULL OR op.data_entrega_limite >= now())
     AND public.lms_usuario_pertence_entidade(sa.id_entidade) IS TRUE
 );
$function$;
REVOKE ALL ON FUNCTION public.lms_estudante_pode_ler_avaliacao(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.lms_estudante_pode_ler_avaliacao(uuid) TO authenticated;
DROP POLICY "lms_pergunta: estudante select" ON public.lms_pergunta;
CREATE POLICY "lms_pergunta: estudante select" ON public.lms_pergunta
FOR SELECT TO authenticated USING (public.lms_estudante_pode_ler_avaliacao(id_avaliacao));


