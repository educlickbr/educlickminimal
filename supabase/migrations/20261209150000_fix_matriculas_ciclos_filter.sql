-- ============================================================
-- Corrige o filtro de ciclos na página de matrículas
-- Data: 2026-12-09
--
-- O filtro deve listar todos os ciclos vinculados a programas da
-- entidade, inclusive ciclos que ainda não têm matrículas. A lista
-- de matrículas continua sendo filtrada separadamente pelo RPC de
-- consulta; esta função alimenta apenas as opções do filtro.
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_get_turmas_para_matriculas(
    p_id_entidade UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_itens JSONB;
BEGIN
    SELECT jsonb_agg(
        jsonb_build_object(
            'id', c.id,
            'nome_turma', c.descricao,
            'ano_semestre', c.ano_semestre,
            'programa_descricao', prog.descricao,
            'nome_area', a.nome_area
        )
        ORDER BY c.data_ini DESC, c.id
    ) INTO v_itens
    FROM public.aca_ciclo AS c
    JOIN public.aca_ciclo_programa AS cp
      ON cp.id_ciclo = c.id
     AND cp.id_entidade = p_id_entidade
    JOIN public.aca_programa AS prog
      ON prog.id = cp.id_programa
     AND prog.id_entidade = p_id_entidade
    LEFT JOIN public.aca_area AS a
      ON a.id = prog.id_area
    WHERE c.id_entidade = p_id_entidade;

    RETURN jsonb_build_object(
        'success', true,
        'itens', COALESCE(v_itens, '[]'::jsonb)
    );
END;
$$;

REVOKE ALL ON FUNCTION public.aca_get_turmas_para_matriculas(UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_turmas_para_matriculas(UUID)
    TO authenticated;

