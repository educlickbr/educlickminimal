-- Portal Docente — reforço do contrato de segurança.
--
-- Esta migration preserva assinaturas, retornos e corpos das RPCs. Ela apenas
-- fixa SECURITY INVOKER/search_path e reduz EXECUTE ao papel autenticado.
-- O helper é chamado internamente pelas RPCs do docente e também não deve
-- permanecer exposto a PUBLIC/anon/service_role.

alter function public.lms_programas_do_docente(uuid)
  security invoker
  set search_path = public, pg_temp;

revoke all on function public.lms_programas_do_docente(uuid)
  from public, anon, service_role;
grant execute on function public.lms_programas_do_docente(uuid)
  to authenticated;

alter function public.lms_list_conteudos_entregas_docente(uuid, uuid)
  security invoker
  set search_path = public, pg_temp;

revoke all on function public.lms_list_conteudos_entregas_docente(uuid, uuid)
  from public, anon, service_role;
grant execute on function public.lms_list_conteudos_entregas_docente(uuid, uuid)
  to authenticated;

alter function public.lms_list_entregas_conteudo(uuid, uuid, uuid)
  security invoker
  set search_path = public, pg_temp;

revoke all on function public.lms_list_entregas_conteudo(uuid, uuid, uuid)
  from public, anon, service_role;
grant execute on function public.lms_list_entregas_conteudo(uuid, uuid, uuid)
  to authenticated;

alter function public.lms_get_entrega_detalhe(uuid, text, uuid, uuid)
  security invoker
  set search_path = public, pg_temp;

revoke all on function public.lms_get_entrega_detalhe(uuid, text, uuid, uuid)
  from public, anon, service_role;
grant execute on function public.lms_get_entrega_detalhe(uuid, text, uuid, uuid)
  to authenticated;

alter function public.lms_salvar_correcao(text, uuid, numeric, text, uuid, uuid)
  security invoker
  set search_path = public, pg_temp;

revoke all on function public.lms_salvar_correcao(text, uuid, numeric, text, uuid, uuid)
  from public, anon, service_role;
grant execute on function public.lms_salvar_correcao(text, uuid, numeric, text, uuid, uuid)
  to authenticated;
