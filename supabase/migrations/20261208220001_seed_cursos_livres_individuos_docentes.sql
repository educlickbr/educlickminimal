-- ============================================================
-- Fixture acadêmica única: indivíduos e docentes dos cursos livres
-- Data: 2026-12-08
--
-- Cria 20 docentes e 40 alunos fictícios (20 por curso). Os dois
-- primeiros alunos do Cinema ficam com e-mail reservado para futura
-- vinculação a Auth; nenhum id_user é criado nesta migration.
-- ============================================================

DO $$
DECLARE
    v_id_entidade UUID := '00ca60ea-6667-482d-8a96-09b877707b08'::uuid;
BEGIN
    -- Pessoas fictícias: docentes.
    INSERT INTO public.user_expandido AS ue (id, id_user, email, nome_completo)
    VALUES
        ('d7000000-0000-4000-8000-000000000001'::uuid, NULL, NULL, 'Ariane Bazin'),
        ('d7000000-0000-4000-8000-000000000002'::uuid, NULL, NULL, 'Dante Rocha'),
        ('d7000000-0000-4000-8000-000000000003'::uuid, NULL, NULL, 'Nélio Murnau'),
        ('d7000000-0000-4000-8000-000000000004'::uuid, NULL, NULL, 'Lúcia Varda'),
        ('d7000000-0000-4000-8000-000000000005'::uuid, NULL, NULL, 'Otávio Kubrick'),
        ('d7000000-0000-4000-8000-000000000006'::uuid, NULL, NULL, 'Marta Tarkovski'),
        ('d7000000-0000-4000-8000-000000000007'::uuid, NULL, NULL, 'Bruno Fellini'),
        ('d7000000-0000-4000-8000-000000000008'::uuid, NULL, NULL, 'Cora Bergman'),
        ('d7000000-0000-4000-8000-000000000009'::uuid, NULL, NULL, 'Ivo Glauber'),
        ('d7000000-0000-4000-8000-000000000010'::uuid, NULL, NULL, 'Nina Akerman'),
        ('d7000000-0000-4000-8000-000000000011'::uuid, NULL, NULL, 'Ada Campos'),
        ('d7000000-0000-4000-8000-000000000012'::uuid, NULL, NULL, 'Niels Azevedo'),
        ('d7000000-0000-4000-8000-000000000013'::uuid, NULL, NULL, 'Lise Carvalho'),
        ('d7000000-0000-4000-8000-000000000014'::uuid, NULL, NULL, 'Alan Moreira'),
        ('d7000000-0000-4000-8000-000000000015'::uuid, NULL, NULL, 'Rosalind Ferreira'),
        ('d7000000-0000-4000-8000-000000000016'::uuid, NULL, NULL, 'Sofia Newton'),
        ('d7000000-0000-4000-8000-000000000017'::uuid, NULL, NULL, 'Irene Feynman'),
        ('d7000000-0000-4000-8000-000000000018'::uuid, NULL, NULL, 'Maya Faraday'),
        ('d7000000-0000-4000-8000-000000000019'::uuid, NULL, NULL, 'Carlota Turing'),
        ('d7000000-0000-4000-8000-000000000020'::uuid, NULL, NULL, 'Amélia Sagan'),
        -- Alunos de Cinema; os dois primeiros serão vinculados a Auth depois.
        ('d8000000-0000-4000-8000-000000000001'::uuid, NULL, 'marina.alencar.cinema@example.test', 'Marina Alencar'),
        ('d8000000-0000-4000-8000-000000000002'::uuid, NULL, 'caio.verissimo.cinema@example.test', 'Caio Veríssimo'),
        ('d8000000-0000-4000-8000-000000000003'::uuid, NULL, NULL, 'Lídia Andrade'),
        ('d8000000-0000-4000-8000-000000000004'::uuid, NULL, NULL, 'Tomás de Assis'),
        ('d8000000-0000-4000-8000-000000000005'::uuid, NULL, NULL, 'Cecília Nogueira'),
        ('d8000000-0000-4000-8000-000000000006'::uuid, NULL, NULL, 'Bento Drummond'),
        ('d8000000-0000-4000-8000-000000000007'::uuid, NULL, NULL, 'Helena Lispector'),
        ('d8000000-0000-4000-8000-000000000008'::uuid, NULL, NULL, 'Raul Amado'),
        ('d8000000-0000-4000-8000-000000000009'::uuid, NULL, NULL, 'Elisa Rosa'),
        ('d8000000-0000-4000-8000-000000000010'::uuid, NULL, NULL, 'Augusto Quintana'),
        ('d8000000-0000-4000-8000-000000000011'::uuid, NULL, NULL, 'Íris Bandeira'),
        ('d8000000-0000-4000-8000-000000000012'::uuid, NULL, NULL, 'Vicente Lobato'),
        ('d8000000-0000-4000-8000-000000000013'::uuid, NULL, NULL, 'Clara Meireles'),
        ('d8000000-0000-4000-8000-000000000014'::uuid, NULL, NULL, 'Otávio Suassuna'),
        ('d8000000-0000-4000-8000-000000000015'::uuid, NULL, NULL, 'Nina Tavares'),
        ('d8000000-0000-4000-8000-000000000016'::uuid, NULL, NULL, 'Davi Guimarães'),
        ('d8000000-0000-4000-8000-000000000017'::uuid, NULL, NULL, 'Laura Rangel'),
        ('d8000000-0000-4000-8000-000000000018'::uuid, NULL, NULL, 'Miguel Saramago'),
        ('d8000000-0000-4000-8000-000000000019'::uuid, NULL, NULL, 'Beatriz Fagundes'),
        ('d8000000-0000-4000-8000-000000000020'::uuid, NULL, NULL, 'João Cabral'),
        -- Alunos de Comunicação e Tecnologia.
        ('d8000000-0000-4000-8000-000000000021'::uuid, NULL, NULL, 'Ada Moreira'),
        ('d8000000-0000-4000-8000-000000000022'::uuid, NULL, NULL, 'Carlota Darwin'),
        ('d8000000-0000-4000-8000-000000000023'::uuid, NULL, NULL, 'Niels Azevedo Filho'),
        ('d8000000-0000-4000-8000-000000000024'::uuid, NULL, NULL, 'Lise Carvalho Lima'),
        ('d8000000-0000-4000-8000-000000000025'::uuid, NULL, NULL, 'Sofia Newton Alves'),
        ('d8000000-0000-4000-8000-000000000026'::uuid, NULL, NULL, 'Otto Meitner'),
        ('d8000000-0000-4000-8000-000000000027'::uuid, NULL, NULL, 'Rosalind Ferreira'),
        ('d8000000-0000-4000-8000-000000000028'::uuid, NULL, NULL, 'Alan Campos'),
        ('d8000000-0000-4000-8000-000000000029'::uuid, NULL, NULL, 'Cecília Turing'),
        ('d8000000-0000-4000-8000-000000000030'::uuid, NULL, NULL, 'Milton Noether'),
        ('d8000000-0000-4000-8000-000000000031'::uuid, NULL, NULL, 'Irene Feynman'),
        ('d8000000-0000-4000-8000-000000000032'::uuid, NULL, NULL, 'Jorge Euler'),
        ('d8000000-0000-4000-8000-000000000033'::uuid, NULL, NULL, 'Maya Faraday'),
        ('d8000000-0000-4000-8000-000000000034'::uuid, NULL, NULL, 'Paulo Hubble'),
        ('d8000000-0000-4000-8000-000000000035'::uuid, NULL, NULL, 'Elena Pasteur'),
        ('d8000000-0000-4000-8000-000000000036'::uuid, NULL, NULL, 'Rui Bohr'),
        ('d8000000-0000-4000-8000-000000000037'::uuid, NULL, NULL, 'Clara Galilei'),
        ('d8000000-0000-4000-8000-000000000038'::uuid, NULL, NULL, 'Dora Franklin'),
        ('d8000000-0000-4000-8000-000000000039'::uuid, NULL, NULL, 'Henrique Tesla'),
        ('d8000000-0000-4000-8000-000000000040'::uuid, NULL, NULL, 'Amélia Sagan Ramos')
    ON CONFLICT (id) DO UPDATE SET
        id_user = COALESCE(ue.id_user, EXCLUDED.id_user),
        email = EXCLUDED.email,
        nome_completo = EXCLUDED.nome_completo;

    -- Cadastro acadêmico dos docentes.
    INSERT INTO public.aca_docente (
        id,
        id_entidade,
        id_user_expandido,
        ativo,
        valor_hora_aula
    )
    SELECT
        format('d9000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid,
        v_id_entidade,
        format('d7000000-0000-4000-8000-%s', lpad(n::text, 12, '0'))::uuid,
        true,
        CASE WHEN n <= 10 THEN 18000 ELSE 21000 END
    FROM generate_series(1, 20) AS s(n)
    ON CONFLICT (id) DO UPDATE SET
        id_entidade = EXCLUDED.id_entidade,
        id_user_expandido = EXCLUDED.id_user_expandido,
        ativo = EXCLUDED.ativo,
        valor_hora_aula = EXCLUDED.valor_hora_aula;

    -- Elegibilidade docente por componente.
    INSERT INTO public.aca_docente_vinculo (
        id,
        id_docente,
        id_componente,
        elegivel
    )
    VALUES
        ('da000000-0000-4000-8000-000000000001'::uuid, 'd9000000-0000-4000-8000-000000000001'::uuid, 'a1000000-0000-4000-8000-000000000001'::uuid, true),
        ('da000000-0000-4000-8000-000000000002'::uuid, 'd9000000-0000-4000-8000-000000000002'::uuid, 'a1000000-0000-4000-8000-000000000002'::uuid, true),
        ('da000000-0000-4000-8000-000000000003'::uuid, 'd9000000-0000-4000-8000-000000000003'::uuid, 'a1000000-0000-4000-8000-000000000003'::uuid, true),
        ('da000000-0000-4000-8000-000000000004'::uuid, 'd9000000-0000-4000-8000-000000000004'::uuid, 'a1000000-0000-4000-8000-000000000004'::uuid, true),
        ('da000000-0000-4000-8000-000000000005'::uuid, 'd9000000-0000-4000-8000-000000000005'::uuid, 'a1000000-0000-4000-8000-000000000005'::uuid, true),
        ('da000000-0000-4000-8000-000000000006'::uuid, 'd9000000-0000-4000-8000-000000000006'::uuid, 'a1000000-0000-4000-8000-000000000006'::uuid, true),
        ('da000000-0000-4000-8000-000000000007'::uuid, 'd9000000-0000-4000-8000-000000000007'::uuid, 'a1000000-0000-4000-8000-000000000007'::uuid, true),
        ('da000000-0000-4000-8000-000000000008'::uuid, 'd9000000-0000-4000-8000-000000000008'::uuid, 'a1000000-0000-4000-8000-000000000008'::uuid, true),
        ('da000000-0000-4000-8000-000000000009'::uuid, 'd9000000-0000-4000-8000-000000000009'::uuid, 'a1000000-0000-4000-8000-000000000001'::uuid, true),
        ('da000000-0000-4000-8000-000000000010'::uuid, 'd9000000-0000-4000-8000-000000000010'::uuid, 'a1000000-0000-4000-8000-000000000002'::uuid, true),
        ('da000000-0000-4000-8000-000000000011'::uuid, 'd9000000-0000-4000-8000-000000000011'::uuid, 'a1000000-0000-4000-8000-000000000009'::uuid, true),
        ('da000000-0000-4000-8000-000000000012'::uuid, 'd9000000-0000-4000-8000-000000000012'::uuid, 'a1000000-0000-4000-8000-000000000010'::uuid, true),
        ('da000000-0000-4000-8000-000000000013'::uuid, 'd9000000-0000-4000-8000-000000000013'::uuid, 'a1000000-0000-4000-8000-000000000011'::uuid, true),
        ('da000000-0000-4000-8000-000000000014'::uuid, 'd9000000-0000-4000-8000-000000000014'::uuid, 'a1000000-0000-4000-8000-000000000012'::uuid, true),
        ('da000000-0000-4000-8000-000000000015'::uuid, 'd9000000-0000-4000-8000-000000000015'::uuid, 'a1000000-0000-4000-8000-000000000013'::uuid, true),
        ('da000000-0000-4000-8000-000000000016'::uuid, 'd9000000-0000-4000-8000-000000000016'::uuid, 'a1000000-0000-4000-8000-000000000014'::uuid, true),
        ('da000000-0000-4000-8000-000000000017'::uuid, 'd9000000-0000-4000-8000-000000000017'::uuid, 'a1000000-0000-4000-8000-000000000009'::uuid, true),
        ('da000000-0000-4000-8000-000000000018'::uuid, 'd9000000-0000-4000-8000-000000000018'::uuid, 'a1000000-0000-4000-8000-000000000010'::uuid, true),
        ('da000000-0000-4000-8000-000000000019'::uuid, 'd9000000-0000-4000-8000-000000000019'::uuid, 'a1000000-0000-4000-8000-000000000011'::uuid, true),
        ('da000000-0000-4000-8000-000000000020'::uuid, 'd9000000-0000-4000-8000-000000000020'::uuid, 'a1000000-0000-4000-8000-000000000012'::uuid, true)
    ON CONFLICT (id) DO UPDATE SET
        id_docente = EXCLUDED.id_docente,
        id_componente = EXCLUDED.id_componente,
        elegivel = EXCLUDED.elegivel;

    -- Atribuição titular/substituta/auxiliar por componente e ciclo.
    INSERT INTO public.aca_docente_modulo_componente_ciclo (
        id,
        id_ciclo,
        id_modulo_componente,
        id_docente,
        tipo
    )
    VALUES
        ('db000000-0000-4000-8000-000000000001'::uuid, 'd4000000-0000-4000-8000-000000000001'::uuid, 'e2000000-0000-4000-8000-000000000001'::uuid, 'd9000000-0000-4000-8000-000000000001'::uuid, 'titular'),
        ('db000000-0000-4000-8000-000000000002'::uuid, 'd4000000-0000-4000-8000-000000000001'::uuid, 'e2000000-0000-4000-8000-000000000002'::uuid, 'd9000000-0000-4000-8000-000000000002'::uuid, 'titular'),
        ('db000000-0000-4000-8000-000000000003'::uuid, 'd4000000-0000-4000-8000-000000000001'::uuid, 'e2000000-0000-4000-8000-000000000003'::uuid, 'd9000000-0000-4000-8000-000000000003'::uuid, 'titular'),
        ('db000000-0000-4000-8000-000000000004'::uuid, 'd4000000-0000-4000-8000-000000000001'::uuid, 'e2000000-0000-4000-8000-000000000004'::uuid, 'd9000000-0000-4000-8000-000000000004'::uuid, 'substituto'),
        ('db000000-0000-4000-8000-000000000005'::uuid, 'd4000000-0000-4000-8000-000000000002'::uuid, 'e2000000-0000-4000-8000-000000000005'::uuid, 'd9000000-0000-4000-8000-000000000005'::uuid, 'titular'),
        ('db000000-0000-4000-8000-000000000006'::uuid, 'd4000000-0000-4000-8000-000000000002'::uuid, 'e2000000-0000-4000-8000-000000000006'::uuid, 'd9000000-0000-4000-8000-000000000006'::uuid, 'titular'),
        ('db000000-0000-4000-8000-000000000007'::uuid, 'd4000000-0000-4000-8000-000000000002'::uuid, 'e2000000-0000-4000-8000-000000000007'::uuid, 'd9000000-0000-4000-8000-000000000007'::uuid, 'titular'),
        ('db000000-0000-4000-8000-000000000008'::uuid, 'd4000000-0000-4000-8000-000000000002'::uuid, 'e2000000-0000-4000-8000-000000000008'::uuid, 'd9000000-0000-4000-8000-000000000008'::uuid, 'substituto'),
        ('db000000-0000-4000-8000-000000000009'::uuid, 'd4000000-0000-4000-8000-000000000003'::uuid, 'e2000000-0000-4000-8000-000000000009'::uuid, 'd9000000-0000-4000-8000-000000000011'::uuid, 'titular'),
        ('db000000-0000-4000-8000-000000000010'::uuid, 'd4000000-0000-4000-8000-000000000003'::uuid, 'e2000000-0000-4000-8000-000000000010'::uuid, 'd9000000-0000-4000-8000-000000000012'::uuid, 'titular'),
        ('db000000-0000-4000-8000-000000000011'::uuid, 'd4000000-0000-4000-8000-000000000003'::uuid, 'e2000000-0000-4000-8000-000000000011'::uuid, 'd9000000-0000-4000-8000-000000000013'::uuid, 'auxiliar'),
        ('db000000-0000-4000-8000-000000000012'::uuid, 'd4000000-0000-4000-8000-000000000004'::uuid, 'e2000000-0000-4000-8000-000000000012'::uuid, 'd9000000-0000-4000-8000-000000000014'::uuid, 'titular'),
        ('db000000-0000-4000-8000-000000000013'::uuid, 'd4000000-0000-4000-8000-000000000004'::uuid, 'e2000000-0000-4000-8000-000000000013'::uuid, 'd9000000-0000-4000-8000-000000000015'::uuid, 'titular'),
        ('db000000-0000-4000-8000-000000000014'::uuid, 'd4000000-0000-4000-8000-000000000004'::uuid, 'e2000000-0000-4000-8000-000000000014'::uuid, 'd9000000-0000-4000-8000-000000000016'::uuid, 'substituto')
    ON CONFLICT (id) DO UPDATE SET
        id_ciclo = EXCLUDED.id_ciclo,
        id_modulo_componente = EXCLUDED.id_modulo_componente,
        id_docente = EXCLUDED.id_docente,
        tipo = EXCLUDED.tipo;
END;
$$;
