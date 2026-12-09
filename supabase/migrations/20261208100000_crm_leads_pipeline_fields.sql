-- ============================================================
-- CRM: campos de pipeline, origem e interações
-- Data: 2026-12-08
-- Descrição: Amplia leads e mensagens existentes para suportar o
--            primeiro Kanban/Lista do CRM sem recriar o núcleo atual.
-- ============================================================

ALTER TABLE public.leads
    ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'novo',
    ADD COLUMN IF NOT EXISTS origem_tipo text NOT NULL DEFAULT 'landing',
    ADD COLUMN IF NOT EXISTS origem_formulario text,
    ADD COLUMN IF NOT EXISTS origem_url text,
    ADD COLUMN IF NOT EXISTS criado_por_tipo text NOT NULL DEFAULT 'publico',
    ADD COLUMN IF NOT EXISTS criado_por uuid,
    ADD COLUMN IF NOT EXISTS responsavel_id uuid,
    ADD COLUMN IF NOT EXISTS proximo_contato_em timestamptz,
    ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now(),
    ADD COLUMN IF NOT EXISTS tags text[] NOT NULL DEFAULT ARRAY[]::text[];

ALTER TABLE public.leads
    ADD CONSTRAINT leads_status_check
        CHECK (status IN (
            'novo',
            'primeiro_contato',
            'qualificado',
            'demonstracao',
            'proposta',
            'ganho',
            'perdido'
        )),
    ADD CONSTRAINT leads_origem_tipo_check
        CHECK (origem_tipo IN (
            'landing',
            'formulario',
            'manual',
            'importacao',
            'integracao'
        )),
    ADD CONSTRAINT leads_criado_por_tipo_check
        CHECK (criado_por_tipo IN (
            'publico',
            'usuario',
            'integracao',
            'sistema'
        ));

ALTER TABLE public.leads
    ADD CONSTRAINT leads_criado_por_fkey
        FOREIGN KEY (criado_por)
        REFERENCES public.user_expandido(id)
        ON DELETE SET NULL,
    ADD CONSTRAINT leads_responsavel_fkey
        FOREIGN KEY (responsavel_id)
        REFERENCES public.user_expandido(id)
        ON DELETE SET NULL;

ALTER TABLE public.mensagens
    ADD COLUMN IF NOT EXISTS tipo text NOT NULL DEFAULT 'mensagem',
    ADD COLUMN IF NOT EXISTS canal text NOT NULL DEFAULT 'formulario',
    ADD COLUMN IF NOT EXISTS criado_por_tipo text NOT NULL DEFAULT 'publico',
    ADD COLUMN IF NOT EXISTS criado_por uuid;

ALTER TABLE public.mensagens
    ADD CONSTRAINT mensagens_tipo_check
        CHECK (tipo IN ('mensagem', 'nota', 'interacao')),
    ADD CONSTRAINT mensagens_canal_check
        CHECK (canal IN (
            'formulario',
            'email',
            'whatsapp',
            'telefone',
            'manual',
            'outro'
        )),
    ADD CONSTRAINT mensagens_criado_por_tipo_check
        CHECK (criado_por_tipo IN (
            'publico',
            'usuario',
            'integracao',
            'sistema'
        ));

ALTER TABLE public.mensagens
    ADD CONSTRAINT mensagens_criado_por_fkey
        FOREIGN KEY (criado_por)
        REFERENCES public.user_expandido(id)
        ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS leads_entidade_status_created_at_idx
    ON public.leads (id_entidade, status, created_at DESC);

CREATE INDEX IF NOT EXISTS leads_entidade_origem_idx
    ON public.leads (id_entidade, origem_tipo, created_at DESC);

CREATE INDEX IF NOT EXISTS leads_tags_gin_idx
    ON public.leads USING gin (tags);

CREATE INDEX IF NOT EXISTS mensagens_lead_created_at_idx
    ON public.mensagens (id_lead, created_at DESC);

COMMENT ON COLUMN public.leads.status
    IS 'Etapa atual do pipeline comercial do lead.';

COMMENT ON COLUMN public.leads.origem_tipo
    IS 'Origem controlada do lead: landing, formulario, manual, importacao ou integracao.';

COMMENT ON COLUMN public.leads.origem_formulario
    IS 'Identificador estável do formulário que originou o lead.';

COMMENT ON COLUMN public.leads.origem_url
    IS 'URL de origem sanitizada, quando disponível.';

COMMENT ON COLUMN public.leads.criado_por_tipo
    IS 'Canal de criação: publico, usuario, integracao ou sistema.';

COMMENT ON COLUMN public.leads.tags
    IS 'Tags flexíveis da primeira versão do CRM; a normalização pode vir em etapa posterior.';

COMMENT ON COLUMN public.mensagens.tipo
    IS 'Natureza da entrada: mensagem pública, nota interna ou interação comercial.';

COMMENT ON COLUMN public.mensagens.canal
    IS 'Canal da interação registrada no CRM.';
