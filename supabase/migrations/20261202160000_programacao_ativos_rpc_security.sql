-- ============================================================
-- RPC: lms_list_curriculo_ativos
-- Data: 2026-12-02
-- Descrição: substitui a leitura direta do BFF por uma RPC invoker
--            para o endpoint legado de ativos do currículo.
--
-- A função continua submetida ao RLS de lms_conteudo_operacional:
-- o caller precisa estar autenticado e ser gestor da entidade. Não há
-- SECURITY DEFINER, service_role ou exposição para anon.
-- ============================================================

CREATE OR REPLACE FUNCTION public.lms_list_curriculo_ativos(
    p_id_programa UUID,
    p_id_entidade UUID
)
RETURNS JSONB
LANGUAGE sql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
    SELECT jsonb_build_object(
        'itens',
        COALESCE(
            jsonb_agg(
                jsonb_build_object(
                    'id', o.id,
                    'id_conteudo', o.id_conteudo,
                    'ativo', o.ativo,
                    'destaque', o.destaque,
                    'data_disponivel', o.data_disponivel,
                    'data_entrega_limite', o.data_entrega_limite,
                    'duracao_minutos', o.duracao_minutos,
                    'tentativas_permitidas', o.tentativas_permitidas,
                    'pontuacao_maxima', o.pontuacao_maxima
                )
                ORDER BY o.id
            ),
            '[]'::jsonb
        )
    )
    FROM public.lms_conteudo_operacional o
    WHERE o.id_programa = p_id_programa
      AND o.id_entidade = p_id_entidade
      AND o.id_area IS NULL
      AND o.id_componente IS NULL
      AND o.id_modulo IS NULL
      AND o.id_ciclo IS NULL
      AND o.id_calendario IS NULL;
$$;

REVOKE EXECUTE ON FUNCTION public.lms_list_curriculo_ativos(UUID, UUID)
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.lms_list_curriculo_ativos(UUID, UUID)
    TO authenticated;
