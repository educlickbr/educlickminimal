-- Fixture complementar para o contrato do aluno por ciclo.
-- Executar apenas após fixture.sql + fixture_contexto.sql, em banco descartável.
-- Intencionalmente não cria aca_curso_modulo: a RPC do aluno não pode depender
-- dessa relação administrativa.

CREATE TABLE public.aca_curso (
    id uuid PRIMARY KEY,
    id_entidade uuid,
    nome_curso text
);

CREATE TABLE public.aca_area (
    id uuid PRIMARY KEY,
    id_entidade uuid,
    nome_area text
);

CREATE TABLE public.aca_programa (
    id uuid PRIMARY KEY,
    id_entidade uuid,
    id_curso uuid,
    id_area uuid,
    descricao text
);

CREATE TABLE public.aca_modulo (
    id uuid PRIMARY KEY,
    id_entidade uuid,
    nome_modulo text
);

CREATE TABLE public.aca_componente (
    id uuid PRIMARY KEY,
    id_entidade uuid,
    nome_componente text
);

CREATE TABLE public.aca_modulo_componente (
    id uuid PRIMARY KEY,
    id_entidade uuid,
    id_modulo uuid,
    id_componente uuid,
    ordem integer
);

CREATE TABLE public.aca_ciclo (
    id uuid PRIMARY KEY,
    id_entidade uuid,
    id_modulo uuid,
    descricao text,
    data_ini date,
    data_fim date
);

-- aca_ciclo_programa e aca_calendario já existem na fixture base; apenas
-- completamos a coluna de entidade usada pelo contrato atual.
ALTER TABLE public.aca_matricula
    ADD COLUMN status text DEFAULT 'ativa';

ALTER TABLE public.aca_ciclo_programa
    ADD COLUMN id uuid,
    ADD COLUMN id_entidade uuid;

ALTER TABLE public.aca_calendario
    ADD COLUMN dt_hora_ini timestamptz,
    ADD COLUMN id_entidade uuid;

INSERT INTO public.aca_curso (id, id_entidade, nome_curso)
VALUES ('10000000-0000-4000-8000-000000000001', '00000000-0000-0000-0000-000000000001', 'Curso de contexto');

INSERT INTO public.aca_area (id, id_entidade, nome_area)
VALUES ('10000000-0000-4000-8000-000000000002', '00000000-0000-0000-0000-000000000001', 'Área de contexto');

INSERT INTO public.aca_programa (id, id_entidade, id_curso, id_area, descricao)
VALUES ('00000000-0000-0000-0000-000000000007', '00000000-0000-0000-0000-000000000001', '10000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000002', 'Programa de contexto');

INSERT INTO public.aca_modulo (id, id_entidade, nome_modulo)
VALUES ('10000000-0000-4000-8000-000000000010', '00000000-0000-0000-0000-000000000001', 'Módulo compartilhado');

INSERT INTO public.aca_componente (id, id_entidade, nome_componente)
VALUES ('10000000-0000-4000-8000-000000000020', '00000000-0000-0000-0000-000000000001', 'Componente de contexto');

INSERT INTO public.aca_modulo_componente (id, id_entidade, id_modulo, id_componente, ordem)
VALUES ('10000000-0000-4000-8000-000000000021', '00000000-0000-0000-0000-000000000001', '10000000-0000-4000-8000-000000000010', '10000000-0000-4000-8000-000000000020', 1);

INSERT INTO public.aca_ciclo (id, id_entidade, id_modulo, descricao, data_ini, data_fim)
VALUES
    ('10000000-0000-4000-8000-000000000030', '00000000-0000-0000-0000-000000000001', '10000000-0000-4000-8000-000000000010', 'Ciclo 1', DATE '2026-08-01', DATE '2026-08-31'),
    ('10000000-0000-4000-8000-000000000031', '00000000-0000-0000-0000-000000000001', '10000000-0000-4000-8000-000000000010', 'Ciclo 2', DATE '2026-09-01', DATE '2026-09-30');

INSERT INTO public.aca_ciclo_programa (id, id_entidade, id_ciclo, id_programa)
VALUES
    ('10000000-0000-4000-8000-000000000040', '00000000-0000-0000-0000-000000000001', '10000000-0000-4000-8000-000000000030', '00000000-0000-0000-0000-000000000007'),
    ('10000000-0000-4000-8000-000000000041', '00000000-0000-0000-0000-000000000001', '10000000-0000-4000-8000-000000000031', '00000000-0000-0000-0000-000000000007');

INSERT INTO public.aca_calendario (id, id_ciclo, dt_hora_ini, id_entidade)
VALUES
    ('10000000-0000-4000-8000-000000000050', '10000000-0000-4000-8000-000000000030', TIMESTAMPTZ '2026-08-10 18:00:00-03', '00000000-0000-0000-0000-000000000001'),
    ('10000000-0000-4000-8000-000000000051', '10000000-0000-4000-8000-000000000031', TIMESTAMPTZ '2026-09-10 18:00:00-03', '00000000-0000-0000-0000-000000000001');

INSERT INTO public.lms_conteudo (id, id_entidade, titulo, tipo, descricao)
VALUES
    ('10000000-0000-4000-8000-000000000101', '00000000-0000-0000-0000-000000000001', 'Material herdado do módulo', 'material', 'Distribuído no blueprint do módulo.'),
    ('10000000-0000-4000-8000-000000000102', '00000000-0000-0000-0000-000000000001', 'Apenas ciclo 1', 'material', 'Injetado somente no primeiro ciclo.');

INSERT INTO public.lms_distribuicao (id_conteudo, id_entidade, id_modulo)
VALUES ('10000000-0000-4000-8000-000000000101', '00000000-0000-0000-0000-000000000001', '10000000-0000-4000-8000-000000000010');

INSERT INTO public.lms_conteudo_operacional (
    id, id_conteudo, id_entidade, id_programa, id_ciclo, ativo
)
VALUES (
    '10000000-0000-4000-8000-000000000111',
    '10000000-0000-4000-8000-000000000102',
    '00000000-0000-0000-0000-000000000001',
    '00000000-0000-0000-0000-000000000007',
    '10000000-0000-4000-8000-000000000030',
    true
);
