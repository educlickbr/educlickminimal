-- ============================================================
-- Processos — hardening da vertical
-- Data: 2026-12-01
--
-- Escopo:
--   * helper mínimo para RLS de user_expandido por entidade;
--   * RPCs invoker com nomes próprios para listagem e detalhes;
--   * remove id_auth desnecessário do retorno novo;
--   * preserva a assinatura da avaliação e restringe a mutação a gestores;
--   * fixa search_path e grants das RPCs legadas da vertical.
--
-- Não altera nem remove as assinaturas legadas usadas por matrículas,
-- docentes e formulários. As RPCs novas têm nomes próprios para impedir que
-- defaults/overloads produzam resolução ambígua no PostgREST.
-- ============================================================

-- ============================================================
-- Helper de RLS
-- ============================================================
-- SECURITY DEFINER é usado somente porque a policy de user_expandido precisa
-- consultar user_entidade_user, cuja policy de SELECT permite apenas as
-- entidades do próprio usuário e causaria recursão/negação para gestores.
-- O helper retorna apenas booleano, usa search_path fixo e não expõe dados.
CREATE OR REPLACE FUNCTION public.app_user_expandido_visivel_para_caller(
    p_id_user_expandido uuid
)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT
        COALESCE(auth.jwt() ->> 'papel', '') = 'admin'
        OR (
            COALESCE(auth.jwt() ->> 'papel', '') LIKE 'aca_%'
            AND EXISTS (
                SELECT 1
                FROM public.user_entidade_user ueu
                WHERE ueu.id_user = p_id_user_expandido
                  AND EXISTS (
                      SELECT 1
                      FROM jsonb_array_elements_text(
                          COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)
                      ) e(entidade_id)
                      WHERE e.entidade_id = ueu.id_entidade::text
                  )
            )
        );
$$;

