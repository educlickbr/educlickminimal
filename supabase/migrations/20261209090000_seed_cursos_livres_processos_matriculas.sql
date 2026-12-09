-- ============================================================
-- Fixture acadêmica única: processo seletivo e matrículas
-- Data: 2026-12-09
--
-- Comunicação e Tecnologia: 20 alunos inscritos em processo seletivo.
-- Cinema: 20 alunos matriculados diretamente.
-- Respostas básicas de endereço/identificação são fictícias e usam CEPs
-- de São Paulo. Uploads reais de foto/documento ficam para o teste manual.
-- ============================================================

DO $$
DECLARE
    v_id_entidade UUID := '00ca60ea-6667-482d-8a96-09b877707b08'::uuid;
    v_id_programa_cinema UUID := 'd1000000-0000-4000-8000-000000000001'::uuid;
    v_id_programa_comtec UUID := 'd1000000-0000-4000-8000-000000000002'::uuid;
    v_id_processo UUID := 'dd100000-0000-4000-8000-000000000001'::uuid;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.aca_programa
        WHERE id IN (v_id_programa_cinema, v_id_programa_comtec)
          AND id_entidade = v_id_entidade
    ) THEN
        RAISE EXCEPTION 'Programas do fixture não encontrados na entidade esperada';
    END IF;

    -- Processo aberto no momento para permitir o teste do fluxo público.
    INSERT INTO public.aca_processo_seletivo (
        id,
        id_programa,
        nome_processo,
        data_inicio,
        data_fim,
        id_entidade,
        matricula_inicio,
        matricula_fim
    )
    VALUES (
        v_id_processo,
        v_id_programa_comtec,
        'Processo Seletivo — Comunicação e Tecnologia — 2º semestre de 2026',
        '2026-12-01 00:00:00-03'::timestamptz,
        '2026-12-31 23:59:59-03'::timestamptz,
        v_id_entidade,
        '2027-01-01 00:00:00-03'::timestamptz,
        '2027-01-15 23:59:59-03'::timestamptz
    )
    ON CONFLICT (id) DO UPDATE SET
        id_programa = EXCLUDED.id_programa,
        nome_processo = EXCLUDED.nome_processo,
        data_inicio = EXCLUDED.data_inicio,
        data_fim = EXCLUDED.data_fim,
        id_entidade = EXCLUDED.id_entidade,
        matricula_inicio = EXCLUDED.matricula_inicio,
        matricula_fim = EXCLUDED.matricula_fim;

    -- Inscrições de Comunicação e Tecnologia: Ada fica pendente para o
    -- teste autenticado; os demais cobrem estados aprovados/reprovados.
    INSERT INTO public.aca_processo_seletivo_inscricoes (
        id,
        id_usuario,
        id_programa,
        id_processo,
        status_dados,
        status_documentacao,
        status_candidatura,
        tipo_processo,
        tipo_candidatura,
        envio_email,
        id_entidade
    )
    SELECT
        format('dd200000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid,
        format('d8000000-0000-4000-8000-%s', lpad((n + 20)::text, 12, '0'))::uuid,
        v_id_programa_comtec,
        v_id_processo,
        CASE
            WHEN n = 1 THEN 'pendente'
            WHEN n <= 10 THEN 'aprovado'
            ELSE 'aprovado'
        END,
        CASE
            WHEN n = 1 THEN 'pendente'
            WHEN n <= 5 THEN 'aprovado'
            WHEN n <= 10 THEN 'pendente'
            ELSE 'aprovado'
        END,
        CASE
            WHEN n = 1 THEN 'pendente'
            WHEN n <= 5 THEN 'aprovado'
            WHEN n <= 10 THEN 'pendente'
            WHEN n <= 15 THEN 'reprovado'
            ELSE 'pendente'
        END,
        'seletivo'::public.tipo_processo,
        'estudante'::public.tipo_candidatura,
        n BETWEEN 2 AND 5,
        v_id_entidade
    FROM generate_series(1, 20) AS s(n)
    ON CONFLICT (id) DO UPDATE SET
        id_usuario = EXCLUDED.id_usuario,
        id_programa = EXCLUDED.id_programa,
        id_processo = EXCLUDED.id_processo,
        status_dados = EXCLUDED.status_dados,
        status_documentacao = EXCLUDED.status_documentacao,
        status_candidatura = EXCLUDED.status_candidatura,
        tipo_processo = EXCLUDED.tipo_processo,
        tipo_candidatura = EXCLUDED.tipo_candidatura,
        envio_email = EXCLUDED.envio_email,
        id_entidade = EXCLUDED.id_entidade;

    -- Matrículas diretas de Cinema: todas ativas para permitir testar
    -- diário, frequência e visão do aluno sem passar pelo seletivo.
    INSERT INTO public.aca_matricula (
        id,
        id_entidade,
        id_programa,
        id_usuario,
        declaracao_matricula,
        status
    )
    SELECT
        format('dd300000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid,
        v_id_entidade,
        v_id_programa_cinema,
        format('d8000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid,
        false,
        'ativa'
    FROM generate_series(1, 20) AS s(n)
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        id_programa = EXCLUDED.id_programa,
        id_usuario = EXCLUDED.id_usuario,
        declaracao_matricula = EXCLUDED.declaracao_matricula,
        status = EXCLUDED.status;

    -- Respostas básicas para os 40 alunos: CEPs e endereços fictícios de
    -- São Paulo, suficientes para exercitar o carregamento do formulário.
    INSERT INTO public.aca_resposta_form (
        id_entidade,
        id_user_expandido,
        id_pergunta,
        resposta
    )
    SELECT
        v_id_entidade,
        format('d8000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid,
        'ebf7837b-545e-45a7-ac0d-55d7b235a2c2'::uuid,
        to_char(DATE '1998-01-01' + ((n * 83) % 5000), 'YYYY-MM-DD')
    FROM generate_series(1, 40) AS s(n)
    UNION ALL
    SELECT v_id_entidade, format('d8000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid, '284ec9d6-4ab0-4bbe-9cf4-59a86060ce0f'::uuid, CASE WHEN n % 7 = 0 THEN 'Não' ELSE 'Sim' END
    FROM generate_series(1, 40) AS s(n)
    UNION ALL
    SELECT v_id_entidade, format('d8000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid, 'a918d49a-8ac2-4796-a656-4181897a00d1'::uuid, CASE n % 5 WHEN 0 THEN '01311-000' WHEN 1 THEN '01001-000' WHEN 2 THEN '05407-002' WHEN 3 THEN '04004-000' ELSE '05001-000' END
    FROM generate_series(1, 40) AS s(n)
    UNION ALL
    SELECT v_id_entidade, format('d8000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid, '44b8bfef-6ad1-4a18-8f5c-83949895f44f'::uuid, 'SP'
    FROM generate_series(1, 40) AS s(n)
    UNION ALL
    SELECT v_id_entidade, format('d8000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid, '745b61c2-161d-4cbb-af1c-e9065d3362f2'::uuid, format('Rua Seed dos Cursos, %s', n)
    FROM generate_series(1, 40) AS s(n)
    UNION ALL
    SELECT v_id_entidade, format('d8000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid, 'b30fee6d-29b4-4bf9-8569-2a141150d10e'::uuid, CASE n % 5 WHEN 0 THEN 'Centro' WHEN 1 THEN 'Bela Vista' WHEN 2 THEN 'Pinheiros' WHEN 3 THEN 'Vila Madalena' ELSE 'Liberdade' END
    FROM generate_series(1, 40) AS s(n)
    UNION ALL
    SELECT v_id_entidade, format('d8000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid, '9b638554-16c5-4a1a-aed8-755d85849c6c'::uuid, 'São Paulo'
    FROM generate_series(1, 40) AS s(n)
    UNION ALL
    SELECT v_id_entidade, format('d8000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid, '1eebb87e-ec33-4155-be21-cc50f85d7fc5'::uuid, (100 + n)::text
    FROM generate_series(1, 40) AS s(n)
    UNION ALL
    SELECT v_id_entidade, format('d8000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid, '23a6698e-8e01-4d58-965e-f927b2fb3d31'::uuid, format('Apto %s', n)
    FROM generate_series(1, 40) AS s(n)
    UNION ALL
    SELECT v_id_entidade, format('d8000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid, '05c0186e-af01-4220-8031-383c8611c4fa'::uuid, format('999.000.%s-%s', lpad(n::text, 3, '0'), lpad(((n * 7) % 100)::text, 2, '0'))
    FROM generate_series(1, 40) AS s(n)
    ON CONFLICT (id_user_expandido, id_pergunta) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        resposta = EXCLUDED.resposta;
END;
$$;
