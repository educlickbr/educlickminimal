-- ============================================================
-- Identidade acadêmica permanente e RLS por entidade
-- Data: 2026-12-09
--
-- user_expandido é a identidade de domínio. auth.uid() continua
-- sendo usado somente para identificar o ator autenticado atual;
-- nenhum registro acadêmico é associado diretamente a auth.users.
--
-- Esta migration corrige o núcleo usado por oferta, processos,
-- matrículas, formulários, diário e LMS. Claims legados de papel e
-- entidade deixam de ser usados nesses caminhos.
-- ============================================================

-- ------------------------------------------------------------
-- 1. Helpers canônicos para a ponte da sessão
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.app_current_user_expandido_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT ue.id
    FROM public.user_expandido AS ue
    WHERE ue.id_user = auth.uid()
    LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.app_current_user_belongs_entity(p_id_entidade uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT p_id_entidade IS NOT NULL
       AND EXISTS (
           SELECT 1
           FROM public.user_entidade_user AS ueu
           WHERE ueu.id_user = public.app_current_user_expandido_id()
             AND ueu.id_entidade = p_id_entidade
       );
$$;

CREATE OR REPLACE FUNCTION public.app_current_user_has_role(
    p_nome_papel text,
    p_id_entidade uuid DEFAULT NULL
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT auth.uid() IS NOT NULL
       AND p_nome_papel IS NOT NULL
       AND EXISTS (
           SELECT 1
           FROM public.user_papeis_auth AS pa
           JOIN public.user_papeis AS p
             ON p.id = pa.id_papel
           WHERE pa.id_user = auth.uid()
             AND p.nome = p_nome_papel
             AND (
                 p_id_entidade IS NULL
                 OR pa.id_entidade IS NULL
                 OR pa.id_entidade = p_id_entidade
             )
       );
$$;

CREATE OR REPLACE FUNCTION public.app_current_user_can_manage_entity(p_id_entidade uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT p_id_entidade IS NOT NULL
       AND (
           public.app_current_user_has_role('admin', p_id_entidade)
           OR (
               public.app_current_user_belongs_entity(p_id_entidade)
               AND EXISTS (
                   SELECT 1
                   FROM public.user_papeis_auth AS pa
                   JOIN public.user_papeis AS p
                     ON p.id = pa.id_papel
                   WHERE pa.id_user = auth.uid()
                     AND p.nome IN ('aca_admin_plataforma', 'aca_coordenador')
                     AND (pa.id_entidade IS NULL OR pa.id_entidade = p_id_entidade)
               )
           )
       );
$$;

CREATE OR REPLACE FUNCTION public.app_current_user_is_docente_for_cycle(
    p_id_entidade uuid,
    p_id_ciclo uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT public.app_current_user_belongs_entity(p_id_entidade)
       AND public.app_current_user_has_role('aca_docente', p_id_entidade)
       AND EXISTS (
           SELECT 1
           FROM public.aca_docente AS d
           JOIN public.aca_docente_modulo_componente_ciclo AS a
             ON a.id_docente = d.id
           WHERE d.id_entidade = p_id_entidade
             AND d.id_user_expandido = public.app_current_user_expandido_id()
             AND d.ativo IS TRUE
             AND a.id_ciclo = p_id_ciclo
       );
$$;

-- Só authenticated precisa executar esses helpers. As policies os chamam
-- internamente; anon não deve obter uma superfície RPC pública para eles.
REVOKE ALL ON FUNCTION public.app_current_user_expandido_id() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.app_current_user_belongs_entity(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.app_current_user_has_role(text, uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.app_current_user_can_manage_entity(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.app_current_user_is_docente_for_cycle(uuid, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.app_current_user_expandido_id() TO authenticated;
GRANT EXECUTE ON FUNCTION public.app_current_user_belongs_entity(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.app_current_user_has_role(text, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.app_current_user_can_manage_entity(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.app_current_user_is_docente_for_cycle(uuid, uuid) TO authenticated;

CREATE INDEX IF NOT EXISTS idx_user_entidade_user_user_entidade
    ON public.user_entidade_user (id_user, id_entidade);

-- A leitura administrativa do cadastro deixa de depender dos claims antigos.
CREATE OR REPLACE FUNCTION public.app_user_expandido_visivel_para_caller(
    p_id_user_expandido uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT p_id_user_expandido = public.app_current_user_expandido_id()
       OR EXISTS (
           SELECT 1
           FROM public.user_entidade_user AS target_ueu
           WHERE target_ueu.id_user = p_id_user_expandido
             AND public.app_current_user_can_manage_entity(target_ueu.id_entidade)
       );
$$;

-- ------------------------------------------------------------
-- 2. Policies das tabelas de identidade/ponte
-- ------------------------------------------------------------

DROP POLICY IF EXISTS "Usuário vê apenas suas próprias entidades"
    ON public.user_entidade_user;
CREATE POLICY "Usuário vê apenas suas próprias entidades"
    ON public.user_entidade_user
    FOR SELECT TO authenticated
    USING (id_user = public.app_current_user_expandido_id());

DROP POLICY IF EXISTS "Usuário vê apenas seu próprio user_expandido"
    ON public.user_expandido;
CREATE POLICY "Usuário vê apenas seu próprio user_expandido"
    ON public.user_expandido
    FOR SELECT TO authenticated
    USING (id_user = auth.uid());

DROP POLICY IF EXISTS "Usuário vê apenas seu próprio papel"
    ON public.user_papeis_auth;
CREATE POLICY "Usuário vê apenas seu próprio papel"
    ON public.user_papeis_auth
    FOR SELECT TO authenticated
    USING (id_user = auth.uid());

-- ------------------------------------------------------------
-- 3. Oferta acadêmica e formulários administrativos
-- ------------------------------------------------------------

DROP POLICY IF EXISTS "Gestão de Áreas Educacionais (Entidade)" ON public.aca_area;
CREATE POLICY aca_area_manager_all
    ON public.aca_area FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS "aca_programa: admin e membros podem ver" ON public.aca_programa;
DROP POLICY IF EXISTS aca_policy_all_access_aca_programa ON public.aca_programa;
CREATE POLICY aca_programa_manager_all
    ON public.aca_programa FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS aca_policy_all_access_aca_curso ON public.aca_curso;
CREATE POLICY aca_curso_manager_all
    ON public.aca_curso FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS aca_policy_all_access_aca_curso_modulo ON public.aca_curso_modulo;
CREATE POLICY aca_curso_modulo_manager_all
    ON public.aca_curso_modulo FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS "aca_modulo: admin e membros podem ver" ON public.aca_modulo;
DROP POLICY IF EXISTS aca_policy_all_access_aca_modulo ON public.aca_modulo;
CREATE POLICY aca_modulo_manager_all
    ON public.aca_modulo FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS "aca_modulo_componente: admin e membros podem ver" ON public.aca_modulo_componente;
DROP POLICY IF EXISTS aca_policy_all_access_aca_modulo_componente ON public.aca_modulo_componente;
CREATE POLICY aca_modulo_componente_manager_all
    ON public.aca_modulo_componente FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS "aca_componente: admin e membros podem ver" ON public.aca_componente;
DROP POLICY IF EXISTS aca_policy_all_access_aca_componente ON public.aca_componente;
CREATE POLICY aca_componente_manager_all
    ON public.aca_componente FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS "aca_ciclo: admin e membros podem ver" ON public.aca_ciclo;
DROP POLICY IF EXISTS aca_policy_all_access_aca_ciclo ON public.aca_ciclo;
CREATE POLICY aca_ciclo_manager_all
    ON public.aca_ciclo FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS "aca_ciclo_programa: admin e membros podem ver" ON public.aca_ciclo_programa;
DROP POLICY IF EXISTS aca_policy_all_access_aca_ciclo_programa ON public.aca_ciclo_programa;
CREATE POLICY aca_ciclo_programa_manager_all
    ON public.aca_ciclo_programa FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS "aca_calendario: admin e membros podem ver" ON public.aca_calendario;
DROP POLICY IF EXISTS aca_policy_all_access_aca_calendario ON public.aca_calendario;
CREATE POLICY aca_calendario_manager_all
    ON public.aca_calendario FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS "aca_form_config: select para membros da entidade" ON public.aca_form_config;
DROP POLICY IF EXISTS "aca_form_config: insert para membros da entidade" ON public.aca_form_config;
DROP POLICY IF EXISTS "aca_form_config: update para membros da entidade" ON public.aca_form_config;
DROP POLICY IF EXISTS "aca_form_config: delete para membros da entidade" ON public.aca_form_config;
CREATE POLICY aca_form_config_manager_all
    ON public.aca_form_config FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

-- ------------------------------------------------------------
-- 4. Processos, inscrições, matrículas e docentes
-- ------------------------------------------------------------

DROP POLICY IF EXISTS aca_policy_all_access_aca_processo_seletivo
    ON public.aca_processo_seletivo;
CREATE POLICY aca_processo_seletivo_manager_all
    ON public.aca_processo_seletivo FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS "aca_processo_seletivo_inscricoes: admin da entidade"
    ON public.aca_processo_seletivo_inscricoes;
CREATE POLICY aca_processo_seletivo_inscricoes_manager_all
    ON public.aca_processo_seletivo_inscricoes FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS aca_matricula_select_admin ON public.aca_matricula;
DROP POLICY IF EXISTS aca_matricula_insert_admin ON public.aca_matricula;
DROP POLICY IF EXISTS aca_matricula_update_admin ON public.aca_matricula;
CREATE POLICY aca_matricula_select_admin
    ON public.aca_matricula FOR SELECT TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade));
CREATE POLICY aca_matricula_insert_admin
    ON public.aca_matricula FOR INSERT TO authenticated
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));
CREATE POLICY aca_matricula_update_admin
    ON public.aca_matricula FOR UPDATE TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS "aca_docente: admin e aca_ podem tudo na entidade"
    ON public.aca_docente;
CREATE POLICY aca_docente_manager_all
    ON public.aca_docente FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

DROP POLICY IF EXISTS "aca_resposta_form: select para admin e membros da entidade"
    ON public.aca_resposta_form;
CREATE POLICY aca_resposta_form_manager_or_owner_select
    ON public.aca_resposta_form FOR SELECT TO authenticated
    USING (
        public.app_current_user_can_manage_entity(id_entidade)
        OR id_user_expandido = public.app_current_user_expandido_id()
    );

-- ------------------------------------------------------------
-- 5. Diário: gestor e docente usam a ponte expandida
-- ------------------------------------------------------------

DROP POLICY IF EXISTS aca_diario_select_autorizado ON public.aca_diario;
DROP POLICY IF EXISTS aca_diario_insert_autorizado ON public.aca_diario;
DROP POLICY IF EXISTS aca_diario_update_autorizado ON public.aca_diario;

CREATE POLICY aca_diario_manager_all
    ON public.aca_diario FOR ALL TO authenticated
    USING (public.app_current_user_can_manage_entity(id_entidade))
    WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

CREATE POLICY aca_diario_docente_select
    ON public.aca_diario FOR SELECT TO authenticated
    USING (public.app_current_user_is_docente_for_cycle(id_entidade, id_ciclo));

CREATE POLICY aca_diario_docente_insert
    ON public.aca_diario FOR INSERT TO authenticated
    WITH CHECK (public.app_current_user_is_docente_for_cycle(id_entidade, id_ciclo));

CREATE POLICY aca_diario_docente_update
    ON public.aca_diario FOR UPDATE TO authenticated
    USING (public.app_current_user_is_docente_for_cycle(id_entidade, id_ciclo))
    WITH CHECK (public.app_current_user_is_docente_for_cycle(id_entidade, id_ciclo));

-- ------------------------------------------------------------
-- 6. LMS: somente a resolução do ator/papel muda; o alvo continua
--    sendo matrícula -> user_expandido.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.lms_usuario_eh_estudante()
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path = public, pg_temp
AS $$
    SELECT public.app_current_user_expandido_id() IS NOT NULL
       AND public.app_current_user_has_role('aca_estudante', NULL);
$$;

CREATE OR REPLACE FUNCTION public.lms_usuario_eh_gestor()
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path = public, pg_temp
AS $$
    SELECT public.app_current_user_has_role('admin', NULL)
        OR public.app_current_user_has_role('aca_admin_plataforma', NULL)
        OR public.app_current_user_has_role('aca_coordenador', NULL)
        OR public.app_current_user_has_role('aca_docente', NULL);
$$;

CREATE OR REPLACE FUNCTION public.lms_usuario_pertence_entidade(p_id_entidade uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path = public, pg_temp
AS $$
    SELECT public.app_current_user_belongs_entity(p_id_entidade);
$$;

COMMENT ON FUNCTION public.app_current_user_expandido_id() IS
'Ponte de sessão: resolve auth.uid() para user_expandido.id. Nunca é identidade de domínio.';
COMMENT ON FUNCTION public.app_current_user_can_manage_entity(uuid) IS
'Autorização administrativa por user_papeis_auth + user_entidade_user; não usa claims JWT legados.';
COMMENT ON FUNCTION public.lms_usuario_pertence_entidade(uuid) IS
'Pertencimento do ator autenticado por user_expandido -> user_entidade_user; não usa auth.jwt entitades.';

