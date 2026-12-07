-- ============================================================
-- Programação de Atividades — hardening de resolução de nomes
-- Data: 2026-12-02
--
-- As RPCs abaixo já existem no banco compartilhado e permanecem com as
-- mesmas assinaturas, retornos, SECURITY INVOKER e ACLs. Esta migration
-- apenas fixa public, pg_temp para que funções invoker não dependam do
-- search_path da sessão.
-- ============================================================

ALTER FUNCTION public.lms_upsert_conteudo(uuid, uuid, text, text, text, uuid, text, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_delete_conteudo(uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_upsert_bloco(uuid, uuid, text, text, text, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_delete_bloco(uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_list_blocos(uuid, integer, integer, text)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_list_conteudos_do_bloco(uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_associar_conteudo_bloco(uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_desassociar_conteudo_bloco(uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_list_distribuicoes(text, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_upsert_distribuicao(uuid, uuid, uuid, uuid, uuid, uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_delete_distribuicao(uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_list_escopos_disponiveis(text, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_list_conteudos(uuid, integer, integer, text, text, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_delete_operacional(uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_list_programas_para_curriculo(uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_get_curriculo_estrutura(uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_get_curriculo_conteudos(uuid, uuid, text, uuid, boolean)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_upsert_operacional(
    uuid, uuid, uuid, uuid, uuid, uuid, uuid, uuid,
    boolean, boolean, timestamptz, timestamptz, integer, integer, numeric, uuid
)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_get_avaliacao_completa(uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_upsert_avaliacao_completa(
    uuid, uuid, text, text, jsonb, uuid, text, boolean, boolean
)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_user_expandido_id()
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_usuario_eh_gestor()
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_usuario_eh_estudante()
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_usuario_pertence_entidade(uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.lms_list_curriculo_ativos(uuid, uuid)
    SET search_path = public, pg_temp;
