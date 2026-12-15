-- ============================================================================
-- Gestão de Faltas do aluno — leitura ponderada e criação de solicitações
--
-- A leitura usa aca_diario como fonte do status e aca_calendario como fonte
-- da carga horária de cada dia. A carga horária total do ciclo é o
-- denominador; somente F compõe a falta computada. J e A permanecem visíveis,
-- mas não aumentam o percentual de faltas.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.aca_get_gestao_faltas_aluno(
    p_id_entidade UUID,
    p_ano_semestre TEXT DEFAULT NULL,
    p_id_ciclo UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_actor_id UUID;
    v_selected_cycle UUID;
    v_contextos JSONB;
    v_matriculas JSONB;
    v_solicitacoes JSONB;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Usuário não autenticado.');
    END IF;

    SELECT ue.id
    INTO v_actor_id
    FROM public.user_expandido ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;

    IF v_actor_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Identidade do aluno não encontrada.');
    END IF;

    IF p_id_entidade IS NULL OR NOT EXISTS (
        SELECT 1
        FROM public.user_entidade_user ueu
        WHERE ueu.id_entidade = p_id_entidade
          AND ueu.id_user = v_actor_id
    ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Aluno não pertence à entidade informada.');
    END IF;

    SELECT c.id
    INTO v_selected_cycle
    FROM public.aca_matricula m
    JOIN public.aca_ciclo_programa cp
      ON cp.id_programa = m.id_programa
     AND cp.id_entidade = p_id_entidade
    JOIN public.aca_ciclo c
      ON c.id = cp.id_ciclo
     AND c.id_entidade = p_id_entidade
    WHERE m.id_entidade = p_id_entidade
      AND m.id_usuario = v_actor_id
      AND (NULLIF(BTRIM(p_ano_semestre), '') IS NULL OR c.ano_semestre = BTRIM(p_ano_semestre))
      AND (p_id_ciclo IS NULL OR c.id = p_id_ciclo)
    ORDER BY c.data_ini DESC NULLS LAST, c.id
    LIMIT 1;

    IF p_id_ciclo IS NOT NULL AND v_selected_cycle IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Ciclo não encontrado nas matrículas do aluno.');
    END IF;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_ciclo', x.id_ciclo,
                'descricao', x.descricao,
                'ano_semestre', x.ano_semestre,
                'data_inicio', x.data_inicio,
                'data_fim', x.data_fim,
                'quantidade_periodos', x.quantidade_periodos,
                'quantidade_matriculas', x.quantidade_matriculas
            )
            ORDER BY x.data_inicio DESC NULLS LAST, x.id_ciclo
        ),
        '[]'::jsonb
    )
    INTO v_contextos
    FROM (
        SELECT
            c.id AS id_ciclo,
            c.descricao,
            c.ano_semestre,
            c.data_ini AS data_inicio,
            c.data_fim,
            c.quantidade_periodos,
            COUNT(DISTINCT m.id)::INTEGER AS quantidade_matriculas
        FROM public.aca_matricula m
        JOIN public.aca_ciclo_programa cp
          ON cp.id_programa = m.id_programa
         AND cp.id_entidade = p_id_entidade
        JOIN public.aca_ciclo c
          ON c.id = cp.id_ciclo
         AND c.id_entidade = p_id_entidade
        WHERE m.id_entidade = p_id_entidade
          AND m.id_usuario = v_actor_id
          AND (NULLIF(BTRIM(p_ano_semestre), '') IS NULL OR c.ano_semestre = BTRIM(p_ano_semestre))
        GROUP BY c.id, c.descricao, c.ano_semestre, c.data_ini, c.data_fim, c.quantidade_periodos
    ) x;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_matricula', b.id_matricula,
                'id_programa', b.id_programa,
                'programa', b.programa,
                'status_matricula', b.status_matricula,
                'resumo', jsonb_build_object(
                    'carga_total_minutos', b.carga_total_minutos,
                    'minutos_faltados', COALESCE(pd.minutos_faltados, 0),
                    'horas_faltadas', ROUND(COALESCE(pd.minutos_faltados, 0) / 60.0, 2),
                    'percentual_faltas', COALESCE(ROUND(
                        LEAST(COALESCE(pd.minutos_faltados, 0) / NULLIF(b.carga_total_minutos, 0), 1) * 100,
                        2
                    ), 0),
                    'percentual_presenca', COALESCE(ROUND(
                        GREATEST(1 - LEAST(COALESCE(pd.minutos_faltados, 0) / NULLIF(b.carga_total_minutos, 0), 1), 0) * 100,
                        2
                    ), 100),
                    'presencas', COALESCE(pd.presencas, 0),
                    'faltas', COALESCE(pd.faltas, 0),
                    'justificadas', COALESCE(pd.justificadas, 0),
                    'abonadas', COALESCE(pd.abonadas, 0),
                    'aguardando', COALESCE(pd.aguardando, 0)
                ),
                'registros', COALESCE(pd.registros, '[]'::jsonb)
            )
            ORDER BY lower(COALESCE(b.programa, '')), b.id_matricula
        ),
        '[]'::jsonb
    )
    INTO v_matriculas
    FROM (
        SELECT DISTINCT
            m.id AS id_matricula,
            m.id_programa,
            COALESCE(pr.descricao, 'Programa não informado') AS programa,
            m.status AS status_matricula,
            COALESCE(
                NULLIF(modulo.carga_horaria, 0),
                (
                    SELECT COALESCE(SUM(EXTRACT(EPOCH FROM (cal.dt_hora_fim - cal.dt_hora_ini)) / 60), 0)
                    FROM public.aca_calendario cal
                    WHERE cal.id_entidade = p_id_entidade
                      AND cal.id_ciclo = v_selected_cycle
                      AND COALESCE(cal.status, 'agendada') <> 'cancelada'
                )
            )::NUMERIC AS carga_total_minutos
        FROM public.aca_matricula m
        JOIN public.aca_ciclo_programa cp
          ON cp.id_programa = m.id_programa
         AND cp.id_ciclo = v_selected_cycle
         AND cp.id_entidade = p_id_entidade
        LEFT JOIN public.aca_programa pr ON pr.id = m.id_programa
        LEFT JOIN public.aca_ciclo c ON c.id = v_selected_cycle
        LEFT JOIN public.aca_modulo modulo ON modulo.id = c.id_modulo
        WHERE m.id_entidade = p_id_entidade
          AND m.id_usuario = v_actor_id
    ) b
    LEFT JOIN LATERAL (
        WITH dias_calendario AS (
            SELECT
                (cal.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::DATE AS data_aula,
                SUM(EXTRACT(EPOCH FROM (cal.dt_hora_fim - cal.dt_hora_ini)) / 60)::NUMERIC AS duracao_dia
            FROM public.aca_calendario cal
            WHERE cal.id_entidade = p_id_entidade
              AND cal.id_ciclo = v_selected_cycle
              AND COALESCE(cal.status, 'agendada') <> 'cancelada'
            GROUP BY (cal.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::DATE
        ),
        dias_diario AS (
            SELECT DISTINCT d.data_aula, 0::NUMERIC AS duracao_dia
            FROM public.aca_diario d
            WHERE d.id_entidade = p_id_entidade
              AND d.id_ciclo = v_selected_cycle
              AND d.id_matricula = b.id_matricula
              AND NOT EXISTS (
                  SELECT 1 FROM dias_calendario dc WHERE dc.data_aula = d.data_aula
              )
        ),
        dias AS (
            SELECT data_aula, duracao_dia FROM dias_calendario
            UNION ALL
            SELECT data_aula, duracao_dia FROM dias_diario
        ),
        expandido AS (
            SELECT
                b.id_matricula,
                b.carga_total_minutos,
                c.quantidade_periodos,
                dias.data_aula,
                dias.duracao_dia,
                gs.periodo::SMALLINT AS periodo,
                d.id AS id_diario,
                COALESCE(d.status, 'AGUARDANDO') AS status,
                d.observacao,
                rel.solicitacao
            FROM dias
            CROSS JOIN LATERAL generate_series(
                1,
                (SELECT COALESCE(c2.quantidade_periodos, 1) FROM public.aca_ciclo c2 WHERE c2.id = v_selected_cycle)
            ) gs(periodo)
            JOIN public.aca_ciclo c ON c.id = v_selected_cycle
            LEFT JOIN public.aca_diario d
              ON d.id_entidade = p_id_entidade
             AND d.id_ciclo = v_selected_cycle
             AND d.id_matricula = b.id_matricula
             AND d.data_aula = dias.data_aula
             AND d.periodo = gs.periodo::SMALLINT
            LEFT JOIN LATERAL (
                SELECT jsonb_build_object(
                    'id', ja.id,
                    'tipo', ja.tipo,
                    'status', ja.status,
                    'motivo', ja.motivo,
                    'observacao_admin', ja.observacao_admin,
                    'decisao', jad.decisao
                ) AS solicitacao
                FROM public.aca_justificativa_atestado_diario jad
                JOIN public.aca_justificativa_atestado ja ON ja.id = jad.id_justificativa
                WHERE jad.id_diario = d.id
                  AND ja.id_aluno = v_actor_id
                ORDER BY ja.criado_em DESC, ja.id DESC
                LIMIT 1
            ) rel ON true
        ),
        por_dia AS (
            SELECT
                e.data_aula,
                MAX(e.duracao_dia) AS duracao_dia,
                ROUND(SUM(CASE WHEN e.status = 'F' THEN e.duracao_dia / NULLIF(e.quantidade_periodos, 0) ELSE 0 END), 2) AS minutos_faltados,
                jsonb_agg(
                    jsonb_build_object(
                        'periodo', e.periodo,
                        'id_diario', e.id_diario,
                        'status', e.status,
                        'observacao', e.observacao,
                        'carga_horaria_minutos', ROUND(e.duracao_dia / NULLIF(e.quantidade_periodos, 0), 2),
                        'solicitacao', e.solicitacao
                    ) ORDER BY e.periodo
                ) AS periodos
            FROM expandido e
            GROUP BY e.data_aula
        ),
        resumo AS (
            SELECT
                e.id_matricula,
                ROUND(SUM(CASE WHEN e.status = 'F' THEN e.duracao_dia / NULLIF(e.quantidade_periodos, 0) ELSE 0 END), 2) AS minutos_faltados,
                COUNT(*) FILTER (WHERE e.status = 'P')::INTEGER AS presencas,
                COUNT(*) FILTER (WHERE e.status = 'F')::INTEGER AS faltas,
                COUNT(*) FILTER (WHERE e.status = 'J')::INTEGER AS justificadas,
                COUNT(*) FILTER (WHERE e.status = 'A')::INTEGER AS abonadas,
                COUNT(*) FILTER (WHERE e.status = 'AGUARDANDO')::INTEGER AS aguardando
            FROM expandido e
            GROUP BY e.id_matricula
        )
        SELECT
            r.minutos_faltados,
            r.presencas,
            r.faltas,
            r.justificadas,
            r.abonadas,
            r.aguardando,
            (
                SELECT jsonb_agg(
                    jsonb_build_object(
                        'data_aula', pd.data_aula,
                        'carga_horaria_dia_minutos', ROUND(pd.duracao_dia, 2),
                        'minutos_faltados', pd.minutos_faltados,
                        'periodos', pd.periodos
                    ) ORDER BY pd.data_aula
                )
                FROM por_dia pd
            ) AS registros
        FROM resumo r
    ) pd ON true;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id', ja.id,
                'tipo', ja.tipo,
                'modalidade_atestado', ja.modalidade_atestado,
                'inicio_em', ja.inicio_em,
                'fim_em', ja.fim_em,
                'motivo', ja.motivo,
                'status', ja.status,
                'observacao_admin', ja.observacao_admin,
                'criado_em', ja.criado_em,
                'analisado_em', ja.analisado_em,
                'total_diario', (
                    SELECT COUNT(*)::INTEGER
                    FROM public.aca_justificativa_atestado_diario jad
                    WHERE jad.id_justificativa = ja.id
                ),
                'arquivos', COALESCE((
                    SELECT jsonb_agg(
                        jsonb_build_object(
                            'id', af.id,
                            'id_arquivo', af.id_arquivo,
                            'tipo_arquivo', af.tipo_arquivo,
                            'nome_original', ga.nome_original,
                            'mimetype', ga.mimetype
                        ) ORDER BY af.criado_em DESC
                    )
                    FROM public.aca_justificativa_atestado_arquivo af
                    JOIN public.global_arquivos ga ON ga.id = af.id_arquivo
                    WHERE af.id_justificativa = ja.id
                ), '[]'::jsonb)
            ) ORDER BY ja.criado_em DESC, ja.id DESC
        ),
        '[]'::jsonb
    )
    INTO v_solicitacoes
    FROM public.aca_justificativa_atestado ja
    WHERE ja.id_entidade = p_id_entidade
      AND ja.id_aluno = v_actor_id;

    RETURN jsonb_build_object(
        'success', true,
        'id_aluno', v_actor_id,
        'contextos', v_contextos,
        'id_ciclo_selecionado', v_selected_cycle,
        'matriculas', v_matriculas,
        'solicitacoes', v_solicitacoes
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.aca_criar_justificativa_atestado_aluno(
    p_id_entidade UUID,
    p_tipo TEXT,
    p_modalidade_atestado TEXT,
    p_inicio_em TIMESTAMPTZ,
    p_fim_em TIMESTAMPTZ,
    p_motivo TEXT,
    p_idempotency_key TEXT DEFAULT NULL,
    p_id_arquivos JSONB DEFAULT '[]'::JSONB
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_actor_id UUID;
    v_id UUID;
    v_vinculos INTEGER := 0;
BEGIN
    SELECT ue.id
    INTO v_actor_id
    FROM public.user_expandido ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;

    IF auth.uid() IS NULL OR v_actor_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Usuário não autenticado.');
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.user_entidade_user ueu
        WHERE ueu.id_entidade = p_id_entidade
          AND ueu.id_user = v_actor_id
    ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Aluno não pertence à entidade informada.');
    END IF;

    IF p_tipo NOT IN ('justificativa', 'atestado') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Tipo de solicitação inválido.');
    END IF;

    IF p_modalidade_atestado NOT IN ('dias', 'horas') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Modalidade inválida.');
    END IF;

    IF p_modalidade_atestado = 'horas' AND p_tipo <> 'atestado' THEN
        RETURN jsonb_build_object('success', false, 'message', 'Somente atestados podem usar a modalidade por horas.');
    END IF;

    IF p_inicio_em IS NULL OR p_fim_em IS NULL OR p_fim_em <= p_inicio_em THEN
        RETURN jsonb_build_object('success', false, 'message', 'O intervalo informado é inválido.');
    END IF;

    IF p_modalidade_atestado = 'horas'
       AND (p_inicio_em AT TIME ZONE 'America/Sao_Paulo')::DATE
           <> (p_fim_em AT TIME ZONE 'America/Sao_Paulo')::DATE THEN
        RETURN jsonb_build_object('success', false, 'message', 'Atestado por horas deve ocorrer em um único dia.');
    END IF;

    IF NULLIF(BTRIM(p_motivo), '') IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Informe o motivo da solicitação.');
    END IF;

    IF jsonb_typeof(COALESCE(p_id_arquivos, '[]'::JSONB)) <> 'array' THEN
        RETURN jsonb_build_object('success', false, 'message', 'A lista de arquivos é inválida.');
    END IF;

    IF p_idempotency_key IS NOT NULL THEN
        SELECT id
        INTO v_id
        FROM public.aca_justificativa_atestado
        WHERE id_entidade = p_id_entidade
          AND id_aluno = v_actor_id
          AND idempotency_key = p_idempotency_key
        LIMIT 1;

        IF v_id IS NOT NULL THEN
            RETURN jsonb_build_object('success', true, 'id', v_id, 'idempotent', true);
        END IF;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements_text(COALESCE(p_id_arquivos, '[]'::JSONB)) f(value)
        WHERE NOT EXISTS (
            SELECT 1
            FROM public.global_arquivos ga
            WHERE ga.id = f.value::UUID
              AND ga.id_entidade = p_id_entidade
              AND (
                  ga.criado_por = v_actor_id
                  OR ga.criado_por = auth.uid()
              )
        )
    ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Um ou mais arquivos não pertencem ao aluno.');
    END IF;

    INSERT INTO public.aca_justificativa_atestado (
        id_entidade,
        id_aluno,
        tipo,
        modalidade_atestado,
        inicio_em,
        fim_em,
        motivo,
        status,
        criado_por,
        modificado_por,
        idempotency_key
    ) VALUES (
        p_id_entidade,
        v_actor_id,
        p_tipo,
        p_modalidade_atestado,
        p_inicio_em,
        p_fim_em,
        BTRIM(p_motivo),
        'aguardando',
        v_actor_id,
        v_actor_id,
        NULLIF(BTRIM(p_idempotency_key), '')
    )
    RETURNING id INTO v_id;

    INSERT INTO public.aca_justificativa_atestado_arquivo (
        id_justificativa,
        id_arquivo,
        tipo_arquivo,
        criado_por,
        modificado_por
    )
    SELECT v_id, f.value::UUID, CASE WHEN p_tipo = 'atestado' THEN 'atestado' ELSE 'comprovante' END, v_actor_id, v_actor_id
    FROM jsonb_array_elements_text(COALESCE(p_id_arquivos, '[]'::JSONB)) f(value);

    INSERT INTO public.aca_justificativa_atestado_diario (
        id_justificativa,
        id_diario,
        decisao,
        criado_por,
        modificado_por
    )
    SELECT DISTINCT
        v_id,
        d.id,
        'pendente',
        v_actor_id,
        v_actor_id
    FROM public.aca_diario d
    JOIN public.aca_matricula m
      ON m.id = d.id_matricula
     AND m.id_entidade = p_id_entidade
     AND m.id_usuario = v_actor_id
    LEFT JOIN public.aca_calendario cal ON cal.id = d.id_calendario
    WHERE d.id_entidade = p_id_entidade
      AND d.status = 'F'
      AND (
          (
              p_modalidade_atestado = 'dias'
              AND d.data_aula >= (p_inicio_em AT TIME ZONE 'America/Sao_Paulo')::DATE
              AND d.data_aula < (p_fim_em AT TIME ZONE 'America/Sao_Paulo')::DATE
          )
          OR (
              p_modalidade_atestado = 'horas'
              AND cal.dt_hora_ini < p_fim_em
              AND cal.dt_hora_fim > p_inicio_em
          )
      )
    ON CONFLICT (id_justificativa, id_diario) DO NOTHING;

    GET DIAGNOSTICS v_vinculos = ROW_COUNT;

    RETURN jsonb_build_object(
        'success', true,
        'id', v_id,
        'vinculos_diario', v_vinculos
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

REVOKE ALL ON FUNCTION public.aca_get_gestao_faltas_aluno(UUID, TEXT, UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_gestao_faltas_aluno(UUID, TEXT, UUID)
    TO authenticated;

REVOKE ALL ON FUNCTION public.aca_criar_justificativa_atestado_aluno(UUID, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TEXT, JSONB)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_criar_justificativa_atestado_aluno(UUID, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TEXT, JSONB)
    TO authenticated;

-- RLS: o aluno acessa somente as próprias solicitações; a equipe acadêmica
-- acessa solicitações da entidade. As tabelas dependentes herdam o escopo
-- pela solicitação pai.
DROP POLICY IF EXISTS aca_justificativa_atestado_select ON public.aca_justificativa_atestado;
CREATE POLICY aca_justificativa_atestado_select
    ON public.aca_justificativa_atestado
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.user_expandido ue
            JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
            WHERE ue.id = aca_justificativa_atestado.id_aluno
              AND ue.id_user = auth.uid()
              AND ueu.id_entidade = aca_justificativa_atestado.id_entidade
        )
        OR (
            auth.jwt() ->> 'papel' IN ('admin', 'aca_admin_plataforma', 'aca_coordenador')
            AND (
                auth.jwt() ->> 'papel' = 'admin'
                OR EXISTS (
                    SELECT 1
                    FROM public.user_expandido ue
                    JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
                    WHERE ue.id_user = auth.uid()
                      AND ueu.id_entidade = aca_justificativa_atestado.id_entidade
                )
            )
        )
    );

DROP POLICY IF EXISTS aca_justificativa_atestado_insert ON public.aca_justificativa_atestado;
CREATE POLICY aca_justificativa_atestado_insert
    ON public.aca_justificativa_atestado
    FOR INSERT TO authenticated
    WITH CHECK (
        criado_por IN (SELECT ue.id FROM public.user_expandido ue WHERE ue.id_user = auth.uid())
        AND modificado_por IN (SELECT ue.id FROM public.user_expandido ue WHERE ue.id_user = auth.uid())
        AND (
            EXISTS (
                SELECT 1
                FROM public.user_expandido ue
                JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
                WHERE ue.id = aca_justificativa_atestado.id_aluno
                  AND ue.id_user = auth.uid()
                  AND ueu.id_entidade = aca_justificativa_atestado.id_entidade
            )
            OR (
                auth.jwt() ->> 'papel' IN ('admin', 'aca_admin_plataforma', 'aca_coordenador')
                AND (
                    auth.jwt() ->> 'papel' = 'admin'
                    OR EXISTS (
                        SELECT 1
                        FROM public.user_expandido ue
                        JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
                        WHERE ue.id_user = auth.uid()
                          AND ueu.id_entidade = aca_justificativa_atestado.id_entidade
                    )
                )
            )
        )
    );

DROP POLICY IF EXISTS aca_justificativa_atestado_update ON public.aca_justificativa_atestado;
CREATE POLICY aca_justificativa_atestado_update
    ON public.aca_justificativa_atestado
    FOR UPDATE TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.user_expandido ue
            JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
            WHERE ue.id = aca_justificativa_atestado.id_aluno
              AND ue.id_user = auth.uid()
              AND ueu.id_entidade = aca_justificativa_atestado.id_entidade
        )
        OR (
            auth.jwt() ->> 'papel' IN ('admin', 'aca_admin_plataforma', 'aca_coordenador')
            AND (
                auth.jwt() ->> 'papel' = 'admin'
                OR EXISTS (
                    SELECT 1
                    FROM public.user_expandido ue
                    JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
                    WHERE ue.id_user = auth.uid()
                      AND ueu.id_entidade = aca_justificativa_atestado.id_entidade
                )
            )
        )
    )
    WITH CHECK (
        modificado_por IN (SELECT ue.id FROM public.user_expandido ue WHERE ue.id_user = auth.uid())
        AND (
            EXISTS (
                SELECT 1
                FROM public.user_expandido ue
                JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
                WHERE ue.id = aca_justificativa_atestado.id_aluno
                  AND ue.id_user = auth.uid()
                  AND ueu.id_entidade = aca_justificativa_atestado.id_entidade
            )
            OR (
                auth.jwt() ->> 'papel' IN ('admin', 'aca_admin_plataforma', 'aca_coordenador')
                AND (
                    auth.jwt() ->> 'papel' = 'admin'
                    OR EXISTS (
                        SELECT 1
                        FROM public.user_expandido ue
                        JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
                        WHERE ue.id_user = auth.uid()
                          AND ueu.id_entidade = aca_justificativa_atestado.id_entidade
                    )
                )
            )
        )
    );

