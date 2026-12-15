-- Estrutura inicial de avaliação: configuração reutilizável e aplicação por ciclo.
-- Sem RPCs ou acesso de aplicação nesta fase. RLS permanece deny-by-default.
BEGIN;

CREATE TABLE public.avl_pacote (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_entidade uuid NOT NULL REFERENCES public.user_entidades(id),
    nome text NOT NULL CHECK (btrim(nome) <> ''),
    descricao text,
    nota_minima numeric NOT NULL DEFAULT 0,
    nota_maxima numeric NOT NULL DEFAULT 10,
    casas_decimais smallint NOT NULL DEFAULT 2 CHECK (casas_decimais BETWEEN 0 AND 6),
    status text NOT NULL DEFAULT 'rascunho' CHECK (status IN ('rascunho', 'ativo', 'encerrado')),
    criado_por uuid REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    modificado_por uuid REFERENCES public.user_expandido(id),
    modificado_em timestamptz NOT NULL DEFAULT now(),
    CHECK (nota_maxima > nota_minima)
);

CREATE TABLE public.avl_pacote_ciclo (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pacote uuid NOT NULL REFERENCES public.avl_pacote(id),
    id_ciclo_programa uuid NOT NULL REFERENCES public.aca_ciclo_programa(id),
    ativo boolean NOT NULL DEFAULT true,
    criado_por uuid REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    modificado_por uuid REFERENCES public.user_expandido(id),
    modificado_em timestamptz NOT NULL DEFAULT now(),
    UNIQUE (id_pacote, id_ciclo_programa), UNIQUE (id, id_pacote)
);

-- Etapa avaliativa é uma posição no modelo, não uma janela do calendário.
-- Um pacote sem etapas admite grupos diretamente vinculados ao pacote.
CREATE TABLE public.avl_etapa (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pacote uuid NOT NULL REFERENCES public.avl_pacote(id),
    nome text NOT NULL CHECK (btrim(nome) <> ''),
    peso numeric NOT NULL DEFAULT 1 CHECK (peso > 0),
    ordem integer NOT NULL DEFAULT 0 CHECK (ordem >= 0),
    ativo boolean NOT NULL DEFAULT true,
    criado_por uuid REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    modificado_por uuid REFERENCES public.user_expandido(id),
    modificado_em timestamptz NOT NULL DEFAULT now(),
    UNIQUE (id, id_pacote)
);

CREATE TABLE public.avl_etapa_ciclo (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pacote uuid NOT NULL REFERENCES public.avl_pacote(id),
    id_pacote_ciclo uuid NOT NULL,
    id_etapa uuid NOT NULL,
    id_ciclo_etapa uuid NOT NULL REFERENCES public.aca_ciclo_etapa(id),
    criado_por uuid REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    modificado_por uuid REFERENCES public.user_expandido(id),
    modificado_em timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (id_pacote_ciclo, id_pacote) REFERENCES public.avl_pacote_ciclo(id, id_pacote),
    FOREIGN KEY (id_etapa, id_pacote) REFERENCES public.avl_etapa(id, id_pacote),
    UNIQUE (id_pacote_ciclo, id_etapa), UNIQUE (id_pacote_ciclo, id_ciclo_etapa)
);

CREATE TABLE public.avl_grupo (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pacote uuid NOT NULL REFERENCES public.avl_pacote(id),
    id_etapa uuid,
    nome text NOT NULL CHECK (btrim(nome) <> ''),
    descricao text,
    peso numeric NOT NULL DEFAULT 1 CHECK (peso > 0),
    ordem integer NOT NULL DEFAULT 0 CHECK (ordem >= 0),
    ativo boolean NOT NULL DEFAULT true,
    criado_por uuid REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    modificado_por uuid REFERENCES public.user_expandido(id),
    modificado_em timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (id_etapa, id_pacote) REFERENCES public.avl_etapa(id, id_pacote),
    UNIQUE (id, id_pacote)
);

