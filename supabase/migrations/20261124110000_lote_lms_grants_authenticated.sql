-- ============================================================
-- Lote LMS — privilégios para authenticated
-- Data: 2026-11-24
-- STATUS: DRAFT PENDENTE — NÃO APLICAR
--
-- Os 34 pares abaixo permanecem em revisão. Nenhum está aprovado
-- para aplicação até fechar RLS/helpers e testes allow/deny.
--
-- Escopo:
--   - Somente ACL/EXECUTE das assinaturas LMS já existentes.
--   - Não recria funções, não altera corpos e não altera
--     SECURITY INVOKER/DEFINER.
--   - O acesso aos dados continua dependendo de INVOKER + RLS.
--
-- Critério:
--   - Assinaturas com caller BFF identificado em 11-correspondencia...
--   - Helpers LMS usados por RPCs/RLS e identificados em 07-inventario...
--   - Todas as assinaturas abaixo foram conferidas no ACL remoto (artefato 10).
-- ============================================================

-- RPCs LMS chamadas pelo BFF autenticado.
REVOKE EXECUTE ON FUNCTION public.lms_associar_conteudo_bloco(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_associar_conteudo_bloco(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_delete_bloco(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_delete_bloco(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_delete_conteudo(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_delete_conteudo(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_delete_distribuicao(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_delete_distribuicao(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_delete_operacional(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_delete_operacional(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_desassociar_conteudo_bloco(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_desassociar_conteudo_bloco(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_finalizar_submissao_avaliacao(uuid, uuid, jsonb) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_finalizar_submissao_avaliacao(uuid, uuid, jsonb) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_get_avaliacao_completa(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_avaliacao_completa(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_get_avaliacao_para_aluno(uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_avaliacao_para_aluno(uuid, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_get_conteudos_do_aluno(uuid, uuid, uuid, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_conteudos_do_aluno(uuid, uuid, uuid, text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_get_curriculo_conteudos(uuid, uuid, text, uuid, boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_curriculo_conteudos(uuid, uuid, text, uuid, boolean) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_get_curriculo_estrutura(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_curriculo_estrutura(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_get_entrega_detalhe(uuid, text, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_entrega_detalhe(uuid, text, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_get_programas_do_aluno(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_get_programas_do_aluno(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_iniciar_submissao_avaliacao(uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_iniciar_submissao_avaliacao(uuid, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_list_blocos(uuid, integer, integer, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_list_blocos(uuid, integer, integer, text) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_list_conteudos(uuid, integer, integer, text, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_list_conteudos(uuid, integer, integer, text, text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_list_conteudos_do_bloco(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_list_conteudos_do_bloco(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_list_conteudos_entregas_docente(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_list_conteudos_entregas_docente(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_list_distribuicoes(text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_list_distribuicoes(text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_list_entregas_conteudo(uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_list_entregas_conteudo(uuid, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_list_escopos_disponiveis(text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_list_escopos_disponiveis(text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_list_programas_para_curriculo(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_list_programas_para_curriculo(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_salvar_correcao(text, uuid, numeric, text, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_salvar_correcao(text, uuid, numeric, text, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_upsert_avaliacao_completa(uuid, uuid, text, text, jsonb, uuid, text, boolean, boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_upsert_avaliacao_completa(uuid, uuid, text, text, jsonb, uuid, text, boolean, boolean) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_upsert_bloco(uuid, uuid, text, text, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_upsert_bloco(uuid, uuid, text, text, text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_upsert_conteudo(uuid, uuid, text, text, text, uuid, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_upsert_conteudo(uuid, uuid, text, text, text, uuid, text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_upsert_distribuicao(uuid, uuid, uuid, uuid, uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_upsert_distribuicao(uuid, uuid, uuid, uuid, uuid, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_upsert_operacional(uuid, uuid, uuid, uuid, uuid, uuid, uuid, uuid, boolean, boolean, timestamp with time zone, timestamp with time zone, integer, integer, numeric, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_upsert_operacional(uuid, uuid, uuid, uuid, uuid, uuid, uuid, uuid, boolean, boolean, timestamp with time zone, timestamp with time zone, integer, integer, numeric, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_upsert_submissao_atividade(uuid, uuid, uuid, text, uuid, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_upsert_submissao_atividade(uuid, uuid, uuid, text, uuid, text) TO authenticated;

-- Helpers usados por RPCs LMS e por policies RLS do domínio.
REVOKE EXECUTE ON FUNCTION public.lms_user_expandido_id() FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_user_expandido_id() TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_usuario_eh_estudante() FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_usuario_eh_estudante() TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_usuario_eh_gestor() FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_usuario_eh_gestor() TO authenticated;

REVOKE EXECUTE ON FUNCTION public.lms_usuario_pertence_entidade(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_usuario_pertence_entidade(uuid) TO authenticated;
