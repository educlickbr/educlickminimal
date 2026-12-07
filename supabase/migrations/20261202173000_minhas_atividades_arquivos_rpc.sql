-- ============================================================
-- RPCs: arquivos do aluno em Minhas Atividades
-- Data: 2026-12-02
-- Descrição: mantém autorização de arquivos no banco, sem acesso direto
--            a tabelas de domínio pelos BFFs.
-- ============================================================

CREATE OR REPLACE FUNCTION public.lms_aluno_autorizar_arquivo(
    p_id_arquivo UUID,
    p_id_entidade UUID,
    p_id_programa UUID DEFAULT NULL,
    p_id_matricula UUID DEFAULT NULL,
    p_escopo_tipo TEXT DEFAULT NULL,
    p_escopo_id UUID DEFAULT NULL,
    p_recurso TEXT DEFAULT NULL,
    p_recurso_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user_expandido UUID := public.lms_user_expandido_id();
    v_arquivo RECORD;
    v_matricula RECORD;
    v_conteudos JSONB;
    v_id_conteudo UUID;
BEGIN
    IF v_user_expandido IS NULL OR NOT public.lms_usuario_eh_estudante() THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    END IF;

    SELECT id, path, nome_original, id_entidade, criado_por, escopo
      INTO v_arquivo
      FROM public.global_arquivos
     WHERE id = p_id_arquivo;

    IF NOT FOUND OR v_arquivo.id_entidade IS DISTINCT FROM p_id_entidade
       OR NOT public.lms_usuario_pertence_entidade(p_id_entidade) THEN
        RETURN jsonb_build_object('success', false, 'code', 'ARQUIVO_NAO_AUTORIZADO', 'message', 'Arquivo não autorizado');
    END IF;

    -- Arquivo recém-enviado pelo próprio aluno pode ser reaberto antes de a
    -- submissão ser persistida; a propriedade continua sendo server-side.
    IF v_arquivo.escopo = 'minhas_atividades'
       AND v_arquivo.criado_por = v_user_expandido THEN
        RETURN jsonb_build_object(
            'success', true,
            'id', v_arquivo.id,
            'path', v_arquivo.path,
            'nome_original', v_arquivo.nome_original
        );
    END IF;

    IF p_id_programa IS NULL OR p_id_matricula IS NULL
       OR p_escopo_tipo IS NULL OR p_escopo_id IS NULL
       OR p_recurso IS NULL OR p_recurso_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'code', 'CONTEXTO_OBRIGATORIO', 'message', 'Contexto do conteúdo é obrigatório');
    END IF;

    SELECT id, id_programa
      INTO v_matricula
      FROM public.aca_matricula
     WHERE id = p_id_matricula
       AND id_entidade = p_id_entidade
       AND id_programa = p_id_programa
       AND id_usuario = v_user_expandido;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'code', 'MATRICULA_INVALIDA', 'message', 'Matrícula inválida');
    END IF;

    v_conteudos := public.lms_get_conteudos_do_aluno(
        p_id_programa,
        p_id_entidade,
        p_id_matricula,
        p_escopo_tipo,
        p_escopo_id
    );

    IF COALESCE((v_conteudos->>'success')::BOOLEAN, true) = false THEN
        RETURN jsonb_build_object('success', false, 'code', 'CONTEUDO_NAO_AUTORIZADO', 'message', 'Conteúdo fora da matrícula');
    END IF;

    IF p_recurso = 'conteudo' THEN
        SELECT c.id
          INTO v_id_conteudo
          FROM public.lms_conteudo c
         WHERE c.id = p_recurso_id
           AND c.id_entidade = p_id_entidade
           AND c.id_arquivo = p_id_arquivo;
    ELSIF p_recurso = 'atividade' THEN
        SELECT a.id_conteudo
          INTO v_id_conteudo
          FROM public.lms_atividade a
         WHERE a.id = p_recurso_id
           AND a.id_arquivo_referencia = p_id_arquivo;
    ELSIF p_recurso = 'avaliacao' THEN
        SELECT a.id_conteudo
          INTO v_id_conteudo
          FROM public.lms_avaliacao a
         WHERE a.id = p_recurso_id
           AND a.id_arquivo_referencia = p_id_arquivo;
    ELSIF p_recurso = 'pergunta' THEN
        SELECT a.id_conteudo
          INTO v_id_conteudo
          FROM public.lms_pergunta p
          JOIN public.lms_avaliacao a ON a.id = p.id_avaliacao
         WHERE p.id = p_recurso_id
           AND p.id_arquivo = p_id_arquivo;
    ELSIF p_recurso = 'alternativa' THEN
        SELECT a.id_conteudo
          INTO v_id_conteudo
          FROM public.lms_resposta_possivel r
          JOIN public.lms_pergunta p ON p.id = r.id_pergunta
          JOIN public.lms_avaliacao a ON a.id = p.id_avaliacao
         WHERE r.id = p_recurso_id
           AND r.id_arquivo = p_id_arquivo;
    END IF;

    IF v_id_conteudo IS NULL OR NOT EXISTS (
        SELECT 1
          FROM jsonb_array_elements(COALESCE(v_conteudos->'conteudos', '[]'::JSONB)) item
         WHERE item->>'id_conteudo' = v_id_conteudo::TEXT
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'ARQUIVO_NAO_AUTORIZADO', 'message', 'Arquivo fora do conteúdo autorizado');
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'id', v_arquivo.id,
        'path', v_arquivo.path,
        'nome_original', v_arquivo.nome_original
    );
