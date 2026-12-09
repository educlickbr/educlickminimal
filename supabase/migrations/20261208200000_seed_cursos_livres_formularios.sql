-- ============================================================
-- Fixture acadêmica única: formulários dos cursos livres
-- Data: 2026-12-08
--
-- Cinema recebe um formulário específico de programa para o
-- processo seletivo. Comunicação e Tecnologia continua usando o
-- formulário da área Cursos Livres como fallback.
-- ============================================================

DO $$
DECLARE
    v_id_entidade UUID := '00ca60ea-6667-482d-8a96-09b877707b08'::uuid;
    v_id_programa_cinema UUID := 'd1000000-0000-4000-8000-000000000001'::uuid;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.aca_programa
        WHERE id = v_id_programa_cinema
          AND id_entidade = v_id_entidade
    ) THEN
        RAISE EXCEPTION
            'Programa de Cinema não encontrado na entidade esperada: %',
            v_id_programa_cinema;
    END IF;

    -- Perguntas exclusivas do formulário de Cinema.
    INSERT INTO public.cmct_pergunta_form (
        id,
        nome_interno,
        label,
        placeholder,
        tipo_pergunta,
        opcoes,
        id_entidade,
        global
    )
    VALUES
        (
            'f1000000-0000-4000-8000-000000000001'::uuid,
            'renda_per_capita',
            'Renda familiar per capita',
            'Informe o valor mensal aproximado, em reais',
            'number',
            NULL,
            v_id_entidade,
            false
        ),
        (
            'f1000000-0000-4000-8000-000000000002'::uuid,
            'experiencia_audiovisual',
            'Qual é a sua experiência com audiovisual?',
            NULL,
            'select',
            '["Nenhuma", "Curso ou oficina", "Projeto independente", "Atuação profissional"]'::jsonb,
            v_id_entidade,
            false
        ),
        (
            'f1000000-0000-4000-8000-000000000003'::uuid,
            'portfolio_audiovisual',
            'Link para portfólio ou trabalho audiovisual',
            'https://...',
            'text',
            NULL,
            v_id_entidade,
            false
        ),
        (
            'f1000000-0000-4000-8000-000000000004'::uuid,
            'disponibilidade_praticas_cinema',
            'Como é sua disponibilidade para atividades práticas de Cinema?',
            'Conte brevemente sobre seus horários disponíveis.',
            'textarea',
            NULL,
            v_id_entidade,
            false
        )
    ON CONFLICT (id) DO UPDATE SET
        nome_interno = EXCLUDED.nome_interno,
        label = EXCLUDED.label,
        placeholder = EXCLUDED.placeholder,
        tipo_pergunta = EXCLUDED.tipo_pergunta,
        opcoes = EXCLUDED.opcoes,
        id_entidade = EXCLUDED.id_entidade,
        global = EXCLUDED.global;

    -- O formulário de Cinema mantém os campos gerais da área e adiciona
    -- perguntas próprias do curso. A existência de qualquer configuração
    -- de programa faz o motor priorizar este conjunto sobre a área.
    INSERT INTO public.aca_form_config (
        id,
        id_entidade,
        area_id,
        programa_id,
        tipo_proc,
        tipo_cand,
        pergunta_id,
        bloco_nome,
        bloco_ordem,
        pergunta_ordem,
        largura,
        altura,
        obrigatorio,
        depende_de_pergunta_id,
        resposta_esperada,
        escopo
    )
    VALUES
        -- Campos comuns do formulário seletivo da área.
        ('f2000000-0000-4000-8000-000000000001'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, '38d816c5-cd5c-4c9f-8864-2f8fd6433cea'::uuid, 'Dados Gerais', 1, 1, '2'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000002'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, 'ebf7837b-545e-45a7-ac0d-55d7b235a2c2'::uuid, 'Dados Gerais', 1, 2, '2'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000003'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, '284ec9d6-4ab0-4bbe-9cf4-59a86060ce0f'::uuid, 'Dados Gerais', 1, 3, '2'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000004'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, 'a918d49a-8ac2-4796-a656-4181897a00d1'::uuid, 'Endereço', 2, 1, '2'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000005'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, '44b8bfef-6ad1-4a18-8f5c-83949895f44f'::uuid, 'Endereço', 2, 2, '2'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000006'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, '745b61c2-161d-4cbb-af1c-e9065d3362f2'::uuid, 'Endereço', 2, 3, '2'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000007'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, 'b30fee6d-29b4-4bf9-8569-2a141150d10e'::uuid, 'Endereço', 2, 4, '2'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000008'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, '9b638554-16c5-4a1a-aed8-755d85849c6c'::uuid, 'Endereço', 2, 5, '2'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000009'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, '1eebb87e-ec33-4155-be21-cc50f85d7fc5'::uuid, 'Endereço', 2, 6, '1'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000010'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, '23a6698e-8e01-4d58-965e-f927b2fb3d31'::uuid, 'Endereço', 2, 7, '1'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000011'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, '05c0186e-af01-4220-8031-383c8611c4fa'::uuid, 'Documentos', 3, 1, '2'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000012'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, '4e8238c1-4f45-414b-98c5-f08f0c7206fa'::uuid, 'Documentos', 3, 2, '2'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        -- Campos exclusivos de Cinema.
        ('f2000000-0000-4000-8000-000000000013'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, 'f1000000-0000-4000-8000-000000000001'::uuid, 'Perfil do curso', 4, 1, '1'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000014'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, 'f1000000-0000-4000-8000-000000000002'::uuid, 'Perfil do curso', 4, 2, '2'::tipo_largura, 36, true, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000015'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, 'f1000000-0000-4000-8000-000000000003'::uuid, 'Perfil do curso', 4, 3, '2'::tipo_largura, 36, false, NULL, NULL, 'programa'),
        ('f2000000-0000-4000-8000-000000000016'::uuid, v_id_entidade, NULL, v_id_programa_cinema, 'seletivo'::tipo_processo, 'estudante'::tipo_candidatura, 'f1000000-0000-4000-8000-000000000004'::uuid, 'Perfil do curso', 4, 4, '2'::tipo_largura, 72, true, NULL, NULL, 'programa')
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        area_id = EXCLUDED.area_id,
        programa_id = EXCLUDED.programa_id,
        tipo_proc = EXCLUDED.tipo_proc,
        tipo_cand = EXCLUDED.tipo_cand,
        pergunta_id = EXCLUDED.pergunta_id,
        bloco_nome = EXCLUDED.bloco_nome,
        bloco_ordem = EXCLUDED.bloco_ordem,
        pergunta_ordem = EXCLUDED.pergunta_ordem,
        largura = EXCLUDED.largura,
        altura = EXCLUDED.altura,
        obrigatorio = EXCLUDED.obrigatorio,
        depende_de_pergunta_id = EXCLUDED.depende_de_pergunta_id,
        resposta_esperada = EXCLUDED.resposta_esperada,
        escopo = EXCLUDED.escopo;
END;
$$;
