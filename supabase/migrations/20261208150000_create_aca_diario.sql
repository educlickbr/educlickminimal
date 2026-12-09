-- ============================================================================
-- Diário de Classe — frequência por matrícula, aula e período
--
-- Uma linha representa o lançamento de frequência de uma matrícula em um
-- período de uma aula. A ausência de uma linha significa que o lançamento
-- ainda está aguardando registro.
--
-- O id_calendario identifica a aula lógica usada no lançamento. Ele é uma
-- referência de origem, não a identidade histórica do lançamento: o gerador
-- atual do calendário pode recriar linhas ao reprogramar um ciclo. Por isso,
-- a data da aula e o ciclo permanecem na própria frequência e a referência
-- ao calendário usa ON DELETE SET NULL.
-- ============================================================================

CREATE TABLE public.aca_diario (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_entidade UUID NOT NULL
        REFERENCES public.user_entidades(id) ON DELETE CASCADE,
    id_ciclo UUID NOT NULL
        REFERENCES public.aca_ciclo(id) ON DELETE RESTRICT,
    id_matricula UUID NOT NULL
        REFERENCES public.aca_matricula(id) ON DELETE RESTRICT,
    id_calendario UUID NULL
        REFERENCES public.aca_calendario(id) ON DELETE SET NULL,

    data_aula DATE NOT NULL,
    periodo SMALLINT NOT NULL
        CONSTRAINT aca_diario_periodo_check CHECK (periodo BETWEEN 1 AND 4),
    status VARCHAR(1) NOT NULL
        CONSTRAINT aca_diario_status_check CHECK (status IN ('P', 'F', 'J', 'A')),

    criado_por UUID NOT NULL REFERENCES public.user_expandido(id),
    criado_em TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    modificado_por UUID NOT NULL REFERENCES public.user_expandido(id),
    modificado_em TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT aca_diario_matricula_ciclo_data_periodo_key
        UNIQUE (id_ciclo, id_matricula, data_aula, periodo)
);

COMMENT ON TABLE public.aca_diario IS
    'Frequência do Diário de Classe, uma linha por matrícula, aula e período. Ausência de linha significa aguardando registro.';
COMMENT ON COLUMN public.aca_diario.id_calendario IS
    'Aula lógica de origem; validada pela RPC para pertencer ao ciclo e à data do lançamento.';
COMMENT ON COLUMN public.aca_diario.data_aula IS
    'Data efetiva da aula preservada no registro de frequência, independente de uma futura regeneração do calendário.';
COMMENT ON COLUMN public.aca_diario.periodo IS
    'Período da aula, de 1 a 4; a RPC também valida o limite configurado em aca_ciclo.quantidade_periodos.';
COMMENT ON COLUMN public.aca_diario.status IS
    'P = presente, F = falta, J = justificado, A = abonado.';

CREATE INDEX idx_aca_diario_entidade_ciclo_data
    ON public.aca_diario (id_entidade, id_ciclo, data_aula);
CREATE INDEX idx_aca_diario_matricula_data
    ON public.aca_diario (id_matricula, data_aula);
CREATE INDEX idx_aca_diario_calendario
    ON public.aca_diario (id_calendario)
    WHERE id_calendario IS NOT NULL;

-- O contrato de acesso será fechado junto às RPCs, quando a matriz de
-- leitura/escrita por papel (coordenação, docente e estudante) estiver
-- definida. Sem policies, o RLS permanece deny-by-default nesta etapa.
ALTER TABLE public.aca_diario ENABLE ROW LEVEL SECURITY;

