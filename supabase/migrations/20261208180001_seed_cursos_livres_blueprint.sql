-- ============================================================
-- Fixture acadêmica única: blueprint dos cursos livres
-- Data: 2026-12-08
--
-- Esta carga é versionada como migration porque representa uma
-- fixture de implantação/teste, não um seed recorrente do reset local.
-- A área Cursos Livres já existe no banco.
-- ============================================================

-- Preserva o ajuste de períodos que existia no seed anterior.
UPDATE public.aca_ciclo
SET quantidade_periodos = CASE id
    WHEN 'e8697234-a0b0-4588-bce6-e9dfd30c3a40'::uuid THEN 1
    WHEN 'bdcff5d4-bf81-45a8-af19-95b2d72770fc'::uuid THEN 2
    ELSE quantidade_periodos
END
WHERE id IN (
    'e8697234-a0b0-4588-bce6-e9dfd30c3a40'::uuid,
    'bdcff5d4-bf81-45a8-af19-95b2d72770fc'::uuid
);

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

    INSERT INTO public.aca_curso (
        id,
        id_entidade,
        id_area,
        nome_curso,
        descricao,
        tipo_modelo,
        projeto_pedagogico,
        vagas_sugeridas
    )
    VALUES
        (
            'c1000000-0000-4000-8000-000000000001'::uuid,
            v_id_entidade,
            v_id_area,
            'Cinema',
            'Formação prática em linguagem cinematográfica, da ideia à finalização.',
            'complexo',
            'Percurso de um semestre com aulas de segunda a sexta-feira.',
            24
        ),
        (
            'c1000000-0000-4000-8000-000000000002'::uuid,
            v_id_entidade,
            v_id_area,
            'Comunicação e Tecnologia',
            'Formação interdisciplinar em jornalismo, comunicação científica, dados e tecnologia.',
            'complexo',
            'Percurso organizado em encontros às terças e quintas-feiras.',
            24
        )
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        id_area = EXCLUDED.id_area,
        nome_curso = EXCLUDED.nome_curso,
        descricao = EXCLUDED.descricao,
        tipo_modelo = EXCLUDED.tipo_modelo,
        projeto_pedagogico = EXCLUDED.projeto_pedagogico,
        vagas_sugeridas = EXCLUDED.vagas_sugeridas;

    INSERT INTO public.aca_componente (
        id,
        id_entidade,
        nome_componente,
        descricao
    )
    VALUES
        ('a1000000-0000-4000-8000-000000000001'::uuid, v_id_entidade, 'Roteiro', 'Ideia, argumento, estrutura e escrita de roteiro.'),
        ('a1000000-0000-4000-8000-000000000002'::uuid, v_id_entidade, 'Produção', 'Planejamento, equipe, orçamento e execução de projetos audiovisuais.'),
        ('a1000000-0000-4000-8000-000000000003'::uuid, v_id_entidade, 'Fotografia', 'Luz, composição, câmera e construção visual.'),
        ('a1000000-0000-4000-8000-000000000004'::uuid, v_id_entidade, 'Direção', 'Decisões criativas e condução do processo cinematográfico.'),
        ('a1000000-0000-4000-8000-000000000005'::uuid, v_id_entidade, 'Edição', 'Montagem, ritmo, continuidade e finalização.'),
        ('a1000000-0000-4000-8000-000000000006'::uuid, v_id_entidade, 'Direção de Arte', 'Cenografia, objetos, figurino e identidade visual da obra.'),
        ('a1000000-0000-4000-8000-000000000007'::uuid, v_id_entidade, 'Direção de Atores', 'Preparação, ensaio e condução de performances.'),
        ('a1000000-0000-4000-8000-000000000008'::uuid, v_id_entidade, 'Som', 'Captação, desenho sonoro, edição e mixagem.'),
        ('a1000000-0000-4000-8000-000000000009'::uuid, v_id_entidade, 'Jornalismo', 'Apuração, reportagem, edição e responsabilidade editorial.'),
        ('a1000000-0000-4000-8000-000000000010'::uuid, v_id_entidade, 'Comunicação Científica', 'Tradução de conhecimento científico para diferentes públicos.'),
        ('a1000000-0000-4000-8000-000000000011'::uuid, v_id_entidade, 'Visualização de Dados', 'Representação visual, narrativa e leitura crítica de dados.'),
        ('a1000000-0000-4000-8000-000000000012'::uuid, v_id_entidade, 'Dados', 'Fundamentos de organização, qualidade e análise de dados.'),
        ('a1000000-0000-4000-8000-000000000013'::uuid, v_id_entidade, 'Ciência de Dados', 'Métodos, modelos e experimentação orientados por dados.'),
        ('a1000000-0000-4000-8000-000000000014'::uuid, v_id_entidade, 'Business Intelligence', 'Indicadores, painéis e apoio à decisão.')
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        nome_componente = EXCLUDED.nome_componente,
        descricao = EXCLUDED.descricao;

    INSERT INTO public.aca_modulo (
        id,
        id_entidade,
        nome_modulo,
        descricao,
        carga_horaria
    )
    VALUES
        (
            'b1000000-0000-4000-8000-000000000001'::uuid,
            v_id_entidade,
            'Cinema: Fundamentos da Linguagem',
            'Roteiro, produção, fotografia e direção.',
            96
        ),
        (
            'b1000000-0000-4000-8000-000000000002'::uuid,
            v_id_entidade,
            'Cinema: Construção e Finalização',
            'Edição, direção de arte, direção de atores e som.',
            80
        ),
        (
            'b1000000-0000-4000-8000-000000000003'::uuid,
            v_id_entidade,
            'Comunicação: Jornalismo e Sociedade',
            'Jornalismo, comunicação científica e visualização de dados.',
            72
        ),
        (
            'b1000000-0000-4000-8000-000000000004'::uuid,
            v_id_entidade,
            'Tecnologia: Dados e Decisão',
            'Dados, ciência de dados e business intelligence.',
            80
        )
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        nome_modulo = EXCLUDED.nome_modulo,
        descricao = EXCLUDED.descricao,
        carga_horaria = EXCLUDED.carga_horaria;

    INSERT INTO public.aca_curso_modulo (
        id,
        id_entidade,
        id_curso,
        id_modulo,
        ordem
    )
    VALUES
        ('e1000000-0000-4000-8000-000000000001'::uuid, v_id_entidade, 'c1000000-0000-4000-8000-000000000001'::uuid, 'b1000000-0000-4000-8000-000000000001'::uuid, 1),
        ('e1000000-0000-4000-8000-000000000002'::uuid, v_id_entidade, 'c1000000-0000-4000-8000-000000000001'::uuid, 'b1000000-0000-4000-8000-000000000002'::uuid, 2),
        ('e1000000-0000-4000-8000-000000000003'::uuid, v_id_entidade, 'c1000000-0000-4000-8000-000000000002'::uuid, 'b1000000-0000-4000-8000-000000000003'::uuid, 1),
        ('e1000000-0000-4000-8000-000000000004'::uuid, v_id_entidade, 'c1000000-0000-4000-8000-000000000002'::uuid, 'b1000000-0000-4000-8000-000000000004'::uuid, 2)
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        id_curso = EXCLUDED.id_curso,
        id_modulo = EXCLUDED.id_modulo,
        ordem = EXCLUDED.ordem;

    INSERT INTO public.aca_modulo_componente (
        id,
        id_entidade,
        id_modulo,
        id_componente,
        carga_horaria,
        ordem,
        obrigatorio
    )
    VALUES
        ('e2000000-0000-4000-8000-000000000001'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000001'::uuid, 'a1000000-0000-4000-8000-000000000001'::uuid, 24, 1, true),
        ('e2000000-0000-4000-8000-000000000002'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000001'::uuid, 'a1000000-0000-4000-8000-000000000002'::uuid, 24, 2, true),
        ('e2000000-0000-4000-8000-000000000003'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000001'::uuid, 'a1000000-0000-4000-8000-000000000003'::uuid, 24, 3, true),
        ('e2000000-0000-4000-8000-000000000004'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000001'::uuid, 'a1000000-0000-4000-8000-000000000004'::uuid, 24, 4, true),
        ('e2000000-0000-4000-8000-000000000005'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000002'::uuid, 'a1000000-0000-4000-8000-000000000005'::uuid, 24, 1, true),
        ('e2000000-0000-4000-8000-000000000006'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000002'::uuid, 'a1000000-0000-4000-8000-000000000006'::uuid, 16, 2, true),
        ('e2000000-0000-4000-8000-000000000007'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000002'::uuid, 'a1000000-0000-4000-8000-000000000007'::uuid, 16, 3, true),
        ('e2000000-0000-4000-8000-000000000008'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000002'::uuid, 'a1000000-0000-4000-8000-000000000008'::uuid, 24, 4, true),
        ('e2000000-0000-4000-8000-000000000009'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000003'::uuid, 'a1000000-0000-4000-8000-000000000009'::uuid, 24, 1, true),
        ('e2000000-0000-4000-8000-000000000010'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000003'::uuid, 'a1000000-0000-4000-8000-000000000010'::uuid, 24, 2, true),
        ('e2000000-0000-4000-8000-000000000011'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000003'::uuid, 'a1000000-0000-4000-8000-000000000011'::uuid, 24, 3, true),
        ('e2000000-0000-4000-8000-000000000012'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000004'::uuid, 'a1000000-0000-4000-8000-000000000012'::uuid, 24, 1, true),
        ('e2000000-0000-4000-8000-000000000013'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000004'::uuid, 'a1000000-0000-4000-8000-000000000013'::uuid, 32, 2, true),
        ('e2000000-0000-4000-8000-000000000014'::uuid, v_id_entidade, 'b1000000-0000-4000-8000-000000000004'::uuid, 'a1000000-0000-4000-8000-000000000014'::uuid, 24, 3, true)
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        id_modulo = EXCLUDED.id_modulo,
        id_componente = EXCLUDED.id_componente,
        carga_horaria = EXCLUDED.carga_horaria,
        ordem = EXCLUDED.ordem,
        obrigatorio = EXCLUDED.obrigatorio;
END;
$$;
