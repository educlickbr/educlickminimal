-- ============================================================
-- Lote Acadêmico/ACD — privilégios para authenticated
-- Data: 2026-11-24
--
-- Escopo: somente ACL/EXECUTE das assinaturas remotas atuais
-- INVOKER do domínio Acadêmico/ACD. Não cria/altera funções,
-- corpos, SECURITY ou RLS.
--
-- Autoridade: artefato 10 (ACL remoto atual), reconciliado com
-- os inventários 06 e 11. Defaults não fazem parte da identidade
-- PostgreSQL; cada linha usa todos os tipos atuais.
-- ============================================================

REVOKE EXECUTE ON FUNCTION public.aca_upsert_componente(uuid, uuid, text, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_componente(uuid, uuid, text, text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_componentes_paginado(uuid, integer, integer, text, text, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_componentes_paginado(uuid, integer, integer, text, text, text) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_delete_componente(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_delete_componente(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_modulos_paginado(uuid, integer, integer, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_modulos_paginado(uuid, integer, integer, text) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_plano_de_aula(uuid, uuid, uuid, uuid, text, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_plano_de_aula(uuid, uuid, uuid, uuid, text, text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_planos_por_modulo(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_planos_por_modulo(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_modulo(uuid, uuid, text, text, integer, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_modulo(uuid, uuid, text, text, integer, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_componentes_do_modulo(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_componentes_do_modulo(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_add_componente_ao_modulo(uuid, uuid, uuid, integer, integer, boolean, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_add_componente_ao_modulo(uuid, uuid, uuid, integer, integer, boolean, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_remove_componente_do_modulo(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_remove_componente_do_modulo(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_cursos_paginado(uuid, integer, integer, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_cursos_paginado(uuid, integer, integer, text) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_curso(uuid, uuid, text, text, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_curso(uuid, uuid, text, text, text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_modulos_do_curso(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_modulos_do_curso(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_add_modulo_ao_curso(uuid, uuid, integer, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_add_modulo_ao_curso(uuid, uuid, integer, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_remove_modulo_do_curso(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_remove_modulo_do_curso(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_programas_paginado(uuid, integer, integer, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_programas_paginado(uuid, integer, integer, text) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_ciclos_do_programa(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_ciclos_do_programa(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_ciclo_v1(uuid, uuid, uuid, uuid, text, date, date, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_ciclo_v1(uuid, uuid, uuid, uuid, text, date, date, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_gerar_calendario_ciclo(uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_gerar_calendario_ciclo(uuid, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_curso(uuid, uuid, text, text, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_curso(uuid, uuid, text, text, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_delete_area(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_delete_area(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_delete_modulo(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_delete_modulo(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_delete_plano_de_aula(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_delete_plano_de_aula(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_delete_curso(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_delete_curso(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_calcular_cronograma_aulas(uuid, uuid, date, jsonb, jsonb) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_calcular_cronograma_aulas(uuid, uuid, date, jsonb, jsonb) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_delete_ciclo(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_delete_ciclo(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[]) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[]) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_mover_aula(uuid, date, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_mover_aula(uuid, date, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_cancelar_aula(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_cancelar_aula(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_reagendar_aula_cancelada(uuid, date, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_reagendar_aula_cancelada(uuid, date, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_resposta_form(uuid, uuid, uuid, text, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_resposta_form(uuid, uuid, uuid, text, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_respostas_usuario(uuid, uuid[]) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_respostas_usuario(uuid, uuid[]) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_list_areas(uuid, integer, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_list_areas(uuid, integer, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_areas_para_processos(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_areas_para_processos(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_processos_filtrados(uuid, uuid, text, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_processos_filtrados(uuid, uuid, text, text) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_inscricoes_filtradas(uuid, uuid, text, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_inscricoes_filtradas(uuid, uuid, text, text) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_inscricoes_filtradas(uuid, uuid, text, text, integer, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_inscricoes_filtradas(uuid, uuid, text, text, integer, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_avaliar_inscricao(uuid, text, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_avaliar_inscricao(uuid, text, text) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_ciclo_v1(uuid, uuid, uuid, uuid, text, character varying, tipo_turno, date, date, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_ciclo_v1(uuid, uuid, uuid, uuid, text, character varying, tipo_turno, date, date, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_minhas_inscricoes(integer, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_minhas_inscricoes(integer, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb, boolean, boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_programa(uuid, uuid, uuid, text, uuid, uuid[], uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb, boolean, boolean) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb, boolean, boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_create_programas_lote(uuid, uuid, text, uuid[], text, uuid, jsonb, uuid, timestamp with time zone, timestamp with time zone, timestamp with time zone, timestamp with time zone, jsonb, boolean, boolean) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_matriculas_filtradas(uuid, uuid, text, uuid, text, text, integer, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_matriculas_filtradas(uuid, uuid, text, uuid, text, text, integer, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_inativar_matricula(uuid, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_inativar_matricula(uuid, text) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_turmas_para_matriculas(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_turmas_para_matriculas(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_docente(uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_docente(uuid, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_toggle_docente(uuid, boolean, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_toggle_docente(uuid, boolean, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_editais_docente(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_editais_docente(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_edital_docente(uuid, text, text, date, date, text, uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_edital_docente(uuid, text, text, date, date, text, uuid, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_delete_edital_docente(uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_delete_edital_docente(uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_inscricoes_edital(uuid, integer, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_inscricoes_edital(uuid, integer, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_avaliar_inscricao_docente(uuid, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_avaliar_inscricao_docente(uuid, text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_editais_para_dropdown(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_editais_para_dropdown(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_vinculos_docente(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_vinculos_docente(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_vinculos_docente(uuid, jsonb, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_upsert_vinculos_docente(uuid, jsonb, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_componentes_para_vinculo(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_componentes_para_vinculo(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_propostas_docente(uuid, text, integer, integer) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_propostas_docente(uuid, text, integer, integer) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_marcar_visto_proposta(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_marcar_visto_proposta(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_considerar_proposta(uuid, boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_considerar_proposta(uuid, boolean) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_delete_proposta_docente(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_delete_proposta_docente(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_gerar_convite_docente(uuid, text, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_gerar_convite_docente(uuid, text, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_set_valor_hora_aula(uuid, integer, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_set_valor_hora_aula(uuid, integer, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_remover_atribuicao_docente(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_remover_atribuicao_docente(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_get_programas_com_ciclos(uuid, character varying) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_programas_com_ciclos(uuid, character varying) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_atribuir_docente_ciclo(uuid, uuid, uuid, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_atribuir_docente_ciclo(uuid, uuid, uuid, text) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.acd_get_salas_horarios(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_salas_horarios(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.acd_get_reservas_range(uuid, date, date) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_reservas_range(uuid, date, date) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.acd_upsert_reserva_batch(jsonb, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_upsert_reserva_batch(jsonb, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.acd_delete_reserva_sala(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_delete_reserva_sala(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.acd_get_aulas_sem_reserva(uuid, date, date) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_aulas_sem_reserva(uuid, date, date) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.acd_get_salas_simples(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_salas_simples(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.acd_get_horarios(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_horarios(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.acd_upsert_sala(uuid, uuid, text, text, integer, boolean, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_upsert_sala(uuid, uuid, text, text, integer, boolean, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.acd_delete_sala(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_delete_sala(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.acd_delete_horario(uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_delete_horario(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.acd_get_eventos_range(uuid, date, date) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.acd_get_eventos_range(uuid, date, date) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_atualizar_aula_detalhes(uuid, uuid, uuid, uuid, text, text) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_atualizar_aula_detalhes(uuid, uuid, uuid, uuid, text, text) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_swap_aulas(uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_swap_aulas(uuid, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.aca_dividir_aula(uuid, uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_dividir_aula(uuid, uuid, uuid, uuid) TO authenticated;


