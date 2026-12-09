-- Corrige o escopo do alias do resumo na leitura do Portal do Aluno.
-- A lateral expõe o resumo como `pd`; referências a `r` fora dela causavam
-- "missing FROM-clause entry for table r" no endpoint /api/gestao_faltas.
DO $fix$
DECLARE
    v_definition TEXT;
BEGIN
    SELECT pg_get_functiondef(
        'public.aca_get_gestao_faltas_aluno(uuid,text,uuid)'::regprocedure
    )
    INTO v_definition;

    IF v_definition IS NULL THEN
        RAISE EXCEPTION 'RPC aca_get_gestao_faltas_aluno não encontrada.';
    END IF;

    v_definition := replace(v_definition, 'COALESCE(r.minutos_faltados, 0)', 'COALESCE(pd.minutos_faltados, 0)');
    v_definition := replace(v_definition, 'COALESCE(r.presencas, 0)', 'COALESCE(pd.presencas, 0)');
    v_definition := replace(v_definition, 'COALESCE(r.faltas, 0)', 'COALESCE(pd.faltas, 0)');
    v_definition := replace(v_definition, 'COALESCE(r.justificadas, 0)', 'COALESCE(pd.justificadas, 0)');
    v_definition := replace(v_definition, 'COALESCE(r.abonadas, 0)', 'COALESCE(pd.abonadas, 0)');
    v_definition := replace(v_definition, 'COALESCE(r.aguardando, 0)', 'COALESCE(pd.aguardando, 0)');

    EXECUTE v_definition;
END;
$fix$;