DROP POLICY IF EXISTS aca_justificativa_atestado_arquivo_select ON public.aca_justificativa_atestado_arquivo;
CREATE POLICY aca_justificativa_atestado_arquivo_select
    ON public.aca_justificativa_atestado_arquivo
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.aca_justificativa_atestado ja
            WHERE ja.id = aca_justificativa_atestado_arquivo.id_justificativa
        )
    );

DROP POLICY IF EXISTS aca_justificativa_atestado_arquivo_insert ON public.aca_justificativa_atestado_arquivo;
CREATE POLICY aca_justificativa_atestado_arquivo_insert
    ON public.aca_justificativa_atestado_arquivo
    FOR INSERT TO authenticated
    WITH CHECK (
        criado_por IN (SELECT ue.id FROM public.user_expandido ue WHERE ue.id_user = auth.uid())
        AND modificado_por IN (SELECT ue.id FROM public.user_expandido ue WHERE ue.id_user = auth.uid())
        AND EXISTS (
            SELECT 1
            FROM public.aca_justificativa_atestado ja
            WHERE ja.id = aca_justificativa_atestado_arquivo.id_justificativa
        )
    );

DROP POLICY IF EXISTS aca_justificativa_atestado_diario_select ON public.aca_justificativa_atestado_diario;
CREATE POLICY aca_justificativa_atestado_diario_select
    ON public.aca_justificativa_atestado_diario
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.aca_justificativa_atestado ja
            WHERE ja.id = aca_justificativa_atestado_diario.id_justificativa
        )
    );

