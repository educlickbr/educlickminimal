-- ============================================================
-- CRM: botão da ilha Comercial e permissão administrativa
-- Data: 2026-12-08
-- Descrição: Registra o CRM no catálogo de permissões como botão
--            exclusivo do papel global admin.
-- ============================================================

INSERT INTO public.app_permissoes (
    id_entidade,
    id_papel,
    id_produto,
    ilha,
    botao,
    escopo,
    rota,
    permitido
)
SELECT
    NULL,
    p.id,
    NULL,
    'comercial',
    'crm',
    'botao',
    '/crm',
    TRUE
FROM public.user_papeis p
WHERE p.nome = 'admin'
  AND NOT EXISTS (
      SELECT 1
      FROM public.app_permissoes existente
      WHERE existente.id_entidade IS NULL
        AND existente.id_papel = p.id
        AND existente.id_produto IS NULL
        AND existente.ilha = 'comercial'
        AND existente.botao = 'crm'
        AND existente.escopo = 'botao'
        AND existente.rota = '/crm'
  );

COMMENT ON TABLE public.app_permissoes IS
    'Catálogo de permissões por entidade, papel, produto, ilha, botão e rota; CRM foi registrado em comercial/crm para admin.';

