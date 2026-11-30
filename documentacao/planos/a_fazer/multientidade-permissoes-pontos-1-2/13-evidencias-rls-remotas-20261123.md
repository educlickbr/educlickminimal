# Evidência remota de RLS e policies

**Data:** 2026-11-23  
**Projeto:** Supabase `uipgyvlmcvvvadguyjsa`  
**Fonte:** consulta read-only a `pg_class` e `pg_policies`.  
**Escopo:** tabelas críticas para a revisão de `INVOKER`, RLS/helpers e exceções. Este arquivo é evidência; não autoriza migration.

## Resumo

- Tabelas consultadas: **23**.
- Policies retornadas: **61**.
- A coluna `rls_forced` registra `relforcerowsecurity`; a ausência de force não equivale a ausência de RLS.
- Os papéis em `pg_policies.roles` foram preservados exatamente como retornados pelo catálogo.

## Policies por tabela

| Tabela | RLS | RLS forced | Policy | Roles | Comando | USING | WITH CHECK |
|---|---|---|---|---|---|---|---|
`aca_docente` | sim | não | aca_docente: admin e aca_ podem tudo na entidade | {public} | ALL | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) ~~ 'aca_%'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = aca_docente.id_entidade)))) | 
`aca_docente_convite` | sim | não | aca_docente_convite: admin e aca_ podem tudo na entidade | {public} | ALL | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) ~~ 'aca_%'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = aca_docente_convite.id_entidade)))) | 
`aca_matricula` | sim | não | aca_matricula_insert_admin | {public} | INSERT |  | (id_entidade IN ( SELECT user_entidade_user.id_entidade    FROM user_entidade_user   WHERE (user_entidade_user.id_user = auth.uid())))
`aca_matricula` | sim | não | aca_matricula_insert_own | {public} | INSERT |  | (id_usuario IN ( SELECT user_expandido.id    FROM user_expandido   WHERE (user_expandido.id_user = auth.uid())))
`aca_matricula` | sim | não | aca_matricula_select_admin | {public} | SELECT | (id_entidade IN ( SELECT user_entidade_user.id_entidade    FROM user_entidade_user   WHERE (user_entidade_user.id_user = auth.uid()))) | 
`aca_matricula` | sim | não | aca_matricula_select_own | {public} | SELECT | (id_usuario IN ( SELECT user_expandido.id    FROM user_expandido   WHERE (user_expandido.id_user = auth.uid()))) | 
`aca_matricula` | sim | não | aca_matricula_update_admin | {public} | UPDATE | (id_entidade IN ( SELECT user_entidade_user.id_entidade    FROM user_entidade_user   WHERE (user_entidade_user.id_user = auth.uid()))) | 
`aca_matricula` | sim | não | aca_matricula_update_own | {public} | UPDATE | (id_usuario IN ( SELECT user_expandido.id    FROM user_expandido   WHERE (user_expandido.id_user = auth.uid()))) | (id_usuario IN ( SELECT user_expandido.id    FROM user_expandido   WHERE (user_expandido.id_user = auth.uid())))
`aca_resposta_form` | sim | não | aca_resposta_form: insert/update para todos | {public} | ALL | true | true
`aca_resposta_form` | sim | não | aca_resposta_form: select para admin e membros da entidade | {public} | SELECT | (((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent)   WHERE (aca_resposta_form.id_entidade = (e.ent)::uuid))) OR (id_user_expandido IN ( SELECT user_expandido.id    FROM user_expandido   WHERE (user_expandido.id_user = auth.uid())))) | 
`app_permissoes` | sim | não | app_permissoes_leitura_autenticados | {public} | SELECT | (auth.role() = 'authenticated'::text) | 
`com_oferta` | sim | não | com_policy_all_access_oferta | {public} | ALL | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) ~~ 'aca_%'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(value)   WHERE ((e.value)::uuid = com_oferta.id_entidade)))) | 
`com_oferta` | sim | não | com_policy_select_public_oferta | {public} | SELECT | ((visibilidade = 'publica'::tipo_visibilidade) AND (is_ativa = true) AND ((disponivel_a_partir_de IS NULL) OR (disponivel_a_partir_de <= now())) AND ((disponivel_ate IS NULL) OR (disponivel_ate >= now()))) | 
`com_oferta_elegivel` | sim | não | com_policy_all_access_oferta_elegivel | {public} | ALL | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) ~~ 'aca_%'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(value)   WHERE ((e.value)::uuid = com_oferta_elegivel.id_entidade)))) | 
`com_oferta_elegivel` | sim | não | com_policy_select_self_elegivel | {public} | SELECT | (email = (auth.jwt() ->> 'email'::text)) | 
`com_pedido` | sim | não | com_policy_all_access_pedido | {public} | ALL | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) ~~ 'aca_%'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(value)   WHERE ((e.value)::uuid = com_pedido.id_entidade)))) | 
`com_pedido` | sim | não | com_policy_select_self_pedido | {public} | SELECT | (id_usuario = ( SELECT user_expandido.id    FROM user_expandido   WHERE (user_expandido.id_user = auth.uid()))) | 
`com_produto` | sim | não | com_policy_all_access_produto | {public} | ALL | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) ~~ 'aca_%'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(value)   WHERE ((e.value)::uuid = com_produto.id_entidade)))) | 
`entidade_produto` | sim | não | Entidade_Produto é visível para membros da entidade | {public} | SELECT | (EXISTS ( SELECT 1    FROM user_entidade_user ueu   WHERE ((ueu.id_entidade = entidade_produto.id_entidade) AND (ueu.id_user = ( SELECT user_expandido.id            FROM user_expandido           WHERE (user_expandido.id_user = auth.uid())))))) | 
`fin_categorias` | sim | não | Delete permitido para admin e user_fin (entidades próprias) | {authenticated} | DELETE | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) = 'user_fin'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = fin_categorias.id_entidade)))) | 
`fin_categorias` | sim | não | Insert permitido para admin e user_fin (entidades próprias) | {authenticated} | INSERT |  | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) = 'user_fin'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = fin_categorias.id_entidade))))
`fin_categorias` | sim | não | Update permitido para admin e user_fin (entidades próprias) | {authenticated} | UPDATE | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) = 'user_fin'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = fin_categorias.id_entidade)))) | 
`fin_categorias` | sim | não | suas proprias | {authenticated} | SELECT | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) = 'user_fin'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = fin_categorias.id_entidade)))) | 
`fin_contas` | sim | não | Delete permitido para admin e user_fin (entidades próprias) | {authenticated} | DELETE | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) = 'user_fin'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = fin_contas.id_entidade)))) | 
`fin_contas` | sim | não | Insert permitido para admin e user_fin (entidades próprias) | {authenticated} | INSERT |  | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) = 'user_fin'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = fin_contas.id_entidade))))
`fin_contas` | sim | não | Select permitido para admin e user_fin (entidades próprias) | {authenticated} | SELECT | (((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR (((auth.jwt() ->> 'papel'::text) = 'user_fin'::text) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent)   WHERE (fin_contas.id_entidade = (e.ent)::uuid))))) | 
`fin_contas` | sim | não | Update permitido para admin e user_fin (entidades próprias) | {authenticated} | UPDATE | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) = 'user_fin'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = fin_contas.id_entidade)))) | 
`fin_lancamentos` | sim | não | Delete permitido para admin e user_fin (entidades próprias) | {authenticated} | DELETE | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) = 'user_fin'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = fin_lancamentos.id_entidade)))) | 
`fin_lancamentos` | sim | não | Insert permitido para admin e user_fin (entidades próprias) | {authenticated} | INSERT |  | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) = 'user_fin'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = fin_lancamentos.id_entidade))))
`fin_lancamentos` | sim | não | Select permitido para admin e user_fin (entidades próprias) | {authenticated} | SELECT | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) = 'user_fin'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = fin_lancamentos.id_entidade)))) | 
`fin_lancamentos` | sim | não | Update permitido para admin e user_fin (entidades próprias) | {authenticated} | UPDATE | ((((auth.jwt() ->> 'papel'::text) = 'admin'::text) OR ((auth.jwt() ->> 'papel'::text) = 'user_fin'::text)) AND (EXISTS ( SELECT 1    FROM jsonb_array_elements_text((auth.jwt() -> 'entidades'::text)) e(ent_id)   WHERE ((e.ent_id)::uuid = fin_lancamentos.id_entidade)))) | 
`lms_conteudo` | sim | não | lms_conteudo: estudante select | {authenticated} | SELECT | (lms_usuario_eh_estudante() AND lms_usuario_pertence_entidade(id_entidade)) | 
`lms_conteudo` | sim | não | lms_conteudo: gestor all | {authenticated} | ALL | (lms_usuario_eh_gestor() AND lms_usuario_pertence_entidade(id_entidade)) | (lms_usuario_eh_gestor() AND lms_usuario_pertence_entidade(id_entidade))
`lms_conteudo_operacional` | sim | não | lms_conteudo_operacional: estudante select | {authenticated} | SELECT | (lms_usuario_eh_estudante() AND lms_usuario_pertence_entidade(id_entidade)) | 
`lms_conteudo_operacional` | sim | não | lms_conteudo_operacional: gestor all | {authenticated} | ALL | (lms_usuario_eh_gestor() AND lms_usuario_pertence_entidade(id_entidade)) | (lms_usuario_eh_gestor() AND lms_usuario_pertence_entidade(id_entidade))
`lms_progresso_aluno` | sim | não | lms_progresso_aluno: estudante insert own | {authenticated} | INSERT |  | (lms_usuario_eh_estudante() AND (id_matricula IN ( SELECT m.id    FROM (aca_matricula m      JOIN user_expandido ue ON ((ue.id = m.id_usuario)))   WHERE (ue.id_user = auth.uid()))))
`lms_progresso_aluno` | sim | não | lms_progresso_aluno: estudante select own | {authenticated} | SELECT | (lms_usuario_eh_estudante() AND (id_matricula IN ( SELECT m.id    FROM (aca_matricula m      JOIN user_expandido ue ON ((ue.id = m.id_usuario)))   WHERE (ue.id_user = auth.uid())))) | 
`lms_progresso_aluno` | sim | não | lms_progresso_aluno: estudante update own | {authenticated} | UPDATE | (lms_usuario_eh_estudante() AND (id_matricula IN ( SELECT m.id    FROM (aca_matricula m      JOIN user_expandido ue ON ((ue.id = m.id_usuario)))   WHERE (ue.id_user = auth.uid())))) | (lms_usuario_eh_estudante() AND (id_matricula IN ( SELECT m.id    FROM (aca_matricula m      JOIN user_expandido ue ON ((ue.id = m.id_usuario)))   WHERE (ue.id_user = auth.uid()))))
`lms_progresso_aluno` | sim | não | lms_progresso_aluno: gestor all | {authenticated} | ALL | (lms_usuario_eh_gestor() AND lms_usuario_pertence_entidade(id_entidade)) | (lms_usuario_eh_gestor() AND lms_usuario_pertence_entidade(id_entidade))
`lms_submissao_atividade` | sim | não | lms_submissao_atividade: estudante insert own | {authenticated} | INSERT |  | (lms_usuario_eh_estudante() AND (id_matricula IN ( SELECT m.id    FROM (aca_matricula m      JOIN user_expandido ue ON ((ue.id = m.id_usuario)))   WHERE (ue.id_user = auth.uid()))))
`lms_submissao_atividade` | sim | não | lms_submissao_atividade: estudante select own | {authenticated} | SELECT | (lms_usuario_eh_estudante() AND (id_matricula IN ( SELECT m.id    FROM (aca_matricula m      JOIN user_expandido ue ON ((ue.id = m.id_usuario)))   WHERE (ue.id_user = auth.uid())))) | 
`lms_submissao_atividade` | sim | não | lms_submissao_atividade: estudante update own | {authenticated} | UPDATE | (lms_usuario_eh_estudante() AND (id_matricula IN ( SELECT m.id    FROM (aca_matricula m      JOIN user_expandido ue ON ((ue.id = m.id_usuario)))   WHERE (ue.id_user = auth.uid())))) | (lms_usuario_eh_estudante() AND (id_matricula IN ( SELECT m.id    FROM (aca_matricula m      JOIN user_expandido ue ON ((ue.id = m.id_usuario)))   WHERE (ue.id_user = auth.uid()))))
`lms_submissao_atividade` | sim | não | lms_submissao_atividade: gestor all | {authenticated} | ALL | (lms_usuario_eh_gestor() AND lms_usuario_pertence_entidade(id_entidade)) | (lms_usuario_eh_gestor() AND lms_usuario_pertence_entidade(id_entidade))
`produto` | sim | não | Produtos são visíveis para todos os autenticados | {public} | SELECT | (auth.role() = 'authenticated'::text) | 
`user_entidade_user` | sim | não | Somente admin pode atualizar user_entidade_user | {public} | UPDATE | ((auth.jwt() ->> 'papel'::text) = 'admin'::text) | 
`user_entidade_user` | sim | não | Somente admin pode deletar user_entidade_user | {public} | DELETE | ((auth.jwt() ->> 'papel'::text) = 'admin'::text) | 
`user_entidade_user` | sim | não | Somente admin pode inserir user_entidade_user | {public} | INSERT |  | ((auth.jwt() ->> 'papel'::text) = 'admin'::text)
`user_entidade_user` | sim | não | Usuário vê apenas suas próprias entidades | {public} | SELECT | (id_user IN ( SELECT user_expandido.id    FROM user_expandido   WHERE (user_expandido.id_user = ((auth.jwt() ->> 'sub'::text))::uuid))) | 
`user_entidades` | sim | não | Qualquer um pode ler user_entidades | {anon,authenticated} | SELECT | true | 
`user_entidades` | sim | não | Somente admin pode atualizar user_entidades | {public} | UPDATE | ((auth.jwt() ->> 'papel'::text) = 'admin'::text) | 
`user_entidades` | sim | não | Somente admin pode deletar user_entidades | {public} | DELETE | ((auth.jwt() ->> 'papel'::text) = 'admin'::text) | 
`user_entidades` | sim | não | Somente admin pode inserir user_entidades | {public} | INSERT |  | ((auth.jwt() ->> 'papel'::text) = 'admin'::text)
`user_expandido` | sim | não | Somente admin pode atualizar user_expandido | {public} | UPDATE | ((auth.jwt() ->> 'papel'::text) = 'admin'::text) | 
`user_expandido` | sim | não | Somente admin pode deletar user_expandido | {public} | DELETE | ((auth.jwt() ->> 'papel'::text) = 'admin'::text) | 
`user_expandido` | sim | não | Somente admin pode inserir user_expandido | {public} | INSERT |  | ((auth.jwt() ->> 'papel'::text) = 'admin'::text)
`user_expandido` | sim | não | Usuário vê apenas seu próprio user_expandido | {public} | SELECT | (id_user = ((auth.jwt() ->> 'sub'::text))::uuid) | 
`user_papeis` | sim | não | todos veem papeis | {authenticated} | SELECT | true | 
`user_papeis_auth` | sim | não | Somente admin pode atualizar user_papeis_auth | {public} | UPDATE | ((auth.jwt() ->> 'papel'::text) = 'admin'::text) | 
`user_papeis_auth` | sim | não | Somente admin pode deletar user_papeis_auth | {public} | DELETE | ((auth.jwt() ->> 'papel'::text) = 'admin'::text) | 
`user_papeis_auth` | sim | não | Somente admin pode inserir user_papeis_auth | {public} | INSERT |  | ((auth.jwt() ->> 'papel'::text) = 'admin'::text)
`user_papeis_auth` | sim | não | Usuário vê apenas seu próprio papel | {public} | SELECT | (id_user = ((auth.jwt() ->> 'sub'::text))::uuid) | 

## Observações para a revisão

- Policies com role `public` e predicados baseados em `auth.jwt()` precisam ser testadas com sessão ausente e autenticada; não são automaticamente públicas.
- `aca_resposta_form` aparece com policy ampla de escrita no catálogo consultado; isso bloqueia a aprovação de qualquer conversão que dependa dela sem redesign.
- Financeiro aparece com policies para `authenticated` e claims de papel/entidades; a migração para helpers por `auth.uid()` é decisão de contrato, não inferência.
- LMS usa helpers de estudante/gestor nas policies; cada operação ainda precisa de testes de matrícula, entidade e usuário.

