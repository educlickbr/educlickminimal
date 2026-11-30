-- ============================================================
-- Lote 1 — hardening compatível de SECURITY DEFINER
-- Data: 2026-11-25
--
-- Esta migration é deliberadamente limitada a ALTER FUNCTION ...
-- SET search_path. Ela não cria, recria, remove, renomeia ou altera
-- SECURITY, grants, overloads, retorno ou corpo de nenhuma RPC.
--
-- O alvo é somente adicionar pg_temp depois de public em funções cuja
-- assinatura remota, corpo local e contrato foram conferidos no relatório
-- 24-revisao-lote-1-hardening-search-path.md.
--
-- Compatibilidade com banco compartilhado:
-- - EduClick, CRM e financeiro familiar continuam com as mesmas assinaturas;
-- - nenhuma ACL é alterada;
-- - nenhum consumidor é removido ou redirecionado;
-- - a aplicação remota ainda depende de confirmação read-only do proconfig
--   efetivo e dos consumidores externos antes de qualquer db push.
--
-- SECURITY DEFINER existente é mantido somente porque cada função abaixo
-- pertence a um fluxo público/pré-login ou a uma leitura que possui essa
-- exceção documentada. Esta migration não autoriza novas funções DEFINER.
-- ============================================================

-- Identidade/pré-login: corpos locais usam objetos explicitamente
-- qualificados em public/auth; o retorno e os grants permanecem intactos.
ALTER FUNCTION public.auth_verificar_email(text)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_gerar_codigo_verificacao(uuid, integer)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_verificar_codigo(uuid, text)
    SET search_path = public, pg_temp;

-- Leitura pública/semipública acadêmica: somente hardening de resolução
-- de nomes; não muda a visibilidade nem o contrato JSON.
ALTER FUNCTION public.aca_get_areas_publicas(uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_get_docentes(uuid, text, integer, integer)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_get_docentes_por_entidade(uuid, text)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_get_modulos_componentes_por_programa(uuid, uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_get_form_config_completo(uuid, uuid, uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_get_form_config_completo(uuid, uuid, uuid, text, text)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_get_programas_publicos(uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_get_editais_publicos(uuid)
    SET search_path = public, pg_temp;

-- Inscrição/proposta pública: os três overloads remotos de inscrição são
-- tratados separadamente para preservar cada contrato existente.
ALTER FUNCTION public.aca_inscrever_edital_publico(uuid, uuid, jsonb)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_inscrever_edital_publico(uuid, uuid, text, text, jsonb)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_inscrever_edital_publico(uuid, uuid, text, text, jsonb, uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_inserir_proposta_publica(uuid, text, text, text, text, uuid, uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.aca_verificar_inscricoes_lote(uuid[])
    SET search_path = public, pg_temp;

-- Comercial/formulários públicos ou de configuração: os corpos locais
-- consultados usam referências qualificadas e mantêm o contrato atual.
ALTER FUNCTION public.com_get_oferta_por_slug(text, uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.com_get_ofertas_publicas(uuid, uuid)
    SET search_path = public, pg_temp;

ALTER FUNCTION public.frm_get_form_config(
    uuid,
    uuid,
    uuid,
    public.tipo_processo,
    public.tipo_candidatura,
    text
)
    SET search_path = public, pg_temp;
