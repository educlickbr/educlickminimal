-- ============================================================
-- Fixture acadêmica única: operação dos cursos livres
-- Data: 2026-12-08
--
-- Complementa o blueprint com programas, ciclos, horários e
-- ofertas comerciais para o 2º semestre de 2026 (26IIs).
-- Calendário aula-a-aula e indivíduos ficam para camadas posteriores.
-- ============================================================

DO $$
DECLARE
    v_id_entidade UUID := '00ca60ea-6667-482d-8a96-09b877707b08'::uuid;
    v_id_area UUID := '288d99f4-1b65-460a-9b0a-dd3c7c303c11'::uuid;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.aca_area
        WHERE id = v_id_area
          AND id_entidade = v_id_entidade
          AND nome_area = 'Cursos Livres'
    ) THEN
        RAISE EXCEPTION
            'Área Cursos Livres não encontrada ou fora da entidade esperada: %',
            v_id_area;
    END IF;

    -- Um programa acadêmico por curso.
    INSERT INTO public.aca_programa (
        id,
        id_entidade,
        id_curso,
        id_area,
        descricao,
        processo_seletivo_inicio,
        processo_seletivo_fim,
        matricula_inicio,
        matricula_fim,
        gratuito,
        exige_processo_seletivo
    )
    VALUES
        (
            'd1000000-0000-4000-8000-000000000001'::uuid,
            v_id_entidade,
            'c1000000-0000-4000-8000-000000000001'::uuid,
            v_id_area,
            'Cinema — 2º semestre de 2026',
            '2026-06-01 00:00:00-03'::timestamptz,
            '2026-06-30 23:59:59-03'::timestamptz,
            '2026-07-01 00:00:00-03'::timestamptz,
            '2026-07-31 23:59:59-03'::timestamptz,
            true,
            true
        ),
        (
            'd1000000-0000-4000-8000-000000000002'::uuid,
            v_id_entidade,
            'c1000000-0000-4000-8000-000000000002'::uuid,
            v_id_area,
            'Comunicação e Tecnologia — 2º semestre de 2026',
            '2026-06-01 00:00:00-03'::timestamptz,
            '2026-06-30 23:59:59-03'::timestamptz,
            '2026-07-01 00:00:00-03'::timestamptz,
            '2026-07-31 23:59:59-03'::timestamptz,
            true,
            true
        )
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        id_curso = EXCLUDED.id_curso,
        id_area = EXCLUDED.id_area,
        descricao = EXCLUDED.descricao,
        processo_seletivo_inicio = EXCLUDED.processo_seletivo_inicio,
        processo_seletivo_fim = EXCLUDED.processo_seletivo_fim,
        matricula_inicio = EXCLUDED.matricula_inicio,
        matricula_fim = EXCLUDED.matricula_fim,
        gratuito = EXCLUDED.gratuito,
        exige_processo_seletivo = EXCLUDED.exige_processo_seletivo;

    -- Uma instância de cada módulo no semestre de teste.
    INSERT INTO public.aca_ciclo (
        id,
        id_entidade,
        id_modulo,
        descricao,
        data_ini,
        data_fim,
        ano_semestre,
        turno,
        quantidade_periodos
    )
    VALUES
        (
            'd4000000-0000-4000-8000-000000000001'::uuid,
            v_id_entidade,
            'b1000000-0000-4000-8000-000000000001'::uuid,
            'Cinema — Fundamentos da Linguagem — 2º semestre de 2026',
            '2026-08-03'::date,
            '2026-09-03'::date,
            '26IIs',
            'Noturno'::public.tipo_turno,
            1
        ),
        (
            'd4000000-0000-4000-8000-000000000002'::uuid,
            v_id_entidade,
            'b1000000-0000-4000-8000-000000000002'::uuid,
            'Cinema — Construção e Finalização — 2º semestre de 2026',
            '2026-09-08'::date,
            '2026-10-05'::date,
            '26IIs',
            'Noturno'::public.tipo_turno,
            1
        ),
        (
            'd4000000-0000-4000-8000-000000000003'::uuid,
            v_id_entidade,
            'b1000000-0000-4000-8000-000000000003'::uuid,
            'Comunicação — Jornalismo e Sociedade — 2º semestre de 2026',
            '2026-08-04'::date,
            '2026-08-27'::date,
            '26IIs',
            'Noturno'::public.tipo_turno,
            1
        ),
        (
            'd4000000-0000-4000-8000-000000000004'::uuid,
            v_id_entidade,
            'b1000000-0000-4000-8000-000000000004'::uuid,
            'Tecnologia — Dados e Decisão — 2º semestre de 2026',
            '2026-10-06'::date,
            '2026-11-02'::date,
            '26IIs',
            'Noturno'::public.tipo_turno,
            1
        )
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        id_modulo = EXCLUDED.id_modulo,
        descricao = EXCLUDED.descricao,
        data_ini = EXCLUDED.data_ini,
        data_fim = EXCLUDED.data_fim,
        ano_semestre = EXCLUDED.ano_semestre,
        turno = EXCLUDED.turno,
        quantidade_periodos = EXCLUDED.quantidade_periodos;

    -- Cada programa reúne os dois ciclos do seu curso.
    INSERT INTO public.aca_ciclo_programa (
        id,
        id_entidade,
        id_ciclo,
        id_programa
    )
    VALUES
        ('d5000000-0000-4000-8000-000000000001'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000001'::uuid, 'd1000000-0000-4000-8000-000000000001'::uuid),
        ('d5000000-0000-4000-8000-000000000002'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000002'::uuid, 'd1000000-0000-4000-8000-000000000001'::uuid),
        ('d5000000-0000-4000-8000-000000000003'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000003'::uuid, 'd1000000-0000-4000-8000-000000000002'::uuid),
        ('d5000000-0000-4000-8000-000000000004'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000004'::uuid, 'd1000000-0000-4000-8000-000000000002'::uuid)
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        id_ciclo = EXCLUDED.id_ciclo,
        id_programa = EXCLUDED.id_programa;

    -- Cinema: segunda a sexta, 18h–22h.
    INSERT INTO public.aca_ciclo_dia_semana (
        id,
        id_entidade,
        id_ciclo,
        n_dia_sem,
        dia_sem_txt,
        hora_ini,
        hora_fim
    )
    VALUES
        ('d6000000-0000-4000-8000-000000000001'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000001'::uuid, 1, 'Segunda-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000002'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000001'::uuid, 2, 'Terça-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000003'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000001'::uuid, 3, 'Quarta-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000004'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000001'::uuid, 4, 'Quinta-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000005'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000001'::uuid, 5, 'Sexta-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000006'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000002'::uuid, 1, 'Segunda-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000007'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000002'::uuid, 2, 'Terça-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000008'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000002'::uuid, 3, 'Quarta-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000009'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000002'::uuid, 4, 'Quinta-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000010'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000002'::uuid, 5, 'Sexta-feira', TIME '18:00', TIME '22:00'),
        -- Comunicação e Tecnologia: terça e quinta, 18h–22h.
        ('d6000000-0000-4000-8000-000000000011'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000003'::uuid, 2, 'Terça-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000012'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000003'::uuid, 4, 'Quinta-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000013'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000004'::uuid, 2, 'Terça-feira', TIME '18:00', TIME '22:00'),
        ('d6000000-0000-4000-8000-000000000014'::uuid, v_id_entidade, 'd4000000-0000-4000-8000-000000000004'::uuid, 4, 'Quinta-feira', TIME '18:00', TIME '22:00')
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        id_ciclo = EXCLUDED.id_ciclo,
        n_dia_sem = EXCLUDED.n_dia_sem,
        dia_sem_txt = EXCLUDED.dia_sem_txt,
        hora_ini = EXCLUDED.hora_ini,
        hora_fim = EXCLUDED.hora_fim;

    -- Produto e oferta gratuitos para exercitar a vitrine/inscrição.
    INSERT INTO public.com_produto (
        id,
        id_entidade,
        id_programa,
        nome_produto,
        descricao,
        is_ativo
    )
    VALUES
        (
            'd2000000-0000-4000-8000-000000000001'::uuid,
            v_id_entidade,
            'd1000000-0000-4000-8000-000000000001'::uuid,
            'Curso de Cinema — 2º semestre de 2026',
            'Oferta de teste do curso livre de Cinema.',
            true
        ),
        (
            'd2000000-0000-4000-8000-000000000002'::uuid,
            v_id_entidade,
            'd1000000-0000-4000-8000-000000000002'::uuid,
            'Comunicação e Tecnologia — 2º semestre de 2026',
            'Oferta de teste do curso livre de Comunicação e Tecnologia.',
            true
        )
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        id_programa = EXCLUDED.id_programa,
        nome_produto = EXCLUDED.nome_produto,
        descricao = EXCLUDED.descricao,
        is_ativo = EXCLUDED.is_ativo;

    INSERT INTO public.com_oferta (
        id,
        id_entidade,
        id_produto,
        slug,
        nome_curto,
        valor_centavos,
        tipo_pagamento,
        parcelamento_maximo,
        disponivel_a_partir_de,
        disponivel_ate,
        visibilidade,
        exige_elegibilidade,
        is_ativa
    )
    VALUES
        (
            'd3000000-0000-4000-8000-000000000001'::uuid,
            v_id_entidade,
            'd2000000-0000-4000-8000-000000000001'::uuid,
            'cinema-2s-2026',
            'Cinema — 2º semestre de 2026',
            0,
            'unico'::public.tipo_pagamento_oferta,
            1,
            '2026-06-01 00:00:00-03'::timestamptz,
            '2026-12-31 23:59:59-03'::timestamptz,
            'publica'::public.tipo_visibilidade,
            false,
            true
        ),
        (
            'd3000000-0000-4000-8000-000000000002'::uuid,
            v_id_entidade,
            'd2000000-0000-4000-8000-000000000002'::uuid,
            'comunicacao-e-tecnologia-2s-2026',
            'Comunicação e Tecnologia — 2º semestre de 2026',
            0,
            'unico'::public.tipo_pagamento_oferta,
            1,
            '2026-06-01 00:00:00-03'::timestamptz,
            '2026-12-31 23:59:59-03'::timestamptz,
            'publica'::public.tipo_visibilidade,
            false,
            true
        )
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        id_produto = EXCLUDED.id_produto,
        slug = EXCLUDED.slug,
        nome_curto = EXCLUDED.nome_curto,
        valor_centavos = EXCLUDED.valor_centavos,
        tipo_pagamento = EXCLUDED.tipo_pagamento,
        parcelamento_maximo = EXCLUDED.parcelamento_maximo,
        disponivel_a_partir_de = EXCLUDED.disponivel_a_partir_de,
        disponivel_ate = EXCLUDED.disponivel_ate,
        visibilidade = EXCLUDED.visibilidade,
        exige_elegibilidade = EXCLUDED.exige_elegibilidade,
        is_ativa = EXCLUDED.is_ativa;
END;
$$;
