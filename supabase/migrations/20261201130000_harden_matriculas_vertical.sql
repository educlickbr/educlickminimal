-- ============================================================
-- Matrículas — hardening da vertical
-- Data: 2026-12-01
--
-- Escopo:
--   * derivação de entidade no BFF, sem fallback/ID vindo do cliente;
--   * RPC de detalhes autenticada e INVOKER, sem .from() no BFF;
--   * search_path fixo e grants explícitos das RPCs desta vertical;
--   * autorização explícita de gestor na alteração de status;
--   * leitura controlada de perguntas globais para gestores acadêmicos.
--
-- As assinaturas legadas são preservadas. Nenhuma RPC é removida.
-- A identidade de negócio continua sendo user_expandido.id.
-- ============================================================

-- ============================================================
-- Hardening de search_path e ACL das RPCs legadas
-- ============================================================
ALTER FUNCTION public.aca_get_matriculas_filtradas(
    uuid, uuid, text, uuid, text, text, integer, integer
) SET search_path = public, pg_temp;
REVOKE ALL ON FUNCTION public.aca_get_matriculas_filtradas(
    uuid, uuid, text, uuid, text, text, integer, integer
) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_matriculas_filtradas(
    uuid, uuid, text, uuid, text, text, integer, integer
) TO authenticated;

ALTER FUNCTION public.aca_get_turmas_para_matriculas(uuid)
    SET search_path = public, pg_temp;
REVOKE ALL ON FUNCTION public.aca_get_turmas_para_matriculas(uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_turmas_para_matriculas(uuid)
    TO authenticated;

ALTER FUNCTION public.aca_get_respostas_usuario(uuid, uuid[])
    SET search_path = public, pg_temp;
REVOKE ALL ON FUNCTION public.aca_get_respostas_usuario(uuid, uuid[])
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_respostas_usuario(uuid, uuid[])
    TO authenticated;

-- ============================================================
-- Leitura de perguntas globais para gestores autenticados
-- ============================================================
-- A configuração por entidade já possui RLS. Perguntas globais são apenas
-- metadados do formulário e precisam ser visíveis para que a RPC INVOKER
-- monte a mesma resposta que a página já consumia via função compartilhada.
CREATE POLICY "cmct_pergunta_form: gestores leem perguntas globais"
    ON public.cmct_pergunta_form
    FOR SELECT
    TO authenticated
    USING (
        global = true
        AND (
            COALESCE(auth.jwt() ->> 'papel', '') = 'admin'
            OR (
                COALESCE(auth.jwt() ->> 'papel', '') LIKE 'aca_%'
                AND jsonb_array_length(
                    COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)
                ) > 0
            )
        )
    );