CREATE TABLE public.avl_item (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pacote uuid NOT NULL REFERENCES public.avl_pacote(id),
    id_grupo uuid,
    id_avaliacao_lms uuid NOT NULL REFERENCES public.lms_avaliacao(id),
    nome text NOT NULL CHECK (btrim(nome) <> ''),
    tipo text NOT NULL CHECK (tipo IN ('regular', 'substitutiva', 'recuperacao', 'compensacao')),
    peso numeric CHECK (peso > 0),
    nota_origem_minima numeric,
    nota_origem_maxima numeric,
    politica_tentativa text CHECK (politica_tentativa IN ('ultima_corrigida', 'maior_nota')),
    ordem integer NOT NULL DEFAULT 0 CHECK (ordem >= 0),
    ativo boolean NOT NULL DEFAULT true,
    criado_por uuid REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    modificado_por uuid REFERENCES public.user_expandido(id),
    modificado_em timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (id_grupo, id_pacote) REFERENCES public.avl_grupo(id, id_pacote),
    CHECK ((tipo = 'regular' AND id_grupo IS NOT NULL AND peso IS NOT NULL) OR (tipo <> 'regular' AND peso IS NULL)),
    CHECK ((nota_origem_minima IS NULL AND nota_origem_maxima IS NULL) OR (nota_origem_minima IS NOT NULL AND nota_origem_maxima IS NOT NULL AND nota_origem_maxima > nota_origem_minima)),
    UNIQUE (id, id_pacote)
);

CREATE TABLE public.avl_item_ciclo (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pacote uuid NOT NULL REFERENCES public.avl_pacote(id),
    id_pacote_ciclo uuid NOT NULL,
    id_item uuid NOT NULL,
    id_conteudo_operacional uuid NOT NULL REFERENCES public.lms_conteudo_operacional(id),
    criado_por uuid REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    modificado_por uuid REFERENCES public.user_expandido(id),
    modificado_em timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (id_pacote_ciclo, id_pacote) REFERENCES public.avl_pacote_ciclo(id, id_pacote),
    FOREIGN KEY (id_item, id_pacote) REFERENCES public.avl_item(id, id_pacote),
    UNIQUE (id_pacote_ciclo, id_item)
);

CREATE TABLE public.avl_regra (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pacote uuid NOT NULL REFERENCES public.avl_pacote(id),
    id_item_origem uuid NOT NULL,
    nome text NOT NULL CHECK (btrim(nome) <> ''),
    operacao text NOT NULL CHECK (operacao IN ('substituir', 'media', 'maior_nota', 'acrescentar')),
    modo_alvo text,
    condicao text,
    peso_resultado_anterior numeric CHECK (peso_resultado_anterior > 0),
    peso_nota_origem numeric CHECK (peso_nota_origem > 0),
    limite_acrescimo numeric CHECK (limite_acrescimo >= 0),
    teto_resultado numeric,
    ordem_aplicacao integer NOT NULL DEFAULT 0 CHECK (ordem_aplicacao >= 0),
    ativo boolean NOT NULL DEFAULT true,
    criado_por uuid REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    modificado_por uuid REFERENCES public.user_expandido(id),
    modificado_em timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (id_item_origem, id_pacote) REFERENCES public.avl_item(id, id_pacote),
    UNIQUE (id, id_pacote)
);

CREATE TABLE public.avl_regra_alvo (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pacote uuid NOT NULL REFERENCES public.avl_pacote(id),
    id_regra uuid NOT NULL,
    tipo_alvo text NOT NULL CHECK (tipo_alvo IN ('pacote', 'etapa', 'grupo', 'item')),
    id_etapa_alvo uuid,
    id_grupo_alvo uuid,
    id_item_alvo uuid,
    criado_por uuid REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (id_regra, id_pacote) REFERENCES public.avl_regra(id, id_pacote),
    FOREIGN KEY (id_etapa_alvo, id_pacote) REFERENCES public.avl_etapa(id, id_pacote),
    FOREIGN KEY (id_grupo_alvo, id_pacote) REFERENCES public.avl_grupo(id, id_pacote),
    FOREIGN KEY (id_item_alvo, id_pacote) REFERENCES public.avl_item(id, id_pacote),
    CHECK ((tipo_alvo = 'pacote' AND id_etapa_alvo IS NULL AND id_grupo_alvo IS NULL AND id_item_alvo IS NULL)
        OR (tipo_alvo = 'etapa' AND id_etapa_alvo IS NOT NULL AND id_grupo_alvo IS NULL AND id_item_alvo IS NULL)
        OR (tipo_alvo = 'grupo' AND id_etapa_alvo IS NULL AND id_grupo_alvo IS NOT NULL AND id_item_alvo IS NULL)
        OR (tipo_alvo = 'item' AND id_etapa_alvo IS NULL AND id_grupo_alvo IS NULL AND id_item_alvo IS NOT NULL)),
    UNIQUE (id, id_regra, id_pacote)
);

