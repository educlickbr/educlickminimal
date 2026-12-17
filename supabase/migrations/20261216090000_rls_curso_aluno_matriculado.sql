-- Um aluno precisa ler o curso associado ao próprio programa matriculado para
-- que lms_get_programas_do_aluno (SECURITY INVOKER) retorne a matrícula.
-- A policy original do remoto concedia todas as operações somente ao gestor;
-- ela é desdobrada em uma policy por operação, preservando a escrita existente.
DROP POLICY aca_curso_manager_all ON public.aca_curso;

CREATE POLICY aca_curso_select ON public.aca_curso FOR SELECT TO authenticated
USING (
    public.app_current_user_can_manage_entity(id_entidade)
    OR EXISTS (
        SELECT 1
        FROM public.aca_programa p
        WHERE p.id_curso = aca_curso.id
          AND p.id_entidade = aca_curso.id_entidade
          AND public.app_current_user_has_program(p.id_entidade, p.id)
    )
);

CREATE POLICY aca_curso_insert ON public.aca_curso FOR INSERT TO authenticated
WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

CREATE POLICY aca_curso_update ON public.aca_curso FOR UPDATE TO authenticated
USING (public.app_current_user_can_manage_entity(id_entidade))
WITH CHECK (public.app_current_user_can_manage_entity(id_entidade));

CREATE POLICY aca_curso_delete ON public.aca_curso FOR DELETE TO authenticated
USING (public.app_current_user_can_manage_entity(id_entidade));
