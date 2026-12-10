-- ============================================================
-- Fixture de frequência dos Cursos Livres
-- Data: 2026-12-10
--
-- Preenche o Diário dos dois ciclos de Cinema para os 20 alunos
-- matriculados no programa. A distribuição é determinística para
-- a migration ser idempotente e reproduzível:
--   • Marina Alencar e Caio Veríssimo: abaixo de 75% de presença;
--   • demais alunos: acima de 75% de presença;
--   • todos os encontros possuem P ou F.
--
-- O ator é o user_expandido administrativo da fixture. A chave
-- única do diário permite reexecutar o seed sem duplicar registros.
-- ============================================================

DO $$
DECLARE
    v_id_entidade UUID := '00ca60ea-6667-482d-8a96-09b877707b08'::uuid;
    v_id_programa_cinema UUID := 'd1000000-0000-4000-8000-000000000001'::uuid;
    v_id_actor UUID := 'fd6dbef4-211f-42dc-aba3-3bcc57e3363e'::uuid;
    v_total_matriculas INTEGER;
    v_total_aulas INTEGER;
BEGIN
    SELECT COUNT(*)
    INTO v_total_matriculas
    FROM public.aca_matricula
    WHERE id_entidade = v_id_entidade
      AND id_programa = v_id_programa_cinema
      AND status = 'ativa';

    IF v_total_matriculas = 0 THEN
        RAISE EXCEPTION 'Nenhuma matrícula ativa encontrada para o programa de Cinema.';
    END IF;

    SELECT COUNT(*)
    INTO v_total_aulas
    FROM public.aca_calendario cal
    WHERE cal.id_entidade = v_id_entidade
      AND cal.id_ciclo IN (
          'd4000000-0000-4000-8000-000000000001'::uuid,
          'd4000000-0000-4000-8000-000000000002'::uuid
      )
      AND COALESCE(cal.status, 'agendada') <> 'cancelada';

    IF v_total_aulas = 0 THEN
        RAISE EXCEPTION 'Nenhuma aula de Cinema encontrada para o seed do diário.';
    END IF;

    WITH aulas AS (
        SELECT
            c.id AS id_ciclo,
            cal.id AS id_calendario,
            (cal.dt_hora_ini AT TIME ZONE 'America/Sao_Paulo')::date AS data_aula,
            ROW_NUMBER() OVER (
                PARTITION BY c.id
                ORDER BY cal.dt_hora_ini, cal.id
            )::INTEGER - 1 AS aula_idx,
            COALESCE(c.quantidade_periodos, 1)::INTEGER AS quantidade_periodos
        FROM public.aca_ciclo c
        JOIN public.aca_calendario cal ON cal.id_ciclo = c.id
        WHERE c.id_entidade = v_id_entidade
          AND c.id IN (
              'd4000000-0000-4000-8000-000000000001'::uuid,
              'd4000000-0000-4000-8000-000000000002'::uuid
          )
          AND cal.id_entidade = v_id_entidade
          AND COALESCE(cal.status, 'agendada') <> 'cancelada'
    ),
    alunos AS (
        SELECT
            m.id AS id_matricula,
            ROW_NUMBER() OVER (ORDER BY m.criado_em, m.id)::INTEGER - 1 AS aluno_idx
        FROM public.aca_matricula m
        WHERE m.id_entidade = v_id_entidade
          AND m.id_programa = v_id_programa_cinema
          AND m.status = 'ativa'
    )
    INSERT INTO public.aca_diario (
        id_entidade,
        id_ciclo,
        id_matricula,
        id_calendario,
        data_aula,
        periodo,
        status,
        criado_por,
        modificado_por,
        observacao
    )
    SELECT
        v_id_entidade,
        aulas.id_ciclo,
        alunos.id_matricula,
        aulas.id_calendario,
        aulas.data_aula,
        periodos.periodo::smallint,
        CASE
            -- Marina e Caio: aproximadamente 70% de faltas.
            WHEN alunos.aluno_idx < 2 THEN
                CASE
                    WHEN MOD(aulas.aula_idx + alunos.aluno_idx + periodos.periodo, 10) < 7
                        THEN 'F'
                    ELSE 'P'
                END
            -- Demais alunos: entre 15% e 25% de faltas, mantendo presença >= 75%.
            ELSE
                CASE
                    WHEN MOD(
                        (aulas.aula_idx * 17)
                        + (alunos.aluno_idx * 13)
                        + periodos.periodo,
                        20
                    ) < 3
                        THEN 'F'
                    ELSE 'P'
                END
        END::varchar,
        v_id_actor,
        v_id_actor,
        NULL
    FROM aulas
    CROSS JOIN alunos
    CROSS JOIN LATERAL generate_series(1, aulas.quantidade_periodos) AS periodos(periodo)
    ON CONFLICT (id_ciclo, id_matricula, data_aula, periodo)
    DO UPDATE SET
        id_calendario = EXCLUDED.id_calendario,
        status = EXCLUDED.status,
        modificado_por = EXCLUDED.modificado_por,
        modificado_em = now(),
        observacao = NULL;
END;
$$;

