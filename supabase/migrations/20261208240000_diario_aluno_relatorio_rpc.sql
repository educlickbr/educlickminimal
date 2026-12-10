-- Relatório administrativo de frequência de uma matrícula no ciclo.
-- A leitura mantém a mesma regra do Portal do Aluno: somente F compõe a
-- falta computada; J/A permanecem visíveis no histórico.
CREATE OR REPLACE FUNCTION public.aca_get_diario_aluno_relatorio(
    p_id_entidade UUID,
    p_id_ciclo UUID,
    p_id_matricula UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_actor_id UUID;
    v_papel TEXT := COALESCE(auth.jwt() ->> 'papel', '');
    v_qtd_periodos SMALLINT;
    v_ciclo_descricao TEXT;
    v_ano_semestre TEXT;
    v_aluno_id UUID;
    v_nome_aluno TEXT;
    v_email_aluno TEXT;
    v_programa TEXT;
    v_result JSONB;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Usuário não autenticado.');
    END IF;

    IF v_papel NOT IN ('admin', 'aca_admin_plataforma', 'aca_coordenador', 'aca_docente') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Sem permissão para consultar o relatório de frequência.');
    END IF;

    SELECT ue.id
    INTO v_actor_id
    FROM public.user_expandido ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;

    IF v_actor_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Identidade user_expandido não encontrada.');
    END IF;

    IF v_papel <> 'admin' AND NOT EXISTS (
        SELECT 1
        FROM public.user_entidade_user ueu
        WHERE ueu.id_entidade = p_id_entidade
          AND ueu.id_user = v_actor_id
    ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Usuário não pertence à entidade informada.');
    END IF;

    SELECT c.quantidade_periodos, c.descricao, c.ano_semestre
    INTO v_qtd_periodos, v_ciclo_descricao, v_ano_semestre
    FROM public.aca_ciclo c
    WHERE c.id = p_id_ciclo
      AND c.id_entidade = p_id_entidade;

    IF v_qtd_periodos IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Ciclo não encontrado para a entidade.');
    END IF;

    IF v_papel = 'aca_docente'
       AND NOT EXISTS (
           SELECT 1
           FROM public.aca_docente d
           JOIN public.aca_docente_modulo_componente_ciclo a ON a.id_docente = d.id
           WHERE d.id_entidade = p_id_entidade
             AND d.id_user_expandido = v_actor_id
             AND d.ativo IS TRUE
             AND a.id_ciclo = p_id_ciclo
       ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Docente não atribuído a este ciclo.');
    END IF;

    SELECT
        m.id_usuario,
        COALESCE(ue.nome_completo, ue.email, 'Aluno sem nome'),
        ue.email,
        COALESCE(pr.descricao, 'Programa não informado')
    INTO v_aluno_id, v_nome_aluno, v_email_aluno, v_programa
    FROM public.aca_matricula m
    JOIN public.aca_ciclo_programa cp
      ON cp.id_programa = m.id_programa
     AND cp.id_ciclo = p_id_ciclo
     AND cp.id_entidade = p_id_entidade
    JOIN public.user_expandido ue ON ue.id = m.id_usuario
    LEFT JOIN public.aca_programa pr ON pr.id = m.id_programa
    WHERE m.id = p_id_matricula
      AND m.id_entidade = p_id_entidade;

    IF v_aluno_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Matrícula não pertence ao ciclo informado.');
    END IF;

    WITH dias_calendario AS (
        SELECT
            (cal.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::DATE AS data_aula,
            SUM(EXTRACT(EPOCH FROM (cal.dt_hora_fim - cal.dt_hora_ini)) / 60)::NUMERIC AS duracao_dia
        FROM public.aca_calendario cal
        WHERE cal.id_entidade = p_id_entidade
          AND cal.id_ciclo = p_id_ciclo
          AND COALESCE(cal.status, 'agendada') <> 'cancelada'
        GROUP BY (cal.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::DATE
    ),
    dias_diario AS (
        SELECT DISTINCT d.data_aula, 0::NUMERIC AS duracao_dia
        FROM public.aca_diario d
        WHERE d.id_entidade = p_id_entidade
          AND d.id_ciclo = p_id_ciclo
          AND d.id_matricula = p_id_matricula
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
            dias.data_aula,
            dias.duracao_dia,
            gs.periodo::SMALLINT AS periodo,
            d.id AS id_diario,
            COALESCE(d.status, 'AGUARDANDO') AS status,
            d.observacao
        FROM dias
        CROSS JOIN LATERAL generate_series(1, v_qtd_periodos) gs(periodo)
        LEFT JOIN public.aca_diario d
          ON d.id_entidade = p_id_entidade
         AND d.id_ciclo = p_id_ciclo
         AND d.id_matricula = p_id_matricula
         AND d.data_aula = dias.data_aula
         AND d.periodo = gs.periodo::SMALLINT
    ),
    por_dia AS (
        SELECT
            e.data_aula,
            MAX(e.duracao_dia) AS duracao_dia,
            ROUND(SUM(CASE WHEN e.status = 'F' THEN e.duracao_dia / NULLIF(v_qtd_periodos, 0) ELSE 0 END), 2) AS minutos_faltados,
            jsonb_agg(
                jsonb_build_object(
                    'periodo', e.periodo,
                    'id_diario', e.id_diario,
                    'status', e.status,
                    'observacao', e.observacao,
                    'carga_horaria_minutos', ROUND(e.duracao_dia / NULLIF(v_qtd_periodos, 0), 2)
                ) ORDER BY e.periodo
            ) AS periodos
        FROM expandido e
        GROUP BY e.data_aula
    ),
    resumo AS (
        SELECT
            COUNT(*) FILTER (WHERE e.status = 'P')::INTEGER AS presencas,
            COUNT(*) FILTER (WHERE e.status = 'F')::INTEGER AS faltas,
            COUNT(*) FILTER (WHERE e.status = 'J')::INTEGER AS justificadas,
            COUNT(*) FILTER (WHERE e.status = 'A')::INTEGER AS abonadas,
            COUNT(*) FILTER (WHERE e.status = 'AGUARDANDO')::INTEGER AS aguardando,
            ROUND(COALESCE(SUM(CASE WHEN e.status = 'F' THEN e.duracao_dia / NULLIF(v_qtd_periodos, 0) ELSE 0 END), 0), 2) AS minutos_faltados
        FROM expandido e
    ),
    carga AS (
        SELECT COALESCE(
            NULLIF(modulo.carga_horaria, 0),
            (
                SELECT COALESCE(SUM(EXTRACT(EPOCH FROM (cal.dt_hora_fim - cal.dt_hora_ini)) / 60), 0)
                FROM public.aca_calendario cal
                WHERE cal.id_entidade = p_id_entidade
                  AND cal.id_ciclo = p_id_ciclo
                  AND COALESCE(cal.status, 'agendada') <> 'cancelada'
            )
        )::NUMERIC AS carga_total_minutos
        FROM public.aca_ciclo c
        LEFT JOIN public.aca_modulo modulo ON modulo.id = c.id_modulo
        WHERE c.id = p_id_ciclo
    )
    SELECT jsonb_build_object(
        'success', true,
        'aluno', jsonb_build_object(
            'id', v_aluno_id,
            'nome', v_nome_aluno,
            'email', v_email_aluno,
            'programa', v_programa,
            'id_matricula', p_id_matricula
        ),
        'ciclo', jsonb_build_object(
            'id', p_id_ciclo,
            'descricao', v_ciclo_descricao,
            'ano_semestre', v_ano_semestre,
            'quantidade_periodos', v_qtd_periodos
        ),
        'resumo', jsonb_build_object(
            'carga_total_minutos', carga.carga_total_minutos,
            'minutos_faltados', resumo.minutos_faltados,
            'horas_faltadas', ROUND(resumo.minutos_faltados / 60.0, 2),
            'percentual_faltas', COALESCE(ROUND(LEAST(resumo.minutos_faltados / NULLIF(carga.carga_total_minutos, 0), 1) * 100, 2), 0),
            'percentual_presenca', COALESCE(ROUND(GREATEST(1 - LEAST(resumo.minutos_faltados / NULLIF(carga.carga_total_minutos, 0), 1), 0) * 100, 2), 100),
            'presencas', resumo.presencas,
            'faltas', resumo.faltas,
            'justificadas', resumo.justificadas,
            'abonadas', resumo.abonadas,
            'aguardando', resumo.aguardando
        ),
        'registros', COALESCE((
            SELECT jsonb_agg(
                jsonb_build_object(
                    'data_aula', pd.data_aula,
                    'carga_horaria_dia_minutos', ROUND(pd.duracao_dia, 2),
                    'minutos_faltados', pd.minutos_faltados,
                    'periodos', pd.periodos
                ) ORDER BY pd.data_aula
            )
            FROM por_dia pd
        ), '[]'::JSONB)
    )
    INTO v_result
    FROM resumo, carga;

    RETURN COALESCE(v_result, jsonb_build_object('success', false, 'message', 'Não foi possível montar o relatório.'));
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

REVOKE ALL ON FUNCTION public.aca_get_diario_aluno_relatorio(UUID, UUID, UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_diario_aluno_relatorio(UUID, UUID, UUID)
    TO authenticated;

COMMENT ON FUNCTION public.aca_get_diario_aluno_relatorio(UUID, UUID, UUID)
    IS 'Relatório administrativo de frequência por matrícula e ciclo; somente F compõe a falta computada.';
