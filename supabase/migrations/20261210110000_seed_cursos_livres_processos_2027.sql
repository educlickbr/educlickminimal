-- ============================================================
-- Atualiza o cenário de processo seletivo dos Cursos Livres
-- Data: 2026-12-10
--
-- O processo usado para testar candidatos passa a representar
-- ingresso de 2027. As 20 inscrições existentes permanecem no
-- processo do primeiro semestre; um segundo processo é criado para
-- o segundo semestre, deixando os dois cenários disponíveis.
-- ============================================================

DO $$
DECLARE
    v_id_entidade UUID := '00ca60ea-6667-482d-8a96-09b877707b08'::uuid;
    v_id_programa UUID := 'd1000000-0000-4000-8000-000000000002'::uuid;
BEGIN
    UPDATE public.aca_processo_seletivo
    SET nome_processo = 'Processo Seletivo — Comunicação e Tecnologia — 1º semestre de 2027',
        data_inicio = '2027-01-15 00:00:00-03'::timestamptz,
        data_fim = '2027-02-28 23:59:59-03'::timestamptz,
        matricula_inicio = '2027-03-01 00:00:00-03'::timestamptz,
        matricula_fim = '2027-03-15 23:59:59-03'::timestamptz,
        modificado_em = now()
    WHERE id = 'dd100000-0000-4000-8000-000000000001'::uuid
      AND id_entidade = v_id_entidade
      AND id_programa = v_id_programa;

    INSERT INTO public.aca_processo_seletivo (
        id,
        id_programa,
        nome_processo,
        data_inicio,
        data_fim,
        criado_por,
        id_entidade,
        matricula_inicio,
        matricula_fim
    )
    VALUES (
        'dd100000-0000-4000-8000-000000000002'::uuid,
        v_id_programa,
        'Processo Seletivo — Comunicação e Tecnologia — 2º semestre de 2027',
        '2027-07-01 00:00:00-03'::timestamptz,
        '2027-08-15 23:59:59-03'::timestamptz,
        NULL,
        v_id_entidade,
        '2027-09-01 00:00:00-03'::timestamptz,
        '2027-09-15 23:59:59-03'::timestamptz
    )
    ON CONFLICT (id) DO UPDATE SET
        id_programa = EXCLUDED.id_programa,
        nome_processo = EXCLUDED.nome_processo,
        data_inicio = EXCLUDED.data_inicio,
        data_fim = EXCLUDED.data_fim,
        id_entidade = EXCLUDED.id_entidade,
        matricula_inicio = EXCLUDED.matricula_inicio,
        matricula_fim = EXCLUDED.matricula_fim,
        modificado_em = now();
END;
$$;

