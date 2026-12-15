-- ============================================================================
-- Gestão de faltas: reduz o custo das policies do portal do aluno.
--
-- A RPC é SECURITY INVOKER. As policies originais do portal faziam joins
-- encadeados em aca_matricula/aca_ciclo_programa para cada linha de
-- aca_calendario e aca_diario. Em bases maiores isso fazia a leitura do
-- diário exceder o statement_timeout, embora o aluno estivesse autorizado.
-- Os helpers abaixo são SECURITY DEFINER somente para a decisão RLS; eles
-- não expõem dados e mantêm o escopo por entidade, ciclo, programa e aluno.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.app_current_user_has_program(
    p_id_entidade UUID,
    p_id_programa UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
    SELECT p_id_entidade IS NOT NULL
       AND p_id_programa IS NOT NULL
       AND EXISTS (
           SELECT 1
           FROM public.user_entidade_user ueu
           JOIN public.aca_matricula m
             ON m.id_entidade = ueu.id_entidade
            AND m.id_usuario = ueu.id_user
           WHERE ueu.id_entidade = p_id_entidade
             AND ueu.id_user = public.app_current_user_expandido_id()
             AND m.id_programa = p_id_programa
       );
$function$;

CREATE OR REPLACE FUNCTION public.app_current_user_has_cycle(
    p_id_entidade UUID,
    p_id_ciclo UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
    SELECT p_id_entidade IS NOT NULL
       AND p_id_ciclo IS NOT NULL
       AND EXISTS (
           SELECT 1
           FROM public.user_entidade_user ueu
           JOIN public.aca_matricula m
             ON m.id_entidade = ueu.id_entidade
            AND m.id_usuario = ueu.id_user
           JOIN public.aca_ciclo_programa cp
             ON cp.id_entidade = m.id_entidade
            AND cp.id_programa = m.id_programa
            AND cp.id_ciclo = p_id_ciclo
           WHERE ueu.id_entidade = p_id_entidade
             AND ueu.id_user = public.app_current_user_expandido_id()
       );
$function$;

CREATE OR REPLACE FUNCTION public.app_current_user_has_cycle_program(
    p_id_entidade UUID,
    p_id_ciclo UUID,
    p_id_programa UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
    SELECT p_id_entidade IS NOT NULL
       AND p_id_ciclo IS NOT NULL
       AND p_id_programa IS NOT NULL
       AND EXISTS (
           SELECT 1
           FROM public.user_entidade_user ueu
           JOIN public.aca_matricula m
             ON m.id_entidade = ueu.id_entidade
            AND m.id_usuario = ueu.id_user
            AND m.id_programa = p_id_programa
           JOIN public.aca_ciclo_programa cp
             ON cp.id_entidade = m.id_entidade
            AND cp.id_programa = m.id_programa
            AND cp.id_ciclo = p_id_ciclo
           WHERE ueu.id_entidade = p_id_entidade
             AND ueu.id_user = public.app_current_user_expandido_id()
       );
$function$;

CREATE OR REPLACE FUNCTION public.app_current_user_has_module(
    p_id_entidade UUID,
    p_id_modulo UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
    SELECT p_id_entidade IS NOT NULL
       AND p_id_modulo IS NOT NULL
       AND EXISTS (
           SELECT 1
           FROM public.user_entidade_user ueu
           JOIN public.aca_matricula m
             ON m.id_entidade = ueu.id_entidade
            AND m.id_usuario = ueu.id_user
           JOIN public.aca_ciclo_programa cp
             ON cp.id_entidade = m.id_entidade
            AND cp.id_programa = m.id_programa
           JOIN public.aca_ciclo c
             ON c.id_entidade = cp.id_entidade
            AND c.id = cp.id_ciclo
            AND c.id_modulo = p_id_modulo
           WHERE ueu.id_entidade = p_id_entidade
             AND ueu.id_user = public.app_current_user_expandido_id()
       );
$function$;

CREATE OR REPLACE FUNCTION public.app_current_user_can_read_diario(
    p_id_entidade UUID,
    p_id_ciclo UUID,
    p_id_matricula UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
    SELECT p_id_entidade IS NOT NULL
       AND p_id_ciclo IS NOT NULL
       AND p_id_matricula IS NOT NULL
       AND EXISTS (
           SELECT 1
           FROM public.user_entidade_user ueu
           JOIN public.aca_matricula m
             ON m.id = p_id_matricula
            AND m.id_entidade = ueu.id_entidade
            AND m.id_usuario = ueu.id_user
           JOIN public.aca_ciclo_programa cp
             ON cp.id_entidade = m.id_entidade
            AND cp.id_programa = m.id_programa
            AND cp.id_ciclo = p_id_ciclo
           WHERE ueu.id_entidade = p_id_entidade
             AND ueu.id_user = public.app_current_user_expandido_id()
       );
$function$;

REVOKE ALL ON FUNCTION public.app_current_user_has_program(UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.app_current_user_has_cycle(UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.app_current_user_has_cycle_program(UUID, UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.app_current_user_has_module(UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.app_current_user_can_read_diario(UUID, UUID, UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.app_current_user_has_program(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.app_current_user_has_cycle(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.app_current_user_has_cycle_program(UUID, UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.app_current_user_has_module(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.app_current_user_can_read_diario(UUID, UUID, UUID) TO authenticated;

DROP POLICY IF EXISTS aca_diario_select_aluno ON public.aca_diario;
CREATE POLICY aca_diario_select_aluno
    ON public.aca_diario
    FOR SELECT TO authenticated
    USING (
        public.app_current_user_can_read_diario(id_entidade, id_ciclo, id_matricula)
    );

DROP POLICY IF EXISTS aca_calendario_select_aluno ON public.aca_calendario;
CREATE POLICY aca_calendario_select_aluno
    ON public.aca_calendario
    FOR SELECT TO authenticated
    USING (
        public.app_current_user_has_cycle(id_entidade, id_ciclo)
    );

DROP POLICY IF EXISTS aca_ciclo_select_aluno ON public.aca_ciclo;
CREATE POLICY aca_ciclo_select_aluno
    ON public.aca_ciclo
    FOR SELECT TO authenticated
    USING (
        public.app_current_user_has_cycle(id_entidade, id)
    );

DROP POLICY IF EXISTS aca_ciclo_programa_select_aluno ON public.aca_ciclo_programa;
CREATE POLICY aca_ciclo_programa_select_aluno
    ON public.aca_ciclo_programa
    FOR SELECT TO authenticated
    USING (
        public.app_current_user_has_cycle_program(id_entidade, id_ciclo, id_programa)
    );

DROP POLICY IF EXISTS aca_programa_select_aluno ON public.aca_programa;
CREATE POLICY aca_programa_select_aluno
    ON public.aca_programa
    FOR SELECT TO authenticated
    USING (
        public.app_current_user_has_program(id_entidade, id)
    );

DROP POLICY IF EXISTS aca_modulo_select_aluno ON public.aca_modulo;
CREATE POLICY aca_modulo_select_aluno
    ON public.aca_modulo
    FOR SELECT TO authenticated
    USING (
        public.app_current_user_has_module(id_entidade, id)
    );

CREATE INDEX IF NOT EXISTS idx_aca_matricula_entidade_usuario_programa
    ON public.aca_matricula (id_entidade, id_usuario, id_programa);

CREATE INDEX IF NOT EXISTS idx_aca_ciclo_programa_entidade_ciclo_programa
    ON public.aca_ciclo_programa (id_entidade, id_ciclo, id_programa);

CREATE INDEX IF NOT EXISTS idx_aca_ciclo_programa_entidade_programa_ciclo
    ON public.aca_ciclo_programa (id_entidade, id_programa, id_ciclo);

CREATE INDEX IF NOT EXISTS idx_aca_calendario_entidade_ciclo_inicio
    ON public.aca_calendario (id_entidade, id_ciclo, dt_hora_ini);

CREATE INDEX IF NOT EXISTS idx_aca_diario_entidade_ciclo_matricula_data_periodo
    ON public.aca_diario (id_entidade, id_ciclo, id_matricula, data_aula, periodo);

-- A lista de dias fora do calendário só precisa considerar os lançamentos da
-- matrícula corrente. Sem esse predicado, cada matrícula reprocessava todos
-- os diários do ciclo, mesmo os de outros alunos.
DO $fix$
DECLARE
    v_definition TEXT;
BEGIN
    SELECT pg_get_functiondef(
        'public.aca_get_gestao_faltas_aluno(uuid,text,uuid)'::regprocedure
    ) INTO v_definition;

    IF v_definition IS NULL THEN
        RAISE EXCEPTION 'RPC aca_get_gestao_faltas_aluno não encontrada.';
    END IF;

    IF position('AND d.id_matricula = b.id_matricula' IN v_definition) = 0 THEN
        v_definition := replace(
            v_definition,
            'AND d.id_ciclo = v_selected_cycle',
            'AND d.id_ciclo = v_selected_cycle' || chr(10)
                || '              AND d.id_matricula = b.id_matricula'
        );
        IF position('AND d.id_matricula = b.id_matricula' IN v_definition) = 0 THEN
            RAISE EXCEPTION 'Não foi possível restringir a leitura de aca_diario à matrícula corrente.';
        END IF;
        EXECUTE v_definition;
    END IF;
END;
$fix$;