DROP POLICY IF EXISTS aca_justificativa_atestado_diario_insert ON public.aca_justificativa_atestado_diario;
CREATE POLICY aca_justificativa_atestado_diario_insert
    ON public.aca_justificativa_atestado_diario
    FOR INSERT TO authenticated
    WITH CHECK (
        criado_por IN (SELECT ue.id FROM public.user_expandido ue WHERE ue.id_user = auth.uid())
        AND modificado_por IN (SELECT ue.id FROM public.user_expandido ue WHERE ue.id_user = auth.uid())
        AND EXISTS (
            SELECT 1
            FROM public.aca_justificativa_atestado ja
            WHERE ja.id = aca_justificativa_atestado_diario.id_justificativa
        )
    );

DROP POLICY IF EXISTS aca_justificativa_atestado_diario_update ON public.aca_justificativa_atestado_diario;
CREATE POLICY aca_justificativa_atestado_diario_update
    ON public.aca_justificativa_atestado_diario
    FOR UPDATE TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.aca_justificativa_atestado ja
            WHERE ja.id = aca_justificativa_atestado_diario.id_justificativa
        )
    )
    WITH CHECK (
        modificado_por IN (SELECT ue.id FROM public.user_expandido ue WHERE ue.id_user = auth.uid())
        AND EXISTS (
            SELECT 1
            FROM public.aca_justificativa_atestado ja
            WHERE ja.id = aca_justificativa_atestado_diario.id_justificativa
        )
    );

