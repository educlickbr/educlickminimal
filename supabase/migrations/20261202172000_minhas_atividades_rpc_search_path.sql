-- ============================================================
-- RPCs: Minhas Atividades — hardening de search_path e grants
-- Data: 2026-12-02
-- Descrição: fixa resolução de nomes das RPCs do aluno sem alterar
-- assinaturas, retornos ou corpos.
--
-- Estas RPCs são chamadas pelos BFFs autenticados da página. A migration
-- mantém SECURITY INVOKER e limita EXECUTE ao papel authenticated. A RPC
-- lms_get_curriculo_estrutura é compartilhada com a administração e fica
-- fora deste bloco; seu search_path já é tratado pela migration anterior.
-- ============================================================

ALTER FUNCTION public.lms_get_programas_do_aluno(uuid, uuid)
  SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_get_conteudos_do_aluno(uuid, uuid, uuid, text, uuid)
  SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_get_avaliacao_para_aluno(uuid, uuid, uuid)
  SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_iniciar_submissao_avaliacao(uuid, uuid, uuid)
  SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_upsert_submissao_atividade(uuid, uuid, uuid, text, uuid, text)
  SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_finalizar_submissao_avaliacao(uuid, uuid, jsonb)
  SET search_path = public, pg_temp;

ALTER FUNCTION public.lms_get_programas_do_aluno(uuid, uuid) SECURITY INVOKER;
ALTER FUNCTION public.lms_get_conteudos_do_aluno(uuid, uuid, uuid, text, uuid) SECURITY INVOKER;
ALTER FUNCTION public.lms_get_avaliacao_para_aluno(uuid, uuid, uuid) SECURITY INVOKER;
ALTER FUNCTION public.lms_iniciar_submissao_avaliacao(uuid, uuid, uuid) SECURITY INVOKER;
ALTER FUNCTION public.lms_upsert_submissao_atividade(uuid, uuid, uuid, text, uuid, text) SECURITY INVOKER;
ALTER FUNCTION public.lms_finalizar_submissao_avaliacao(uuid, uuid, jsonb) SECURITY INVOKER;

REVOKE EXECUTE ON FUNCTION public.lms_get_programas_do_aluno(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_programas_do_aluno(uuid, uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.lms_get_conteudos_do_aluno(uuid, uuid, uuid, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_conteudos_do_aluno(uuid, uuid, uuid, text, uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.lms_get_avaliacao_para_aluno(uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_avaliacao_para_aluno(uuid, uuid, uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.lms_iniciar_submissao_avaliacao(uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_iniciar_submissao_avaliacao(uuid, uuid, uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.lms_upsert_submissao_atividade(uuid, uuid, uuid, text, uuid, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_upsert_submissao_atividade(uuid, uuid, uuid, text, uuid, text) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.lms_finalizar_submissao_avaliacao(uuid, uuid, jsonb) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_finalizar_submissao_avaliacao(uuid, uuid, jsonb) TO authenticated;
