-- ============================================================================
-- Diário de Classe — leitura por ciclo/data e lançamento de frequência
--
-- A aula continua sendo resolvida pelo calendário. Sem uma aula não há pauta
-- para o dia; com uma aula, a RPC retorna as matrículas dos programas
-- vinculados ao ciclo e os períodos configurados no próprio ciclo.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Leitura da pauta de um ciclo em uma data
-- ---------------------------------------------------------------------------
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
    v_actor_id uuid;
    v_papel text := COALESCE(auth.jwt() ->> 'papel', '');
    v_qtd_periodos smallint;
    v_descricao_ciclo text;
    v_aulas jsonb;
    v_itens jsonb;
    v_total integer := 0;
    v_has_entity boolean;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Usuário não autenticado.'
        );
    END IF;

    IF p_id_entidade IS NULL OR p_id_ciclo IS NULL OR p_data_aula IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Entidade, ciclo e data da aula são obrigatórios.'
        );
    END IF;

    IF v_papel NOT IN ('admin', 'aca_admin_plataforma', 'aca_coordenador', 'aca_docente') THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Sem permissão para consultar o Diário de Classe.'
        );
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
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Usuário não pertence à entidade informada.'
        );
    END IF;

    SELECT ue.id
    INTO v_actor_id
    FROM public.user_expandido ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;

    IF v_actor_id IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Identidade user_expandido não encontrada.'
        );
    END IF;

    SELECT c.descricao, c.quantidade_periodos
    INTO v_descricao_ciclo, v_qtd_periodos
    FROM public.aca_ciclo c
    WHERE c.id = p_id_ciclo
      AND c.id_entidade = p_id_entidade;

    IF v_qtd_periodos IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Ciclo não encontrado para a entidade.'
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
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Docente não atribuído a este ciclo.'
        );
    END IF;

    IF p_id_programa IS NOT NULL
       AND NOT EXISTS (
           SELECT 1
           FROM public.aca_ciclo_programa cp
           WHERE cp.id_ciclo = p_id_ciclo
             AND cp.id_programa = p_id_programa
             AND cp.id_entidade = p_id_entidade
       ) THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Programa não está vinculado ao ciclo informado.'
        );
    END IF;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id', c.id,
                'id_ciclo', c.id_ciclo,
                'data_aula', (c.dt_hora_ini AT TIME ZONE 'UTC')::date,
                'hora_inicio', to_char(c.dt_hora_ini AT TIME ZONE 'UTC', 'HH24:MI'),
                'hora_fim', to_char(c.dt_hora_fim AT TIME ZONE 'UTC', 'HH24:MI'),
                'observacao', c.observacao,
                'status', COALESCE(c.status, 'agendada')
            ) ORDER BY c.dt_hora_ini, c.id
        ),
        '[]'::jsonb
    )
    INTO v_aulas
    FROM public.aca_calendario c
    WHERE c.id_entidade = p_id_entidade
      AND c.id_ciclo = p_id_ciclo
      AND (c.dt_hora_ini AT TIME ZONE 'UTC')::date = p_data_aula
      AND COALESCE(c.status, 'agendada') <> 'cancelada';

    IF jsonb_array_length(v_aulas) = 0 THEN
        RETURN jsonb_build_object(
            'success', true,
            'tem_aula', false,
            'data_aula', p_data_aula,
            'ciclo', jsonb_build_object(
                'id', p_id_ciclo,
                'descricao', v_descricao_ciclo,
                'quantidade_periodos', v_qtd_periodos
            ),
            'aulas', '[]'::jsonb,
            'itens', '[]'::jsonb,
            'total', 0,
            'message', 'Não há aula no calendário para esta data.'
        );
    END IF;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_matricula', m.id,
                'id_estudante', m.id_usuario,
                'nome_estudante', COALESCE(ue.nome_completo, '—'),
                'email_estudante', ue.email,
                'id_programa', m.id_programa,
                'programa', COALESCE(pr.descricao, '—'),
                'status_matricula', m.status,
                'periodos', (
                    SELECT COALESCE(
                        jsonb_agg(
                            jsonb_build_object(
                                'periodo', p.periodo,
                                'id', d.id,
                                'status', d.status,
                                'id_calendario', d.id_calendario,
                                'criado_por', d.criado_por,
                                'criado_em', d.criado_em,
                                'modificado_por', d.modificado_por,
                                'modificado_em', d.modificado_em
                            ) ORDER BY p.periodo
                        ),
                        '[]'::jsonb
                    )
                    FROM generate_series(1, v_qtd_periodos) AS p(periodo)
                    LEFT JOIN public.aca_diario d
                      ON d.id_ciclo = p_id_ciclo
                     AND d.id_matricula = m.id
                     AND d.data_aula = p_data_aula
                     AND d.periodo = p.periodo::smallint
                )
            ) ORDER BY lower(COALESCE(ue.nome_completo, '')), m.id
        ),
        '[]'::jsonb
    ),
    COUNT(*)::integer
    INTO v_itens, v_total
    FROM public.aca_matricula m
    JOIN public.aca_ciclo_programa cp
      ON cp.id_ciclo = p_id_ciclo
     AND cp.id_programa = m.id_programa
     AND cp.id_entidade = p_id_entidade
    JOIN public.user_expandido ue ON ue.id = m.id_usuario
    LEFT JOIN public.aca_programa pr ON pr.id = m.id_programa
    WHERE m.id_entidade = p_id_entidade
      AND (p_id_programa IS NULL OR m.id_programa = p_id_programa)
      AND (p_id_estudante IS NULL OR m.id_usuario = p_id_estudante)
      AND (
          NULLIF(BTRIM(p_busca), '') IS NULL
          OR COALESCE(ue.nome_completo, '') ILIKE '%' || BTRIM(p_busca) || '%'
          OR COALESCE(ue.email, '') ILIKE '%' || BTRIM(p_busca) || '%'
      );

    RETURN jsonb_build_object(
        'success', true,
        'tem_aula', true,
        'data_aula', p_data_aula,
        'ciclo', jsonb_build_object(
            'id', p_id_ciclo,
            'descricao', v_descricao_ciclo,
            'quantidade_periodos', v_qtd_periodos
        ),
        'aulas', v_aulas,
        'itens', v_itens,
        'total', v_total
    );
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$function$;

