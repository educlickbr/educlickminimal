-- ============================================================
-- RPC: lms_aluno_marcar_progresso
-- Data: 2026-12-02
-- Descrição: registra progresso do aluno sem leitura/escrita direta
--            de tabelas no BFF.
-- ============================================================

CREATE OR REPLACE FUNCTION public.lms_aluno_marcar_progresso(
    p_id_conteudo UUID,
    p_id_entidade UUID,
    p_id_matricula UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_user_expandido UUID := public.lms_user_expandido_id();
BEGIN
    IF v_user_expandido IS NULL
       OR NOT public.lms_usuario_eh_estudante()
       OR NOT public.lms_usuario_pertence_entidade(p_id_entidade) THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    END IF;

    IF NOT EXISTS (
        SELECT 1
          FROM public.aca_matricula m
         WHERE m.id = p_id_matricula
           AND m.id_entidade = p_id_entidade
           AND m.id_usuario = v_user_expandido
    ) THEN
        RETURN jsonb_build_object('success', false, 'code', 'MATRICULA_INVALIDA', 'message', 'Matrícula não pertence ao usuário autenticado');
    END IF;

    INSERT INTO public.lms_progresso_aluno (
        id_entidade, id_conteudo, id_matricula, concluido, visto_em
    )
    VALUES (
        p_id_entidade, p_id_conteudo, p_id_matricula, true, NOW()
    )
    ON CONFLICT (id_conteudo, id_matricula) DO UPDATE
       SET concluido = true,
           visto_em = NOW(),
           modificado_em = NOW();

    RETURN jsonb_build_object('success', true);
END;
$$;

REVOKE ALL ON FUNCTION public.lms_aluno_marcar_progresso(uuid, uuid, uuid) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_aluno_marcar_progresso(uuid, uuid, uuid) TO authenticated;
