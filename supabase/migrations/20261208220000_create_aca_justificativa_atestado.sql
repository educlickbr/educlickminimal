-- ============================================================================
-- Justificativas e atestados do aluno
--
-- A solicitação pertence ao aluno (user_expandido), não a uma matrícula.
-- Uma solicitação pode afetar várias matrículas e vários registros do diário.
-- O vínculo individual com o diário fica em
-- aca_justificativa_atestado_diario, uma linha por aca_diario.
-- ============================================================================

CREATE TABLE public.aca_justificativa_atestado (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_entidade UUID NOT NULL
        REFERENCES public.user_entidades(id) ON DELETE CASCADE,
    id_aluno UUID NOT NULL
        REFERENCES public.user_expandido(id) ON DELETE RESTRICT,

    tipo TEXT NOT NULL DEFAULT 'justificativa'
        CONSTRAINT aca_justificativa_atestado_tipo_check
            CHECK (tipo IN ('justificativa', 'atestado')),
    modalidade_atestado TEXT NOT NULL DEFAULT 'dias'
        CONSTRAINT aca_justificativa_atestado_modalidade_check
            CHECK (modalidade_atestado IN ('dias', 'horas')),

    -- O intervalo é semiaberto: [inicio_em, fim_em).
    -- Para um afastamento de dias inteiros, o BFF/RPC envia os limites
    -- do primeiro dia e do dia seguinte ao último, no fuso da entidade.
    inicio_em TIMESTAMPTZ NOT NULL,
    fim_em TIMESTAMPTZ NOT NULL,

    motivo TEXT NOT NULL
        CONSTRAINT aca_justificativa_atestado_motivo_check
            CHECK (length(btrim(motivo)) > 0),
    status TEXT NOT NULL DEFAULT 'aguardando'
        CONSTRAINT aca_justificativa_atestado_status_check
            CHECK (status IN ('aguardando', 'aprovada', 'rejeitada', 'cancelada')),
    observacao_admin TEXT NULL,

    criado_por UUID NOT NULL REFERENCES public.user_expandido(id),
    criado_em TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    modificado_por UUID NOT NULL REFERENCES public.user_expandido(id),
    modificado_em TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    analisado_por UUID NULL REFERENCES public.user_expandido(id),
    analisado_em TIMESTAMPTZ NULL,
    idempotency_key TEXT NULL,

    CONSTRAINT aca_justificativa_atestado_intervalo_check
        CHECK (fim_em > inicio_em),
    CONSTRAINT aca_justificativa_atestado_horas_check
        CHECK (
            modalidade_atestado = 'dias'
            OR (
                tipo = 'atestado'
                AND modalidade_atestado = 'horas'
                AND (inicio_em AT TIME ZONE 'America/Sao_Paulo')::date
                    = (fim_em AT TIME ZONE 'America/Sao_Paulo')::date
            )
        )
);

COMMENT ON TABLE public.aca_justificativa_atestado IS
    'Solicitação de justificativa ou atestado feita para um aluno, independente de matrícula.';
COMMENT ON COLUMN public.aca_justificativa_atestado.id_aluno IS
    'ID de user_expandido do aluno; a solicitação pode abranger várias matrículas.';
COMMENT ON COLUMN public.aca_justificativa_atestado.inicio_em IS
    'Início do intervalo solicitado, armazenado como timestamptz.';
COMMENT ON COLUMN public.aca_justificativa_atestado.fim_em IS
    'Fim exclusivo do intervalo solicitado, armazenado como timestamptz.';
COMMENT ON COLUMN public.aca_justificativa_atestado.status IS
    'Estado da análise administrativa da solicitação.';

CREATE INDEX idx_aca_justificativa_atestado_entidade_aluno_intervalo
    ON public.aca_justificativa_atestado (id_entidade, id_aluno, inicio_em, fim_em);

CREATE INDEX idx_aca_justificativa_atestado_status
    ON public.aca_justificativa_atestado (id_entidade, status, criado_em DESC);

CREATE UNIQUE INDEX uq_aca_justificativa_atestado_idempotency
    ON public.aca_justificativa_atestado (id_entidade, id_aluno, idempotency_key)
    WHERE idempotency_key IS NOT NULL;

-- Arquivos continuam centralizados em global_arquivos. Esta tabela apenas
-- relaciona cada arquivo à solicitação, sem duplicar path ou metadados.
CREATE TABLE public.aca_justificativa_atestado_arquivo (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_justificativa UUID NOT NULL
        REFERENCES public.aca_justificativa_atestado(id) ON DELETE CASCADE,
    id_arquivo UUID NOT NULL
        REFERENCES public.global_arquivos(id) ON DELETE RESTRICT,
    tipo_arquivo TEXT NOT NULL DEFAULT 'comprovante'
        CONSTRAINT aca_justificativa_atestado_arquivo_tipo_check
            CHECK (tipo_arquivo IN ('comprovante', 'atestado', 'outro')),

    criado_por UUID NOT NULL REFERENCES public.user_expandido(id),
    criado_em TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    modificado_por UUID NOT NULL REFERENCES public.user_expandido(id),
    modificado_em TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT aca_justificativa_atestado_arquivo_unico
        UNIQUE (id_justificativa, id_arquivo)
);

CREATE INDEX idx_aca_justificativa_atestado_arquivo_justificativa
    ON public.aca_justificativa_atestado_arquivo
       (id_justificativa, tipo_arquivo, criado_em DESC);

COMMENT ON TABLE public.aca_justificativa_atestado_arquivo IS
    'Arquivos anexados à solicitação; os metadados permanecem em global_arquivos.';

-- Uma linha por registro do diário afetado pela solicitação. A decisão pode
-- permanecer pendente até a análise administrativa.
CREATE TABLE public.aca_justificativa_atestado_diario (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_justificativa UUID NOT NULL
        REFERENCES public.aca_justificativa_atestado(id) ON DELETE CASCADE,
    id_diario UUID NOT NULL
        REFERENCES public.aca_diario(id) ON DELETE RESTRICT,
    decisao TEXT NOT NULL DEFAULT 'pendente'
        CONSTRAINT aca_justificativa_atestado_diario_decisao_check
            CHECK (decisao IN ('pendente', 'J', 'A', 'ignorado')),

    criado_por UUID NOT NULL REFERENCES public.user_expandido(id),
    criado_em TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    modificado_por UUID NOT NULL REFERENCES public.user_expandido(id),
    modificado_em TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT aca_justificativa_atestado_diario_unico
        UNIQUE (id_justificativa, id_diario)
);

CREATE INDEX idx_aca_justificativa_atestado_diario_diario
    ON public.aca_justificativa_atestado_diario (id_diario);

CREATE INDEX idx_aca_justificativa_atestado_diario_justificativa_decisao
    ON public.aca_justificativa_atestado_diario (id_justificativa, decisao);

COMMENT ON TABLE public.aca_justificativa_atestado_diario IS
    'Uma linha por aca_diario afetado; J = justificado, A = abonado.';
COMMENT ON COLUMN public.aca_justificativa_atestado_diario.id_diario IS
    'Registro exato da frequência afetado, incluindo matrícula, aula e período.';

-- As tabelas nascem protegidas. O acesso será exposto pelas RPCs/BFF do
-- portal do aluno e da análise administrativa, com validação de entidade,
-- aluno e papel no servidor.
ALTER TABLE public.aca_justificativa_atestado ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aca_justificativa_atestado_arquivo ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aca_justificativa_atestado_diario ENABLE ROW LEVEL SECURITY;