-- ---------------------------------------------------------------------------
-- Registrar ou atualizar a presença de uma matrícula em um período
-- ---------------------------------------------------------------------------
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
DECLARE
    v_actor_id uuid;
    v_papel text := COALESCE(auth.jwt() ->> 'papel', '');
    v_has_entity boolean;
    v_qtd_periodos smallint;
    v_status text := UPPER(BTRIM(p_status));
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
        v_actor_id,
        v_actor_id
    )
    ON CONFLICT (id_ciclo, id_matricula, data_aula, periodo)
    DO UPDATE SET
        id_calendario = EXCLUDED.id_calendario,
        status = EXCLUDED.status,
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

-- ---------------------------------------------------------------------------
-- RLS e grants: o acesso direto segue a mesma matriz das RPCs.
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS aca_diario_select_autorizado ON public.aca_diario;
CREATE POLICY aca_diario_select_autorizado
    ON public.aca_diario
    FOR SELECT
    TO authenticated
    USING (
        (
            auth.jwt() ->> 'papel' IN ('admin', 'aca_admin_plataforma', 'aca_coordenador')
            AND (
                auth.jwt() ->> 'papel' = 'admin'
                OR EXISTS (
                    SELECT 1
                    FROM jsonb_array_elements_text(COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)) e(entidade_id)
                    WHERE e.entidade_id::uuid = aca_diario.id_entidade
                )
            )
        )
        OR (
            auth.jwt() ->> 'papel' = 'aca_docente'
            AND EXISTS (
                SELECT 1
                FROM jsonb_array_elements_text(COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)) e(entidade_id)
                WHERE e.entidade_id::uuid = aca_diario.id_entidade
            )
            AND EXISTS (
                SELECT 1
                FROM public.aca_docente d
                JOIN public.aca_docente_modulo_componente_ciclo a ON a.id_docente = d.id
                WHERE d.id_entidade = aca_diario.id_entidade
                  AND d.ativo IS TRUE
                  AND d.id_user_expandido IN (
                      SELECT ue.id
                      FROM public.user_expandido ue
                      WHERE ue.id_user = auth.uid()
                  )
                  AND a.id_ciclo = aca_diario.id_ciclo
            )
        )
    );

DROP POLICY IF EXISTS aca_diario_insert_autorizado ON public.aca_diario;
CREATE POLICY aca_diario_insert_autorizado
    ON public.aca_diario
    FOR INSERT
    TO authenticated
    WITH CHECK (
        (
            auth.jwt() ->> 'papel' IN ('admin', 'aca_admin_plataforma', 'aca_coordenador')
            AND (
                auth.jwt() ->> 'papel' = 'admin'
                OR EXISTS (
                    SELECT 1
                    FROM jsonb_array_elements_text(COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)) e(entidade_id)
                    WHERE e.entidade_id::uuid = aca_diario.id_entidade
                )
            )
        )
        OR (
            auth.jwt() ->> 'papel' = 'aca_docente'
            AND EXISTS (
                SELECT 1
                FROM jsonb_array_elements_text(COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)) e(entidade_id)
                WHERE e.entidade_id::uuid = aca_diario.id_entidade
            )
            AND EXISTS (
                SELECT 1
                FROM public.aca_docente d
                JOIN public.aca_docente_modulo_componente_ciclo a ON a.id_docente = d.id
                WHERE d.id_entidade = aca_diario.id_entidade
                  AND d.ativo IS TRUE
                  AND d.id_user_expandido IN (
                      SELECT ue.id
                      FROM public.user_expandido ue
                      WHERE ue.id_user = auth.uid()
                  )
                  AND a.id_ciclo = aca_diario.id_ciclo
            )
        )
    );