CREATE TABLE public.avl_decisao_aluno (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pacote uuid NOT NULL REFERENCES public.avl_pacote(id),
    id_pacote_ciclo uuid NOT NULL,
    id_regra uuid NOT NULL,
    id_regra_alvo uuid NOT NULL,
    id_matricula uuid NOT NULL REFERENCES public.aca_matricula(id),
    id_submissao uuid REFERENCES public.lms_submissao_avaliacao(id),
    observacao text,
    criado_por uuid REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    modificado_por uuid REFERENCES public.user_expandido(id),
    modificado_em timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (id_pacote_ciclo, id_pacote) REFERENCES public.avl_pacote_ciclo(id, id_pacote),
    FOREIGN KEY (id_regra_alvo, id_regra, id_pacote) REFERENCES public.avl_regra_alvo(id, id_regra, id_pacote)
);

CREATE TABLE public.avl_resultado (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pacote uuid NOT NULL REFERENCES public.avl_pacote(id),
    id_pacote_ciclo uuid NOT NULL,
    id_matricula uuid NOT NULL REFERENCES public.aca_matricula(id),
    situacao text NOT NULL DEFAULT 'pendente' CHECK (situacao IN ('pendente', 'parcial', 'concluido')),
    nota_base numeric,
    nota_final numeric,
    memoria_calculo jsonb,
    calculado_em timestamptz,
    criado_por uuid REFERENCES public.user_expandido(id),
    criado_em timestamptz NOT NULL DEFAULT now(),
    modificado_por uuid REFERENCES public.user_expandido(id),
    modificado_em timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (id_pacote_ciclo, id_pacote) REFERENCES public.avl_pacote_ciclo(id, id_pacote),
    UNIQUE (id_pacote_ciclo, id_matricula)
);

CREATE INDEX avl_pacote_entidade_idx ON public.avl_pacote(id_entidade);
CREATE INDEX avl_pacote_ciclo_ciclo_idx ON public.avl_pacote_ciclo(id_ciclo_programa);
CREATE INDEX avl_etapa_pacote_idx ON public.avl_etapa(id_pacote);
CREATE INDEX avl_etapa_ciclo_etapa_academica_idx ON public.avl_etapa_ciclo(id_ciclo_etapa);
CREATE INDEX avl_grupo_etapa_idx ON public.avl_grupo(id_etapa);
CREATE INDEX avl_item_grupo_idx ON public.avl_item(id_grupo);
CREATE INDEX avl_item_questionario_idx ON public.avl_item(id_avaliacao_lms);
CREATE INDEX avl_item_ciclo_operacional_idx ON public.avl_item_ciclo(id_conteudo_operacional);
CREATE INDEX avl_regra_item_idx ON public.avl_regra(id_item_origem);
CREATE INDEX avl_regra_alvo_regra_idx ON public.avl_regra_alvo(id_regra);
CREATE INDEX avl_decisao_matricula_idx ON public.avl_decisao_aluno(id_matricula);
CREATE INDEX avl_resultado_matricula_idx ON public.avl_resultado(id_matricula);

ALTER TABLE public.avl_pacote ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.avl_pacote_ciclo ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.avl_etapa ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.avl_etapa_ciclo ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.avl_grupo ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.avl_item ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.avl_item_ciclo ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.avl_regra ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.avl_regra_alvo ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.avl_decisao_aluno ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.avl_resultado ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.avl_pacote, public.avl_pacote_ciclo, public.avl_etapa, public.avl_etapa_ciclo,
    public.avl_grupo, public.avl_item, public.avl_item_ciclo, public.avl_regra, public.avl_regra_alvo,
    public.avl_decisao_aluno, public.avl_resultado FROM PUBLIC, anon, authenticated;

-- Antes de liberar acesso: validar entidade/ciclo/programa, etapa acadêmica,
-- conteúdo operacional e submissão, além de regras e histórico de resultados.
COMMIT;