-- O portal do aluno precisa ler apenas as aulas dos próprios ciclos/matrículas.
-- As políticas administrativas existentes permanecem intactas; estas regras
-- adicionam o escopo mínimo necessário para a leitura invoker da RPC.
DROP POLICY IF EXISTS aca_diario_select_aluno ON public.aca_diario;
CREATE POLICY aca_diario_select_aluno
    ON public.aca_diario
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.aca_matricula m
            JOIN public.user_expandido ue ON ue.id = m.id_usuario
            JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
            WHERE m.id = aca_diario.id_matricula
              AND m.id_entidade = aca_diario.id_entidade
              AND ue.id_user = auth.uid()
              AND ueu.id_entidade = aca_diario.id_entidade
        )
    );

DROP POLICY IF EXISTS aca_calendario_select_aluno ON public.aca_calendario;
CREATE POLICY aca_calendario_select_aluno
    ON public.aca_calendario
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.aca_matricula m
            JOIN public.aca_ciclo_programa cp
              ON cp.id_programa = m.id_programa
             AND cp.id_ciclo = aca_calendario.id_ciclo
             AND cp.id_entidade = aca_calendario.id_entidade
            JOIN public.user_expandido ue ON ue.id = m.id_usuario
            JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
            WHERE m.id_entidade = aca_calendario.id_entidade
              AND ue.id_user = auth.uid()
              AND ueu.id_entidade = aca_calendario.id_entidade
        )
    );

