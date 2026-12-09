-- ============================================================================
-- Diário de Classe — observação administrativa do lançamento
--
-- Esta observação pertence ao registro de frequência do admin/docente. Ela não
-- representa a futura justificativa/atestado enviado pelo estudante.
-- ============================================================================

ALTER TABLE public.aca_diario
    ADD COLUMN IF NOT EXISTS observacao TEXT NULL;

ALTER TABLE public.aca_diario
    DROP CONSTRAINT IF EXISTS aca_diario_observacao_status_check;

ALTER TABLE public.aca_diario
    ADD CONSTRAINT aca_diario_observacao_status_check
    CHECK (
        (status IN ('J', 'A') AND observacao IS NOT NULL AND length(btrim(observacao)) > 0)
        OR (status IN ('P', 'F') AND observacao IS NULL)
    );

COMMENT ON COLUMN public.aca_diario.observacao IS
    'Observação administrativa do lançamento. Obrigatória para J/A e nula para P/F.';

-- ---------------------------------------------------------------------------
-- Leitura da pauta com observação por período
-- ---------------------------------------------------------------------------
-- Mantém a validação/autorização da RPC original e enriquece somente o JSON
-- dos períodos com a coluna nova.
ALTER FUNCTION public.aca_get_diario_ciclo_data(uuid, uuid, date, uuid, uuid, text)
    RENAME TO aca_get_diario_ciclo_data_base;

