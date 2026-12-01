-- ============================================================
-- Formulários — hardening administrativo
-- Data: 2026-12-01
--
-- Escopo:
--   * fixa search_path das RPCs de gestão;
--   * remove PUBLIC/anon/service_role das RPCs administrativas;
--   * mantém apenas authenticated para gestão;
--   * preserva a overload pública de leitura usada antes do login.
--
-- Nenhuma função é SECURITY DEFINER neste lote novo. A overload pública
-- existente frm_get_form_config(..., p_escopo) permanece DEFINER porque é
-- chamada por fluxos de inscrição/formulário sem sessão autenticada. Ela
-- recebe apenas configuração de formulário e continua com retorno mínimo.
-- ============================================================

-- Perguntas e lista administrativa.
ALTER FUNCTION public.frm_get_perguntas(uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.frm_upsert_pergunta(uuid, uuid, text, text, text, text, jsonb)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.frm_delete_pergunta(uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.frm_get_formularios_salvos(uuid)
    SET search_path = public, pg_temp;

REVOKE ALL ON FUNCTION public.frm_get_perguntas(uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.frm_get_perguntas(uuid)
    TO authenticated;

REVOKE ALL ON FUNCTION public.frm_upsert_pergunta(uuid, uuid, text, text, text, text, jsonb)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.frm_upsert_pergunta(uuid, uuid, text, text, text, text, jsonb)
    TO authenticated;

REVOKE ALL ON FUNCTION public.frm_delete_pergunta(uuid, uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.frm_delete_pergunta(uuid, uuid)
    TO authenticated;

REVOKE ALL ON FUNCTION public.frm_get_formularios_salvos(uuid)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.frm_get_formularios_salvos(uuid)
    TO authenticated;

-- Todas as overloads de escrita devem conservar a assinatura existente.
ALTER FUNCTION public.frm_upsert_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, jsonb
) SET search_path = public, pg_temp;
ALTER FUNCTION public.frm_upsert_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, jsonb,
    uuid, uuid, tipo_processo, tipo_candidatura
) SET search_path = public, pg_temp;
ALTER FUNCTION public.frm_upsert_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, jsonb,
    uuid, uuid, tipo_processo, tipo_candidatura, text
) SET search_path = public, pg_temp;

REVOKE ALL ON FUNCTION public.frm_upsert_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, jsonb
) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.frm_upsert_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, jsonb
) TO authenticated;

REVOKE ALL ON FUNCTION public.frm_upsert_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, jsonb,
    uuid, uuid, tipo_processo, tipo_candidatura
) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.frm_upsert_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, jsonb,
    uuid, uuid, tipo_processo, tipo_candidatura
) TO authenticated;

REVOKE ALL ON FUNCTION public.frm_upsert_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, jsonb,
    uuid, uuid, tipo_processo, tipo_candidatura, text
) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.frm_upsert_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, jsonb,
    uuid, uuid, tipo_processo, tipo_candidatura, text
) TO authenticated;

-- Overload invoker legada usada por callers autenticados. O builder usa a
-- função de nome único criada na migration seguinte, evitando ambiguidade
-- entre overloads com parâmetros DEFAULT no PostgREST.
ALTER FUNCTION public.frm_get_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura
) SET search_path = public, pg_temp;

REVOKE ALL ON FUNCTION public.frm_get_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura
) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.frm_get_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura
) TO authenticated;

-- Exceção pública/pré-login: não converter automaticamente para INVOKER.
ALTER FUNCTION public.frm_get_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, text
) SET search_path = public, pg_temp;

REVOKE ALL ON FUNCTION public.frm_get_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, text
) FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.frm_get_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, text
) TO anon, authenticated;

COMMENT ON FUNCTION public.frm_get_form_config(
    uuid, uuid, uuid, tipo_processo, tipo_candidatura, text
) IS
    'Leitura pública mínima de configuração de formulário para inscrição pré-login; SECURITY DEFINER preservado por contrato de caller.';
