SET ROLE authenticated;
SET test.papel = 'aluno';

DO $$
DECLARE
    estrutura jsonb;
    lote jsonb;
    ciclo1 jsonb;
    ciclo2 jsonb;
    id_entidade uuid := '00000000-0000-0000-0000-000000000001';
    id_programa uuid := '00000000-0000-0000-0000-000000000007';
    id_matricula uuid := '00000000-0000-0000-0000-000000000008';
    id_ciclo1 uuid := '10000000-0000-4000-8000-000000000030';
    id_ciclo2 uuid := '10000000-0000-4000-8000-000000000031';
BEGIN
    estrutura := public.lms_get_curriculo_estrutura_aluno(id_programa, id_entidade, id_matricula);
    IF (estrutura->>'success')::boolean IS FALSE THEN
        RAISE EXCEPTION 'estrutura do aluno foi negada: %', estrutura;
    END IF;
    IF NOT EXISTS (
        SELECT 1
        FROM jsonb_array_elements(estrutura->'ciclos') item
        WHERE item->>'id' = id_ciclo1::text
    ) THEN
        RAISE EXCEPTION 'ciclo 1 não apareceu na estrutura: %', estrutura;
    END IF;
    IF NOT EXISTS (
        SELECT 1
        FROM jsonb_array_elements(estrutura->'componentes') item
        WHERE item->>'id' = '10000000-0000-4000-8000-000000000020'
    ) THEN
        RAISE EXCEPTION 'componente derivado do ciclo não apareceu: %', estrutura;
    END IF;

    lote := public.lms_get_conteudos_do_aluno_lote_contexto(
        id_programa,
        id_entidade,
        id_matricula,
        jsonb_build_array(
            jsonb_build_object('chave', 'ciclo:' || id_ciclo1, 'tipo', 'ciclo', 'id', id_ciclo1),
            jsonb_build_object('chave', 'ciclo:' || id_ciclo2, 'tipo', 'ciclo', 'id', id_ciclo2)
        )
    );
    IF (lote->>'success')::boolean IS NOT TRUE THEN
        RAISE EXCEPTION 'lote de contexto falhou: %', lote;
    END IF;

    ciclo1 := lote->'escopos'->('ciclo:' || id_ciclo1);
    ciclo2 := lote->'escopos'->('ciclo:' || id_ciclo2);

    IF NOT EXISTS (
        SELECT 1 FROM jsonb_array_elements(ciclo1) item
        WHERE item->>'titulo' = 'Material herdado do módulo'
    ) THEN
        RAISE EXCEPTION 'material do módulo não apareceu no ciclo 1: %', ciclo1;
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM jsonb_array_elements(ciclo2) item
        WHERE item->>'titulo' = 'Material herdado do módulo'
    ) THEN
        RAISE EXCEPTION 'material do módulo não apareceu no ciclo 2: %', ciclo2;
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM jsonb_array_elements(ciclo1) item
        WHERE item->>'titulo' = 'Apenas ciclo 1'
    ) THEN
        RAISE EXCEPTION 'conteúdo exclusivo não apareceu no ciclo correto: %', ciclo1;
    END IF;
    IF EXISTS (
        SELECT 1 FROM jsonb_array_elements(ciclo2) item
        WHERE item->>'titulo' = 'Apenas ciclo 1'
    ) THEN
        RAISE EXCEPTION 'conteúdo exclusivo propagou para outro ciclo: %', ciclo2;
    END IF;
END $$;
