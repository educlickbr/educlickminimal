-- ============================================================
-- Reorganiza a fixture de Cursos Livres por semestre
-- Data: 2026-12-09
--
-- Regra da fixture:
--   • o programa pode atravessar mais de um semestre;
--   • cada ciclo representa a oferta acadêmica de um semestre;
--   • um mesmo ciclo continua podendo ser compartilhado por
--     mais de um programa via aca_ciclo_programa.
--
-- Cinema e Comunicação e Tecnologia tinham os dois ciclos em
-- 26IIs. O primeiro ciclo de cada programa passa para 26Is e o
-- calendário é regenerado com datas do primeiro semestre.
-- ============================================================

DO $$
DECLARE
    v_id_entidade UUID := '00ca60ea-6667-482d-8a96-09b877707b08'::uuid;
    v_result JSONB;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.aca_ciclo
        WHERE id = 'd4000000-0000-4000-8000-000000000001'::uuid
          AND id_entidade = v_id_entidade
    ) OR NOT EXISTS (
        SELECT 1
        FROM public.aca_ciclo
        WHERE id = 'd4000000-0000-4000-8000-000000000003'::uuid
          AND id_entidade = v_id_entidade
    ) THEN
        RAISE EXCEPTION 'Fixture de Cursos Livres não encontrada para realinhamento de ciclos.';
    END IF;

    -- O programa atravessa os dois semestres; o semestre fica no ciclo.
    UPDATE public.aca_programa
    SET descricao = CASE id
        WHEN 'd1000000-0000-4000-8000-000000000001'::uuid
            THEN 'Cinema — 2026'
        WHEN 'd1000000-0000-4000-8000-000000000002'::uuid
            THEN 'Comunicação e Tecnologia — 2026'
        ELSE descricao
    END,
        modificado_em = now()
    WHERE id IN (
        'd1000000-0000-4000-8000-000000000001'::uuid,
        'd1000000-0000-4000-8000-000000000002'::uuid
    )
      AND id_entidade = v_id_entidade;

    -- Primeiro ciclo do Cinema: primeiro semestre.
    UPDATE public.aca_ciclo
    SET descricao = 'Cinema — Fundamentos da Linguagem — 1º semestre de 2026',
        data_ini = '2026-04-06'::date,
        ano_semestre = '26Is',
        modificado_em = now()
    WHERE id = 'd4000000-0000-4000-8000-000000000001'::uuid
      AND id_entidade = v_id_entidade;

    -- Primeiro ciclo de Comunicação e Tecnologia: primeiro semestre.
    UPDATE public.aca_ciclo
    SET descricao = 'Comunicação — Jornalismo e Sociedade — 1º semestre de 2026',
        data_ini = '2026-04-07'::date,
        ano_semestre = '26Is',
        modificado_em = now()
    WHERE id = 'd4000000-0000-4000-8000-000000000003'::uuid
      AND id_entidade = v_id_entidade;

    -- As ofertas representam o programa anual, não um ciclo isolado.
    UPDATE public.com_oferta
    SET nome_curto = CASE id
        WHEN 'd3000000-0000-4000-8000-000000000001'::uuid
            THEN 'Cinema — 2026'
        WHEN 'd3000000-0000-4000-8000-000000000002'::uuid
            THEN 'Comunicação e Tecnologia — 2026'
        ELSE nome_curto
    END,
        modificado_em = now()
    WHERE id IN (
        'd3000000-0000-4000-8000-000000000001'::uuid,
        'd3000000-0000-4000-8000-000000000002'::uuid
    )
      AND id_entidade = v_id_entidade;

    -- Recalcula aulas e data_fim a partir das regras existentes.
    FOR v_result IN
        SELECT public.aca_gerar_calendario_ciclo(
            v_id_entidade,
            ciclos.id_ciclo,
            NULL::uuid
        )
        FROM unnest(ARRAY[
            'd4000000-0000-4000-8000-000000000001'::uuid,
            'd4000000-0000-4000-8000-000000000003'::uuid
        ]) AS ciclos(id_ciclo)
    LOOP
        IF COALESCE((v_result->>'success')::boolean, false) IS NOT TRUE THEN
            RAISE EXCEPTION
                'Falha ao regenerar calendário do ciclo: %',
                COALESCE(v_result->>'message', v_result::text);
        END IF;
    END LOOP;
END;
$$;

