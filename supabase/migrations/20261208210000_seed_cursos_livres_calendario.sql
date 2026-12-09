-- ============================================================
-- Fixture acadêmica única: calendário dos cursos livres
-- Data: 2026-12-08
--
-- Materializa o calendário dos quatro ciclos usando as regras de
-- horário já criadas. Atribuição de docentes fica para a camada
-- posterior, depois do seed de indivíduos.
-- ============================================================

DO $$
DECLARE
    v_id_entidade UUID := '00ca60ea-6667-482d-8a96-09b877707b08'::uuid;
    v_id_ciclo UUID;
    v_result JSONB;
BEGIN
    -- aca_modulo.carga_horaria é armazenada em minutos. O blueprint
    -- inicial usou horas como unidade, então normalizamos a fixture
    -- antes de chamar o gerador oficial.
    UPDATE public.aca_modulo
    SET carga_horaria = CASE id
        WHEN 'b1000000-0000-4000-8000-000000000001'::uuid THEN 96 * 60
        WHEN 'b1000000-0000-4000-8000-000000000002'::uuid THEN 80 * 60
        WHEN 'b1000000-0000-4000-8000-000000000003'::uuid THEN 72 * 60
        WHEN 'b1000000-0000-4000-8000-000000000004'::uuid THEN 80 * 60
        ELSE carga_horaria
    END
    WHERE id IN (
        'b1000000-0000-4000-8000-000000000001'::uuid,
        'b1000000-0000-4000-8000-000000000002'::uuid,
        'b1000000-0000-4000-8000-000000000003'::uuid,
        'b1000000-0000-4000-8000-000000000004'::uuid
    )
      AND id_entidade = v_id_entidade;

    -- O gerador calcula a carga pela soma de aca_modulo_componente,
    -- que também deve estar em minutos.
    UPDATE public.aca_modulo_componente
    SET carga_horaria = CASE id
        WHEN 'e2000000-0000-4000-8000-000000000001'::uuid THEN 24 * 60
        WHEN 'e2000000-0000-4000-8000-000000000002'::uuid THEN 24 * 60
        WHEN 'e2000000-0000-4000-8000-000000000003'::uuid THEN 24 * 60
        WHEN 'e2000000-0000-4000-8000-000000000004'::uuid THEN 24 * 60
        WHEN 'e2000000-0000-4000-8000-000000000005'::uuid THEN 24 * 60
        WHEN 'e2000000-0000-4000-8000-000000000006'::uuid THEN 16 * 60
        WHEN 'e2000000-0000-4000-8000-000000000007'::uuid THEN 16 * 60
        WHEN 'e2000000-0000-4000-8000-000000000008'::uuid THEN 24 * 60
        WHEN 'e2000000-0000-4000-8000-000000000009'::uuid THEN 24 * 60
        WHEN 'e2000000-0000-4000-8000-000000000010'::uuid THEN 24 * 60
        WHEN 'e2000000-0000-4000-8000-000000000011'::uuid THEN 24 * 60
        WHEN 'e2000000-0000-4000-8000-000000000012'::uuid THEN 24 * 60
        WHEN 'e2000000-0000-4000-8000-000000000013'::uuid THEN 32 * 60
        WHEN 'e2000000-0000-4000-8000-000000000014'::uuid THEN 24 * 60
        ELSE carga_horaria
    END
    WHERE id IN (
        'e2000000-0000-4000-8000-000000000001'::uuid,
        'e2000000-0000-4000-8000-000000000002'::uuid,
        'e2000000-0000-4000-8000-000000000003'::uuid,
        'e2000000-0000-4000-8000-000000000004'::uuid,
        'e2000000-0000-4000-8000-000000000005'::uuid,
        'e2000000-0000-4000-8000-000000000006'::uuid,
        'e2000000-0000-4000-8000-000000000007'::uuid,
        'e2000000-0000-4000-8000-000000000008'::uuid,
        'e2000000-0000-4000-8000-000000000009'::uuid,
        'e2000000-0000-4000-8000-000000000010'::uuid,
        'e2000000-0000-4000-8000-000000000011'::uuid,
        'e2000000-0000-4000-8000-000000000012'::uuid,
        'e2000000-0000-4000-8000-000000000013'::uuid,
        'e2000000-0000-4000-8000-000000000014'::uuid
    )
      AND id_entidade = v_id_entidade;

    FOR v_id_ciclo IN
        SELECT id
        FROM public.aca_ciclo
        WHERE id IN (
            'd4000000-0000-4000-8000-000000000001'::uuid,
            'd4000000-0000-4000-8000-000000000002'::uuid,
            'd4000000-0000-4000-8000-000000000003'::uuid,
            'd4000000-0000-4000-8000-000000000004'::uuid
        )
          AND id_entidade = v_id_entidade
        ORDER BY data_ini, id
    LOOP
        SELECT public.aca_gerar_calendario_ciclo(
            v_id_entidade,
            v_id_ciclo,
            NULL::uuid
        ) INTO v_result;

        IF COALESCE((v_result->>'success')::boolean, false) IS NOT TRUE THEN
            RAISE EXCEPTION
                'Falha ao gerar calendário do ciclo %: %',
                v_id_ciclo,
                COALESCE(v_result->>'message', v_result::text);
        END IF;
    END LOOP;
END;
$$;