CREATE OR REPLACE FUNCTION public.aca_get_diario_ciclo_data(
    p_id_entidade uuid,
    p_id_ciclo uuid,
    p_data_aula date,
    p_id_programa uuid DEFAULT NULL,
    p_id_estudante uuid DEFAULT NULL,
    p_busca text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_base jsonb;
    v_itens jsonb;
BEGIN
    v_base := public.aca_get_diario_ciclo_data_base(
        p_id_entidade,
        p_id_ciclo,
        p_data_aula,
        p_id_programa,
        p_id_estudante,
        p_busca
    );

    IF COALESCE(v_base ->> 'success', 'false') <> 'true'
       OR COALESCE(v_base ->> 'tem_aula', 'false') <> 'true' THEN
        RETURN v_base;
    END IF;

    SELECT COALESCE(
        jsonb_agg(
            (student_row.item - 'periodos') || jsonb_build_object(
                'periodos', (
                    SELECT COALESCE(
                        jsonb_agg(
                            period_row.periodo_json
                            || jsonb_build_object('observacao', d.observacao)
                            ORDER BY period_row.idx
                        ),
                        '[]'::jsonb
                    )
                    FROM jsonb_array_elements(
                        COALESCE(student_row.item -> 'periodos', '[]'::jsonb)
                    ) WITH ORDINALITY AS period_row(periodo_json, idx)
                    LEFT JOIN public.aca_diario d
                      ON d.id_ciclo = p_id_ciclo
                     AND d.id_matricula = (student_row.item ->> 'id_matricula')::uuid
                     AND d.data_aula = p_data_aula
                     AND d.periodo = (period_row.periodo_json ->> 'periodo')::smallint
                )
            )
            ORDER BY student_row.idx
        ),
        '[]'::jsonb
    )
    INTO v_itens
    FROM jsonb_array_elements(COALESCE(v_base -> 'itens', '[]'::jsonb))
        WITH ORDINALITY AS student_row(item, idx);

    RETURN jsonb_set(v_base, '{itens}', v_itens, true);
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

REVOKE ALL ON FUNCTION public.aca_get_diario_ciclo_data(uuid, uuid, date, uuid, uuid, text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_diario_ciclo_data(uuid, uuid, date, uuid, uuid, text)
    TO authenticated;

-- ---------------------------------------------------------------------------
-- Gravação com observação administrativa
-- ---------------------------------------------------------------------------
-- Remove a assinatura anterior para que qualquer chamada de gravação passe pela
-- normalização da observação. A assinatura antiga é recriada como wrapper ao
-- final, preservando chamadas P/F sem permitir J/A sem observação.
DROP FUNCTION IF EXISTS public.aca_registrar_diario(uuid, uuid, uuid, uuid, date, smallint, varchar);

CREATE OR REPLACE FUNCTION public.aca_registrar_diario(
    p_id_entidade uuid,
    p_id_ciclo uuid,
    p_id_matricula uuid,
    p_id_calendario uuid,
    p_data_aula date,
    p_periodo smallint,
    p_status varchar,
    p_observacao text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_actor_id uuid;
    v_papel text := COALESCE(auth.jwt() ->> 'papel', '');
    v_has_entity boolean;
    v_qtd_periodos smallint;
    v_status text := UPPER(BTRIM(p_status));
    v_observacao text := NULLIF(BTRIM(COALESCE(p_observacao, '')), '');
    v_matricula public.aca_matricula%ROWTYPE;
    v_item public.aca_diario%ROWTYPE;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Usuário não autenticado.');
    END IF;

    IF p_id_entidade IS NULL
       OR p_id_ciclo IS NULL
       OR p_id_matricula IS NULL
       OR p_id_calendario IS NULL
       OR p_data_aula IS NULL
       OR p_periodo IS NULL
       OR p_status IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Entidade, ciclo, matrícula, calendário, data, período e status são obrigatórios.'
        );
    END IF;

    IF v_papel NOT IN ('admin', 'aca_admin_plataforma', 'aca_coordenador', 'aca_docente') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Sem permissão para lançar frequência.');
    END IF;

    SELECT EXISTS (
        SELECT 1
        FROM public.user_entidade_user ueu
        JOIN public.user_expandido ue ON ue.id = ueu.id_user
        WHERE ue.id_user = auth.uid()
          AND ueu.id_entidade = p_id_entidade
    )
    INTO v_has_entity;

    IF v_papel <> 'admin' AND NOT v_has_entity THEN
        RETURN jsonb_build_object('success', false, 'message', 'Usuário não pertence à entidade informada.');
    END IF;

    SELECT ue.id
    INTO v_actor_id
    FROM public.user_expandido ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;

    IF v_actor_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Identidade user_expandido não encontrada.');
    END IF;

    IF v_status NOT IN ('P', 'F', 'J', 'A') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Status inválido. Use P, F, J ou A.');
    END IF;

    IF v_status IN ('J', 'A') AND v_observacao IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'A observação é obrigatória para justificativa ou abono.'
        );
    END IF;

    IF v_status IN ('P', 'F') THEN
        v_observacao := NULL;
    END IF;

    IF p_periodo NOT BETWEEN 1 AND 4 THEN
        RETURN jsonb_build_object('success', false, 'message', 'Período inválido. Use um valor entre 1 e 4.');
    END IF;

    SELECT c.quantidade_periodos
    INTO v_qtd_periodos
    FROM public.aca_ciclo c
    WHERE c.id = p_id_ciclo
      AND c.id_entidade = p_id_entidade;

    IF v_qtd_periodos IS NULL THEN
        RETURN jsonb_build_object('success', false, 'message', 'Ciclo não encontrado para a entidade.');
    END IF;

    IF p_periodo > v_qtd_periodos THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', format('O ciclo possui somente %s período(s).', v_qtd_periodos)
        );
    END IF;

    IF v_papel = 'aca_docente'
       AND NOT EXISTS (
           SELECT 1
           FROM public.aca_docente d
           JOIN public.aca_docente_modulo_componente_ciclo a
             ON a.id_docente = d.id
           WHERE d.id_entidade = p_id_entidade
             AND d.id_user_expandido = v_actor_id
             AND d.ativo IS TRUE
             AND a.id_ciclo = p_id_ciclo
       ) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Docente não atribuído a este ciclo.');
    END IF;

    SELECT m.*
    INTO v_matricula
    FROM public.aca_matricula m
    JOIN public.aca_ciclo_programa cp
      ON cp.id_ciclo = p_id_ciclo
     AND cp.id_programa = m.id_programa
     AND cp.id_entidade = p_id_entidade
    WHERE m.id = p_id_matricula
      AND m.id_entidade = p_id_entidade;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'message', 'Matrícula não pertence a um programa deste ciclo.');
    END IF;

    IF v_matricula.status IS DISTINCT FROM 'ativa' THEN
        RETURN jsonb_build_object('success', false, 'message', 'Somente matrículas ativas podem receber lançamento.');
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.aca_calendario c
        WHERE c.id = p_id_calendario
          AND c.id_ciclo = p_id_ciclo
          AND c.id_entidade = p_id_entidade
          AND (c.dt_hora_ini AT TIME ZONE 'UTC')::date = p_data_aula
          AND COALESCE(c.status, 'agendada') <> 'cancelada'
    ) THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Aula não encontrada no calendário para este ciclo e esta data.'
        );
    END IF;

    INSERT INTO public.aca_diario (
        id_entidade,
        id_ciclo,
        id_matricula,
        id_calendario,
        data_aula,
        periodo,
        status,
        observacao,
        criado_por,
        modificado_por
    ) VALUES (
        p_id_entidade,
        p_id_ciclo,
        p_id_matricula,
        p_id_calendario,
        p_data_aula,
        p_periodo,
        v_status,
        v_observacao,
        v_actor_id,
        v_actor_id
    )
    ON CONFLICT (id_ciclo, id_matricula, data_aula, periodo)
    DO UPDATE SET
        id_calendario = EXCLUDED.id_calendario,
        status = EXCLUDED.status,
        observacao = EXCLUDED.observacao,
        modificado_por = v_actor_id,
        modificado_em = NOW()
    RETURNING * INTO v_item;

    RETURN jsonb_build_object(
        'success', true,
        'item', to_jsonb(v_item)
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

REVOKE ALL ON FUNCTION public.aca_registrar_diario(uuid, uuid, uuid, uuid, date, smallint, varchar, text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_registrar_diario(uuid, uuid, uuid, uuid, date, smallint, varchar, text)
    TO authenticated;

COMMENT ON FUNCTION public.aca_registrar_diario(uuid, uuid, uuid, uuid, date, smallint, varchar, text)
    IS 'Registra P/F/J/A e observação administrativa; a observação é obrigatória em J/A e anulada em P/F.';

CREATE OR REPLACE FUNCTION public.aca_registrar_diario(
    p_id_entidade uuid,
    p_id_ciclo uuid,
    p_id_matricula uuid,
    p_id_calendario uuid,
    p_data_aula date,
    p_periodo smallint,
    p_status varchar
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
BEGIN
    RETURN public.aca_registrar_diario(
        p_id_entidade,
        p_id_ciclo,
        p_id_matricula,
        p_id_calendario,
        p_data_aula,
        p_periodo,
        p_status,
        NULL::text
    );
END;
$function$;

REVOKE ALL ON FUNCTION public.aca_registrar_diario(uuid, uuid, uuid, uuid, date, smallint, varchar)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_registrar_diario(uuid, uuid, uuid, uuid, date, smallint, varchar)
    TO authenticated;

NOTIFY pgrst, 'reload schema';