REVOKE ALL ON FUNCTION public.app_user_expandido_visivel_para_caller(uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.app_user_expandido_visivel_para_caller(uuid)
    TO authenticated;

COMMENT ON FUNCTION public.app_user_expandido_visivel_para_caller(uuid) IS
    'Helper booleano de RLS: permite gestores admin/aca lerem user_expandido vinculado às entidades do JWT; não expõe dados.';

CREATE POLICY "user_expandido: gestores leem usuarios da entidade"
    ON public.user_expandido
    FOR SELECT
    TO authenticated
    USING (public.app_user_expandido_visivel_para_caller(id));

-- ============================================================
-- Hardening da avaliação sem alterar a assinatura pública
-- ============================================================
-- A policy legada permite que o candidato atualize a própria linha para
-- suportar o fluxo de inscrição. Essa RPC, porém, é uma operação de gestão:
-- ela só pode mudar os três status quando o caller é admin global ou papel
-- acadêmico com a entidade da inscrição no JWT. Continua INVOKER e usa RLS.
CREATE OR REPLACE FUNCTION public.aca_avaliar_inscricao(
    p_id_inscricao uuid,
    p_campo text,
    p_valor text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_id_entidade uuid;
BEGIN
    IF p_campo NOT IN ('status_dados', 'status_documentacao', 'status_candidatura') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Campo inválido');
    END IF;

    IF p_valor NOT IN ('pendente', 'aprovado', 'reprovado') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Valor inválido');
    END IF;

    SELECT ins.id_entidade
    INTO v_id_entidade
    FROM public.aca_processo_seletivo_inscricoes ins
    WHERE ins.id = p_id_inscricao;

    IF v_id_entidade IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Inscrição não encontrada');
    END IF;

    IF COALESCE(auth.jwt() ->> 'papel', '') <> 'admin'
       AND NOT (
           COALESCE(auth.jwt() ->> 'papel', '') LIKE 'aca_%'
           AND EXISTS (
               SELECT 1
               FROM jsonb_array_elements_text(
                   COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)
               ) entidade(entidade_id)
               WHERE entidade.entidade_id = v_id_entidade::text
           )
       ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Sem permissão');
    END IF;

    EXECUTE format(
        'UPDATE public.aca_processo_seletivo_inscricoes SET %I = $1, modificado_em = now() WHERE id = $2',
        p_campo
    ) USING p_valor, p_id_inscricao;

    RETURN jsonb_build_object('success', true, 'campo', p_campo, 'valor', p_valor);
END;
$$;

-- ============================================================
-- RPC nova: listagem autenticada de inscrições para /processos
-- ============================================================
CREATE OR REPLACE FUNCTION public.aca_get_inscricoes_processos_admin(
    p_id_entidade uuid,
    p_id_area uuid DEFAULT NULL,
    p_ano_semestre text DEFAULT NULL,
    p_busca text DEFAULT NULL,
    p_pagina integer DEFAULT 1,
    p_limite integer DEFAULT 20
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_id_pergunta_foto uuid;
    v_offset integer;
    v_total integer;
    v_itens jsonb;
BEGIN
    SELECT id
    INTO v_id_pergunta_foto
    FROM public.cmct_pergunta_form
    WHERE nome_interno = 'sua_foto'
      AND global = true
    LIMIT 1;

    v_offset := (p_pagina - 1) * p_limite;

    SELECT COUNT(*)
    INTO v_total
    FROM public.aca_processo_seletivo_inscricoes ins
    JOIN public.user_expandido ue ON ue.id = ins.id_usuario
    JOIN public.aca_processo_seletivo ps
      ON ps.id = ins.id_processo
     AND ps.id_entidade = p_id_entidade
    JOIN public.aca_programa prog
      ON prog.id = ins.id_programa
     AND prog.id_entidade = p_id_entidade
    WHERE ins.id_entidade = p_id_entidade
      AND (p_id_area IS NULL OR prog.id_area = p_id_area)
      AND (
          p_ano_semestre IS NULL
          OR EXISTS (
              SELECT 1
              FROM public.aca_ciclo_programa cp
              JOIN public.aca_ciclo c ON c.id = cp.id_ciclo
              WHERE cp.id_programa = prog.id
                AND c.ano_semestre = p_ano_semestre
              ORDER BY c.data_ini ASC
              LIMIT 1
          )
      )
      AND (
          p_busca IS NULL
          OR ue.nome_completo ILIKE '%' || p_busca || '%'
          OR ue.email ILIKE '%' || p_busca || '%'
      );

    SELECT jsonb_agg(sub ORDER BY sub.criado_em DESC)
    INTO v_itens
    FROM (
        SELECT
            ins.id,
            ins.criado_em,
            ins.status_dados,
            ins.status_documentacao,
            ins.status_candidatura,
            ins.tipo_candidatura,
            ue.id AS id_usuario,
            ue.nome_completo,
            ue.email,
            resp_foto.id_arquivo AS id_foto,
            prog.id AS id_programa,
            prog.descricao AS nome_display,
            a.nome_area,
            ps.id AS id_processo_seletivo,
            ps.nome_processo,
            (
                SELECT c.ano_semestre
                FROM public.aca_ciclo_programa cp
                JOIN public.aca_ciclo c ON c.id = cp.id_ciclo
                WHERE cp.id_programa = prog.id
                ORDER BY c.data_ini ASC
                LIMIT 1
            ) AS ano_semestre
        FROM public.aca_processo_seletivo_inscricoes ins
        JOIN public.user_expandido ue ON ue.id = ins.id_usuario
        JOIN public.aca_processo_seletivo ps
          ON ps.id = ins.id_processo
         AND ps.id_entidade = p_id_entidade
        JOIN public.aca_programa prog
          ON prog.id = ins.id_programa
         AND prog.id_entidade = p_id_entidade
        LEFT JOIN public.aca_area a ON a.id = prog.id_area
        LEFT JOIN public.aca_resposta_form resp_foto
          ON resp_foto.id_user_expandido = ins.id_usuario
         AND resp_foto.id_entidade = p_id_entidade
         AND resp_foto.id_pergunta = v_id_pergunta_foto
        WHERE ins.id_entidade = p_id_entidade
          AND (p_id_area IS NULL OR prog.id_area = p_id_area)
          AND (
              p_ano_semestre IS NULL
              OR EXISTS (
                  SELECT 1
                  FROM public.aca_ciclo_programa cp
                  JOIN public.aca_ciclo c ON c.id = cp.id_ciclo
                  WHERE cp.id_programa = prog.id
                    AND c.ano_semestre = p_ano_semestre
                  ORDER BY c.data_ini ASC
                  LIMIT 1
              )
          )
          AND (
              p_busca IS NULL
              OR ue.nome_completo ILIKE '%' || p_busca || '%'
              OR ue.email ILIKE '%' || p_busca || '%'
          )
        LIMIT p_limite
        OFFSET v_offset
    ) sub;

    RETURN jsonb_build_object(
        'success', true,
        'itens', COALESCE(v_itens, '[]'::jsonb),
        'total', v_total,
        'pagina', p_pagina,
        'limite', p_limite
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_get_inscricoes_processos_admin(
    uuid, uuid, text, text, integer, integer
) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_inscricoes_processos_admin(
    uuid, uuid, text, text, integer, integer
) TO authenticated;

-- ============================================================
-- RPC nova: detalhes autenticados de uma inscrição
-- ============================================================
CREATE OR REPLACE FUNCTION public.aca_get_inscricao_detalhes_admin(
    p_id_inscricao uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_id_usuario uuid;
    v_id_entidade uuid;
    v_programa_id uuid;
    v_area_id uuid;
    v_tipo_proc text;
    v_tipo_cand text;
    v_target_programa_id uuid;
    v_target_area_id uuid;
    v_inscricao jsonb;
    v_processo jsonb;
    v_blocos jsonb;
    v_perguntas jsonb;
    v_respostas jsonb;
BEGIN
    SELECT
        ins.id_usuario,
        ins.id_entidade,
        ins.id_programa,
        prog.id_area,
        COALESCE(ins.tipo_processo::text, 'seletivo'),
        COALESCE(ins.tipo_candidatura::text, 'estudante'),
        jsonb_build_object(
            'id', ins.id,
            'criado_em', ins.criado_em,
            'tipo_candidatura', ins.tipo_candidatura,
            'status_dados', ins.status_dados,
            'status_documentacao', ins.status_documentacao,
            'status_candidatura', ins.status_candidatura,
            'usuario', jsonb_build_object(
                'nome_completo', ue.nome_completo,
                'email', ue.email
            )
        ),
        jsonb_build_object(
            'id', ps.id,
            'nome_processo', ps.nome_processo,
            'programa_nome', prog.descricao
        )
    INTO
        v_id_usuario,
        v_id_entidade,
        v_programa_id,
        v_area_id,
        v_tipo_proc,
        v_tipo_cand,
        v_inscricao,
        v_processo
    FROM public.aca_processo_seletivo_inscricoes ins
    JOIN public.aca_processo_seletivo ps
      ON ps.id = ins.id_processo
     AND ps.id_entidade = ins.id_entidade
    JOIN public.aca_programa prog
      ON prog.id = ins.id_programa
     AND prog.id_entidade = ins.id_entidade
    LEFT JOIN public.user_expandido ue ON ue.id = ins.id_usuario
    WHERE ins.id = p_id_inscricao;

    IF v_inscricao IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Inscrição não encontrada'
        );
    END IF;

    v_target_programa_id := v_programa_id;
    v_target_area_id := v_area_id;

    IF NOT EXISTS (
        SELECT 1
        FROM public.aca_form_config fc
        WHERE fc.id_entidade = v_id_entidade
          AND fc.programa_id = v_programa_id
          AND fc.tipo_proc::text = v_tipo_proc
          AND fc.tipo_cand::text = v_tipo_cand
    ) THEN
        v_target_programa_id := NULL;
    END IF;

    WITH config_data AS (
        SELECT
            fc.bloco_nome,
            fc.bloco_ordem,
            jsonb_agg(
                jsonb_build_object(
                    'config_id', fc.id,
                    'pergunta_id', p.id,
                    'nome_interno', p.nome_interno,
                    'label', p.label,
                    'placeholder', p.placeholder,
                    'tipo_pergunta', p.tipo_pergunta,
                    'opcoes', p.opcoes,
                    'largura', fc.largura,
                    'altura', fc.altura,
                    'obrigatorio', fc.obrigatorio,
                    'pergunta_ordem', fc.pergunta_ordem,
                    'depende_de_pergunta_id', fc.depende_de_pergunta_id,
                    'resposta_esperada', fc.resposta_esperada
                ) ORDER BY fc.pergunta_ordem ASC
            ) AS perguntas
        FROM public.aca_form_config fc
        JOIN public.cmct_pergunta_form p ON p.id = fc.pergunta_id
        WHERE fc.id_entidade = v_id_entidade
          AND fc.tipo_proc::text = v_tipo_proc
          AND fc.tipo_cand::text = v_tipo_cand
          AND (
              (
                  v_target_programa_id IS NOT NULL
                  AND fc.programa_id = v_target_programa_id
              )
              OR (
                  v_target_programa_id IS NULL
                  AND v_target_area_id IS NOT NULL
                  AND fc.area_id = v_target_area_id
              )
              OR (
                  v_target_programa_id IS NULL
                  AND v_target_area_id IS NULL
                  AND fc.programa_id IS NULL
                  AND fc.area_id IS NULL
              )
          )
        GROUP BY fc.bloco_nome, fc.bloco_ordem
    )
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'bloco', bloco_nome,
                'ordem', bloco_ordem,
                'perguntas', perguntas
            ) ORDER BY bloco_ordem
        ),
        '[]'::jsonb
    )
    INTO v_blocos
    FROM config_data;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'pergunta_id', fc.pergunta_id,
                'nome_interno', p.nome_interno,
                'label', p.label,
                'placeholder', p.placeholder,
                'tipo_pergunta', p.tipo_pergunta,
                'opcoes', p.opcoes,
                'largura', fc.largura,
                'altura', fc.altura,
                'obrigatorio', fc.obrigatorio,
                'bloco_nome', fc.bloco_nome,
                'bloco_ordem', fc.bloco_ordem,
                'pergunta_ordem', fc.pergunta_ordem
            ) ORDER BY fc.bloco_ordem, fc.pergunta_ordem
        ),
        '[]'::jsonb
    )
    INTO v_perguntas
    FROM public.aca_form_config fc
    JOIN public.cmct_pergunta_form p ON p.id = fc.pergunta_id
    WHERE fc.id_entidade = v_id_entidade
      AND fc.tipo_proc::text = v_tipo_proc
      AND fc.tipo_cand::text = v_tipo_cand
      AND (
          (v_target_programa_id IS NOT NULL AND fc.programa_id = v_target_programa_id)
          OR (v_target_programa_id IS NULL AND v_target_area_id IS NOT NULL AND fc.area_id = v_target_area_id)
          OR (v_target_programa_id IS NULL AND v_target_area_id IS NULL AND fc.programa_id IS NULL AND fc.area_id IS NULL)
      );

    -- Mantém o contrato do BFF anterior: o valor de cada pergunta é a
    -- resposta direta e o arquivo fica na chave auxiliar *_id_arquivo.
    SELECT COALESCE(jsonb_object_agg(respostas.key, respostas.value), '{}'::jsonb)
    INTO v_respostas
    FROM (
        SELECT
            ar.id_pergunta::text AS key,
            to_jsonb(ar.resposta) AS value
        FROM public.aca_resposta_form ar
        WHERE ar.id_entidade = v_id_entidade
          AND ar.id_user_expandido = v_id_usuario
          AND ar.id_pergunta IN (
              SELECT fc.pergunta_id
              FROM public.aca_form_config fc
              WHERE fc.id_entidade = v_id_entidade
                AND fc.tipo_proc::text = v_tipo_proc
                AND fc.tipo_cand::text = v_tipo_cand
                AND (
                    (v_target_programa_id IS NOT NULL AND fc.programa_id = v_target_programa_id)
                    OR (v_target_programa_id IS NULL AND v_target_area_id IS NOT NULL AND fc.area_id = v_target_area_id)
                    OR (v_target_programa_id IS NULL AND v_target_area_id IS NULL AND fc.programa_id IS NULL AND fc.area_id IS NULL)
                )
          )
        UNION ALL
        SELECT
            ar.id_pergunta::text || '_id_arquivo' AS key,
            to_jsonb(ar.id_arquivo) AS value
        FROM public.aca_resposta_form ar
        WHERE ar.id_entidade = v_id_entidade
          AND ar.id_user_expandido = v_id_usuario
          AND ar.id_arquivo IS NOT NULL
          AND ar.id_pergunta IN (
              SELECT fc.pergunta_id
              FROM public.aca_form_config fc
              WHERE fc.id_entidade = v_id_entidade
                AND fc.tipo_proc::text = v_tipo_proc
                AND fc.tipo_cand::text = v_tipo_cand
                AND (
                    (v_target_programa_id IS NOT NULL AND fc.programa_id = v_target_programa_id)
                    OR (v_target_programa_id IS NULL AND v_target_area_id IS NOT NULL AND fc.area_id = v_target_area_id)
                    OR (v_target_programa_id IS NULL AND v_target_area_id IS NULL AND fc.programa_id IS NULL AND fc.area_id IS NULL)
                )
          )
    ) respostas;

    RETURN jsonb_build_object(
        'success', true,
        'inscricao', v_inscricao,
        'processo', v_processo,
        'blocos', v_blocos,
        'perguntas', v_perguntas,
        'respostas', v_respostas
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_get_inscricao_detalhes_admin(uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_inscricao_detalhes_admin(uuid)
    TO authenticated;

-- ============================================================
-- Hardening das RPCs legadas ainda usadas por callers acadêmicos.
-- ============================================================
ALTER FUNCTION public.aca_get_areas_para_processos(uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_get_inscricoes_filtradas(uuid, uuid, text, text)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_get_inscricoes_filtradas(uuid, uuid, text, text, integer, integer)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_get_processos_filtrados(uuid, uuid, text, text)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_avaliar_inscricao(uuid, text, text)
    SET search_path = public, pg_temp;

REVOKE ALL ON FUNCTION public.aca_get_areas_para_processos(uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_areas_para_processos(uuid)
    TO authenticated;

REVOKE ALL ON FUNCTION public.aca_get_inscricoes_filtradas(uuid, uuid, text, text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_inscricoes_filtradas(uuid, uuid, text, text)
    TO authenticated;

REVOKE ALL ON FUNCTION public.aca_get_inscricoes_filtradas(uuid, uuid, text, text, integer, integer)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_inscricoes_filtradas(uuid, uuid, text, text, integer, integer)
    TO authenticated;

REVOKE ALL ON FUNCTION public.aca_get_processos_filtrados(uuid, uuid, text, text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_processos_filtrados(uuid, uuid, text, text)
    TO authenticated;

REVOKE ALL ON FUNCTION public.aca_avaliar_inscricao(uuid, text, text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_avaliar_inscricao(uuid, text, text)
    TO authenticated;