DROP POLICY IF EXISTS aca_ciclo_select_aluno ON public.aca_ciclo;
CREATE POLICY aca_ciclo_select_aluno
    ON public.aca_ciclo
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.aca_matricula m
            JOIN public.aca_ciclo_programa cp ON cp.id_programa = m.id_programa AND cp.id_ciclo = aca_ciclo.id
            JOIN public.user_expandido ue ON ue.id = m.id_usuario
            JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
            WHERE m.id_entidade = aca_ciclo.id_entidade
              AND cp.id_entidade = aca_ciclo.id_entidade
              AND ue.id_user = auth.uid()
              AND ueu.id_entidade = aca_ciclo.id_entidade
        )
    );

DROP POLICY IF EXISTS aca_ciclo_programa_select_aluno ON public.aca_ciclo_programa;
CREATE POLICY aca_ciclo_programa_select_aluno
    ON public.aca_ciclo_programa
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.aca_matricula m
            JOIN public.user_expandido ue ON ue.id = m.id_usuario
            JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
            WHERE m.id_programa = aca_ciclo_programa.id_programa
              AND m.id_entidade = aca_ciclo_programa.id_entidade
              AND ue.id_user = auth.uid()
              AND ueu.id_entidade = aca_ciclo_programa.id_entidade
        )
    );