DROP POLICY IF EXISTS aca_diario_update_autorizado ON public.aca_diario;
CREATE POLICY aca_diario_update_autorizado
    ON public.aca_diario
    FOR UPDATE
    TO authenticated
    USING (
        (
            auth.jwt() ->> 'papel' IN ('admin', 'aca_admin_plataforma', 'aca_coordenador')
            AND (
                auth.jwt() ->> 'papel' = 'admin'
                OR EXISTS (
                    SELECT 1
                    FROM jsonb_array_elements_text(COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)) e(entidade_id)
                    WHERE e.entidade_id::uuid = aca_diario.id_entidade
                )
            )
        )
        OR (
            auth.jwt() ->> 'papel' = 'aca_docente'
            AND EXISTS (
                SELECT 1
                FROM jsonb_array_elements_text(COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)) e(entidade_id)
                WHERE e.entidade_id::uuid = aca_diario.id_entidade
            )
            AND EXISTS (
                SELECT 1
                FROM public.aca_docente d
                JOIN public.aca_docente_modulo_componente_ciclo a ON a.id_docente = d.id
                WHERE d.id_entidade = aca_diario.id_entidade
                  AND d.ativo IS TRUE
                  AND d.id_user_expandido IN (
                      SELECT ue.id
                      FROM public.user_expandido ue
                      WHERE ue.id_user = auth.uid()
                  )
                  AND a.id_ciclo = aca_diario.id_ciclo
            )
        )
    )
    WITH CHECK (
        (
            auth.jwt() ->> 'papel' IN ('admin', 'aca_admin_plataforma', 'aca_coordenador')
            AND (
                auth.jwt() ->> 'papel' = 'admin'
                OR EXISTS (
                    SELECT 1
                    FROM jsonb_array_elements_text(COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)) e(entidade_id)
                    WHERE e.entidade_id::uuid = aca_diario.id_entidade
                )
            )
        )
        OR (
            auth.jwt() ->> 'papel' = 'aca_docente'
            AND EXISTS (
                SELECT 1
                FROM jsonb_array_elements_text(COALESCE(auth.jwt() -> 'entidades', '[]'::jsonb)) e(entidade_id)
                WHERE e.entidade_id::uuid = aca_diario.id_entidade
            )
            AND EXISTS (
                SELECT 1
                FROM public.aca_docente d
                JOIN public.aca_docente_modulo_componente_ciclo a ON a.id_docente = d.id
                WHERE d.id_entidade = aca_diario.id_entidade
                  AND d.ativo IS TRUE
                  AND d.id_user_expandido IN (
                      SELECT ue.id
                      FROM public.user_expandido ue
                      WHERE ue.id_user = auth.uid()
                  )
                  AND a.id_ciclo = aca_diario.id_ciclo
            )
        )
    );

REVOKE ALL ON TABLE public.aca_diario FROM PUBLIC, anon, service_role;
GRANT SELECT, INSERT, UPDATE ON TABLE public.aca_diario TO authenticated;

REVOKE ALL ON FUNCTION public.aca_get_diario_ciclo_data(uuid, uuid, date, uuid, uuid, text)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_diario_ciclo_data(uuid, uuid, date, uuid, uuid, text)
    TO authenticated;

REVOKE ALL ON FUNCTION public.aca_registrar_diario(uuid, uuid, uuid, uuid, date, smallint, varchar)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_registrar_diario(uuid, uuid, uuid, uuid, date, smallint, varchar)
    TO authenticated;

COMMENT ON FUNCTION public.aca_get_diario_ciclo_data(uuid, uuid, date, uuid, uuid, text)
    IS 'Lista a pauta de frequência do ciclo somente quando existe aula não cancelada no calendário para a data.';
COMMENT ON FUNCTION public.aca_registrar_diario(uuid, uuid, uuid, uuid, date, smallint, varchar)
    IS 'Registra ou atualiza P/F/J/A por matrícula, período e aula de calendário, derivando a auditoria do usuário autenticado.';

NOTIFY pgrst, 'reload schema';