-- ============================================================
-- Mutação autenticada: somente gestor da entidade pode inativar
-- ============================================================
CREATE OR REPLACE FUNCTION public.aca_inativar_matricula(
    p_id uuid,
    p_status text DEFAULT 'inativa'
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_status_atual text;
    v_id_entidade uuid;
BEGIN
    IF p_status IS NULL OR p_status NOT IN ('ativa', 'inativa', 'cancelada') THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Status inválido. Use: ativa, inativa ou cancelada'
        );
    END IF;

    SELECT m.status, m.id_entidade
    INTO v_status_atual, v_id_entidade
    FROM public.aca_matricula m
    WHERE m.id = p_id;

    IF v_id_entidade IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Matrícula não encontrada'
        );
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

    IF v_status_atual = p_status THEN
        RETURN jsonb_build_object(
            'success', true,
            'id', p_id,
            'status', p_status,
            'message', 'Matrícula já está com este status'
        );
    END IF;

    UPDATE public.aca_matricula
    SET status = p_status,
        modificado_em = NOW()
    WHERE id = p_id;

    RETURN jsonb_build_object(
        'success', true,
        'id', p_id,
        'status', p_status
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_inativar_matricula(uuid, text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_inativar_matricula(uuid, text)
    TO authenticated;

-- ============================================================
-- RPC INVOKER de detalhes da matrícula
-- ============================================================
CREATE OR REPLACE FUNCTION public.aca_get_matricula_detalhes_admin(
    p_id_matricula uuid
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
    v_matricula jsonb;
    v_programa jsonb;
    v_turma jsonb;
    v_target_programa_id uuid;
    v_target_area_id uuid;
    v_pergunta_ids uuid[];
    v_blocos jsonb;
    v_perguntas jsonb;
    v_respostas jsonb;
BEGIN
    SELECT
        m.id_usuario,
        m.id_entidade,
        m.id_programa,
        prog.id_area,
        jsonb_build_object(
            'id', m.id,
            'criado_em', m.criado_em,
            'status', m.status,
            'usuario', jsonb_build_object(
                'nome_completo', ue.nome_completo,
                'email', ue.email
            )
        ),
        jsonb_build_object(
            'id', prog.id,
            'descricao', prog.descricao,
            'area', CASE
                WHEN area.id IS NULL THEN NULL
                ELSE jsonb_build_object(
                    'id', area.id,
                    'nome_area', area.nome_area
                )
            END
        )
    INTO
        v_id_usuario,
        v_id_entidade,
        v_programa_id,
        v_area_id,
        v_matricula,
        v_programa
    FROM public.aca_matricula m
    JOIN public.aca_programa prog ON prog.id = m.id_programa
    LEFT JOIN public.aca_area area ON area.id = prog.id_area
    JOIN public.user_expandido ue ON ue.id = m.id_usuario
    WHERE m.id = p_id_matricula;

    IF v_matricula IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Matrícula não encontrada'
        );
    END IF;

    SELECT jsonb_build_object(
        'id_turma', ciclo.id,
        'nome_turma', ciclo.descricao,
        'ano_semestre', ciclo.ano_semestre
    )
    INTO v_turma
    FROM public.aca_ciclo_programa ciclo_programa
    JOIN public.aca_ciclo ciclo ON ciclo.id = ciclo_programa.id_ciclo
    WHERE ciclo_programa.id_programa = v_programa_id
      AND ciclo_programa.id_entidade = v_id_entidade
    ORDER BY ciclo.data_ini ASC
    LIMIT 1;

    v_target_programa_id := v_programa_id;
    v_target_area_id := v_area_id;

    IF NOT EXISTS (
        SELECT 1
        FROM public.aca_form_config fc
        WHERE fc.id_entidade = v_id_entidade
          AND fc.programa_id = v_target_programa_id
          AND fc.tipo_proc::text = 'matricula'
          AND fc.tipo_cand::text = 'estudante'
    ) THEN
        v_target_programa_id := NULL;
    END IF;

    SELECT COALESCE(
        array_agg(fc.pergunta_id ORDER BY fc.bloco_ordem, fc.pergunta_ordem),
        ARRAY[]::uuid[]
    )
    INTO v_pergunta_ids
    FROM public.aca_form_config fc
    JOIN public.cmct_pergunta_form pergunta ON pergunta.id = fc.pergunta_id
    WHERE fc.id_entidade = v_id_entidade
      AND fc.tipo_proc::text = 'matricula'
      AND fc.tipo_cand::text = 'estudante'
      AND (
          (v_target_programa_id IS NOT NULL AND fc.programa_id = v_target_programa_id)
          OR (
              v_target_programa_id IS NULL
              AND v_target_area_id IS NOT NULL
              AND fc.area_id = v_target_area_id
          )
      );

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'bloco', blocos.bloco_nome,
                'ordem', blocos.bloco_ordem,
                'perguntas', blocos.perguntas
            )
            ORDER BY blocos.bloco_ordem
        ),
        '[]'::jsonb
    )
    INTO v_blocos
    FROM (
        SELECT
            fc.bloco_nome,
            fc.bloco_ordem,
            jsonb_agg(
                jsonb_build_object(
                    'config_id', fc.id,
                    'pergunta_id', pergunta.id,
                    'nome_interno', pergunta.nome_interno,
                    'label', pergunta.label,
                    'placeholder', pergunta.placeholder,
                    'tipo_pergunta', pergunta.tipo_pergunta,
                    'opcoes', pergunta.opcoes,
                    'largura', fc.largura,
                    'altura', fc.altura,
                    'obrigatorio', fc.obrigatorio,
                    'pergunta_ordem', fc.pergunta_ordem,
                    'depende_de_pergunta_id', fc.depende_de_pergunta_id,
                    'resposta_esperada', fc.resposta_esperada
                )
                ORDER BY fc.pergunta_ordem ASC
            ) AS perguntas
        FROM public.aca_form_config fc
        JOIN public.cmct_pergunta_form pergunta ON pergunta.id = fc.pergunta_id
        WHERE fc.id_entidade = v_id_entidade
          AND fc.tipo_proc::text = 'matricula'
          AND fc.tipo_cand::text = 'estudante'
          AND (
              (v_target_programa_id IS NOT NULL AND fc.programa_id = v_target_programa_id)
              OR (
                  v_target_programa_id IS NULL
                  AND v_target_area_id IS NOT NULL
                  AND fc.area_id = v_target_area_id
              )
          )
        GROUP BY fc.bloco_nome, fc.bloco_ordem
    ) blocos;

    SELECT COALESCE(
        jsonb_agg(perguntas.pergunta ORDER BY perguntas.bloco_ordem, perguntas.pergunta_ordem),
        '[]'::jsonb
    )
    INTO v_perguntas
    FROM (
        SELECT
            fc.bloco_ordem,
            fc.pergunta_ordem,
            jsonb_build_object(
                'config_id', fc.id,
                'pergunta_id', pergunta.id,
                'nome_interno', pergunta.nome_interno,
                'label', pergunta.label,
                'placeholder', pergunta.placeholder,
                'tipo_pergunta', pergunta.tipo_pergunta,
                'opcoes', pergunta.opcoes,
                'largura', fc.largura,
                'altura', fc.altura,
                'obrigatorio', fc.obrigatorio,
                'pergunta_ordem', fc.pergunta_ordem,
                'depende_de_pergunta_id', fc.depende_de_pergunta_id,
                'resposta_esperada', fc.resposta_esperada
            ) AS pergunta
        FROM public.aca_form_config fc
        JOIN public.cmct_pergunta_form pergunta ON pergunta.id = fc.pergunta_id
        WHERE fc.id_entidade = v_id_entidade
          AND fc.tipo_proc::text = 'matricula'
          AND fc.tipo_cand::text = 'estudante'
          AND (
              (v_target_programa_id IS NOT NULL AND fc.programa_id = v_target_programa_id)
              OR (
                  v_target_programa_id IS NULL
                  AND v_target_area_id IS NOT NULL
                  AND fc.area_id = v_target_area_id
              )
          )
    ) perguntas;

    SELECT COALESCE(
        jsonb_object_agg(
            resposta.id_pergunta,
            jsonb_build_object(
                'resposta', resposta.resposta,
                'id_arquivo', resposta.id_arquivo,
                'modificado_em', resposta.modificado_em
            )
        ),
        '{}'::jsonb
    )
    INTO v_respostas
    FROM public.aca_resposta_form resposta
    WHERE resposta.id_entidade = v_id_entidade
      AND resposta.id_user_expandido = v_id_usuario
      AND resposta.id_pergunta = ANY(v_pergunta_ids);

    RETURN jsonb_build_object(
        'success', true,
        'matricula', v_matricula || jsonb_build_object('turma', v_turma),
        'programa', v_programa,
        'blocos', v_blocos,
        'perguntas', v_perguntas,
        'respostas', v_respostas
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_get_matricula_detalhes_admin(uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_matricula_detalhes_admin(uuid)
    TO authenticated;

COMMENT ON FUNCTION public.aca_get_matricula_detalhes_admin(uuid) IS
    'Detalhes autenticados da matrícula para gestão; INVOKER, RLS e identidade em user_expandido.id.';