DROP POLICY IF EXISTS aca_programa_select_aluno ON public.aca_programa;
CREATE POLICY aca_programa_select_aluno
    ON public.aca_programa
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.aca_matricula m
            JOIN public.user_expandido ue ON ue.id = m.id_usuario
            JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
            WHERE m.id_programa = aca_programa.id
              AND m.id_entidade = aca_programa.id_entidade
              AND ue.id_user = auth.uid()
              AND ueu.id_entidade = aca_programa.id_entidade
        )
    );

DROP POLICY IF EXISTS aca_modulo_select_aluno ON public.aca_modulo;
CREATE POLICY aca_modulo_select_aluno
    ON public.aca_modulo
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.aca_matricula m
            JOIN public.aca_ciclo_programa cp ON cp.id_programa = m.id_programa
            JOIN public.aca_ciclo c ON c.id = cp.id_ciclo AND c.id_modulo = aca_modulo.id
            JOIN public.user_expandido ue ON ue.id = m.id_usuario
            JOIN public.user_entidade_user ueu ON ueu.id_user = ue.id
            WHERE m.id_entidade = aca_modulo.id_entidade
              AND cp.id_entidade = aca_modulo.id_entidade
              AND c.id_entidade = aca_modulo.id_entidade
              AND ue.id_user = auth.uid()
              AND ueu.id_entidade = aca_modulo.id_entidade
        )
    );
