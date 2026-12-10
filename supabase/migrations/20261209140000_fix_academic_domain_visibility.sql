-- ============================================================
-- Corrige visibilidade administrativa de identidades acadêmicas
-- Data: 2026-12-09
--
-- Pessoas acadêmicas podem existir antes de Auth e, em fixtures
-- antigas, podem não ter ainda uma linha em user_entidade_user.
-- Matrícula, inscrição ou vínculo docente também são evidências
-- suficientes para o gestor da entidade ler o user_expandido.
-- ============================================================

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
       )
       OR EXISTS (
           SELECT 1
           FROM public.aca_matricula AS m
           WHERE m.id_usuario = p_id_user_expandido
             AND public.app_current_user_can_manage_entity(m.id_entidade)
       )
       OR EXISTS (
           SELECT 1
           FROM public.aca_processo_seletivo_inscricoes AS i
           WHERE i.id_usuario = p_id_user_expandido
             AND public.app_current_user_can_manage_entity(i.id_entidade)
       )
       OR EXISTS (
           SELECT 1
           FROM public.aca_docente AS d
           WHERE d.id_user_expandido = p_id_user_expandido
             AND public.app_current_user_can_manage_entity(d.id_entidade)
       )
       OR EXISTS (
           SELECT 1
           FROM public.aca_resposta_form AS r
           WHERE r.id_user_expandido = p_id_user_expandido
             AND public.app_current_user_can_manage_entity(r.id_entidade)
       );
$$;

-- Backfill idempotente: user_entidade_user é vínculo de domínio e não
-- exige Auth. Ele permanece quando a credencial Auth for desvinculada.
INSERT INTO public.user_entidade_user (id_entidade, id_user)
SELECT DISTINCT d.id_entidade, d.id_user
FROM (
    SELECT m.id_entidade, m.id_usuario AS id_user
    FROM public.aca_matricula AS m
    WHERE m.id_usuario IS NOT NULL
    UNION
    SELECT i.id_entidade, i.id_usuario AS id_user
    FROM public.aca_processo_seletivo_inscricoes AS i
    WHERE i.id_usuario IS NOT NULL
    UNION
    SELECT d.id_entidade, d.id_user_expandido AS id_user
    FROM public.aca_docente AS d
    WHERE d.id_user_expandido IS NOT NULL
) AS d
WHERE d.id_entidade IS NOT NULL
  AND d.id_user IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM public.user_entidade_user AS ueu
      WHERE ueu.id_entidade = d.id_entidade
        AND ueu.id_user = d.id_user
  );

COMMENT ON FUNCTION public.app_user_expandido_visivel_para_caller(uuid) IS
'Gestores leem identidades pela relação de entidade ou por registros acadêmicos (matrícula, inscrição, docente ou formulário), mesmo sem Auth.';