END;
$$;

CREATE OR REPLACE FUNCTION public.lms_aluno_registrar_arquivo(
    p_path TEXT,
    p_tamanho_bytes BIGINT,
    p_mimetype TEXT,
    p_nome_original TEXT,
    p_id_entidade UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user_expandido UUID := public.lms_user_expandido_id();
    v_arquivo RECORD;
BEGIN
    IF v_user_expandido IS NULL
       OR NOT public.lms_usuario_eh_estudante()
       OR NOT public.lms_usuario_pertence_entidade(p_id_entidade) THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    END IF;

    INSERT INTO public.global_arquivos (
        path, tamanho_bytes, mimetype, nome_original, escopo, id_entidade, criado_por
    )
    VALUES (
        p_path, p_tamanho_bytes, p_mimetype, p_nome_original,
        'minhas_atividades', p_id_entidade, v_user_expandido
    )
    RETURNING id, path, nome_original INTO v_arquivo;

    RETURN jsonb_build_object(
        'success', true,
        'dbRecord', jsonb_build_object(
            'id', v_arquivo.id,
            'path', v_arquivo.path,
            'nome_original', v_arquivo.nome_original
        )
    );
END;
$$;

CREATE OR REPLACE FUNCTION public.lms_aluno_remover_arquivo(
    p_id_arquivo UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user_expandido UUID := public.lms_user_expandido_id();
    v_arquivo RECORD;
BEGIN
    IF v_user_expandido IS NULL OR NOT public.lms_usuario_eh_estudante() THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    END IF;

    SELECT id, path, id_entidade, criado_por, escopo
      INTO v_arquivo
      FROM public.global_arquivos
     WHERE id = p_id_arquivo;

    IF NOT FOUND
       OR v_arquivo.escopo <> 'minhas_atividades'
       OR v_arquivo.criado_por <> v_user_expandido
       OR NOT public.lms_usuario_pertence_entidade(v_arquivo.id_entidade) THEN
        RETURN jsonb_build_object('success', false, 'code', 'ARQUIVO_NAO_AUTORIZADO', 'message', 'Arquivo não autorizado');
    END IF;

    IF EXISTS (
        SELECT 1
          FROM public.lms_submissao_atividade s
         WHERE s.id_arquivo_envio = p_id_arquivo
           AND s.status IS DISTINCT FROM 'rascunho'::public.lms_status_submissao
    ) OR EXISTS (
        SELECT 1
          FROM public.lms_resposta_aluno r
         WHERE r.id_arquivo_envio = p_id_arquivo
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'ARQUIVO_FINALIZADO', 'message', 'Arquivo já pertence a uma entrega finalizada');
    END IF;

    DELETE FROM public.global_arquivos
     WHERE id = p_id_arquivo
       AND escopo = 'minhas_atividades'
       AND criado_por = v_user_expandido;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'code', 'ARQUIVO_NAO_REMOVIDO', 'message', 'Arquivo não foi removido');
    END IF;

    RETURN jsonb_build_object('success', true);
END;
$$;

REVOKE ALL ON FUNCTION public.lms_aluno_autorizar_arquivo(uuid, uuid, uuid, uuid, text, uuid, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_aluno_autorizar_arquivo(uuid, uuid, uuid, uuid, text, uuid, text, uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.lms_aluno_registrar_arquivo(text, bigint, text, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_aluno_registrar_arquivo(text, bigint, text, text, uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.lms_aluno_remover_arquivo(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_aluno_remover_arquivo(uuid) TO authenticated;
