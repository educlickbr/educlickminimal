-- ============================================================
-- Ciclos — quantidade de períodos por aula
-- Data: 2026-12-08
--
-- O número de períodos pertence ao ciclo, porque o ciclo define
-- como a execução temporal do módulo acontece. O valor padrão 1
-- preserva os ciclos já existentes.
-- ============================================================

ALTER TABLE public.aca_ciclo
    ADD COLUMN IF NOT EXISTS quantidade_periodos SMALLINT NOT NULL DEFAULT 1;

ALTER TABLE public.aca_ciclo
    DROP CONSTRAINT IF EXISTS aca_ciclo_quantidade_periodos_check;

ALTER TABLE public.aca_ciclo
    ADD CONSTRAINT aca_ciclo_quantidade_periodos_check
    CHECK (quantidade_periodos BETWEEN 1 AND 4);

COMMENT ON COLUMN public.aca_ciclo.quantidade_periodos IS
    'Quantidade de períodos que compõem cada aula do ciclo, de 1 a 4.';

-- Backfill explícito para bases que já possuíam ciclos antes desta coluna.
UPDATE public.aca_ciclo
SET quantidade_periodos = 1
WHERE quantidade_periodos IS NULL;

-- A assinatura intermediária com ano/semestre, mas sem turno, não é mais
-- usada. As assinaturas históricas de 8 e 10 argumentos são mantidas como
-- wrappers para não quebrar callers existentes.
DROP FUNCTION IF EXISTS public.aca_upsert_ciclo_v1(
    uuid, uuid, uuid, uuid, text, varchar, date, date, uuid
);

DROP FUNCTION IF EXISTS public.aca_upsert_ciclo_v1(
    uuid, uuid, uuid, uuid, text, varchar, public.tipo_turno, date, date, uuid
);

-- ============================================================
-- RPC: aca_upsert_ciclo_v1
-- Descrição: Cria/atualiza ciclo e mantém o vínculo opcional com programa.
-- ============================================================

CREATE OR REPLACE FUNCTION public.aca_upsert_ciclo_v1(
    p_id UUID DEFAULT NULL,
    p_id_entidade UUID DEFAULT NULL,
    p_id_modulo UUID DEFAULT NULL,
    p_id_programa UUID DEFAULT NULL,
    p_descricao TEXT DEFAULT NULL,
    p_ano_semestre VARCHAR DEFAULT NULL,
    p_turno public.tipo_turno DEFAULT NULL,
    p_quantidade_periodos SMALLINT DEFAULT NULL,
    p_data_ini DATE DEFAULT NULL,
    p_data_fim DATE DEFAULT NULL,
    p_usuario_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_id_ciclo UUID;
    v_quantidade_periodos SMALLINT := COALESCE(p_quantidade_periodos, 1);
BEGIN
    IF p_id_entidade IS NULL OR p_id_modulo IS NULL THEN
        RAISE EXCEPTION 'ID da entidade e do módulo são obrigatórios';
    END IF;

    IF p_quantidade_periodos IS NOT NULL
       AND p_quantidade_periodos NOT BETWEEN 1 AND 4 THEN
        RAISE EXCEPTION 'A quantidade de períodos deve estar entre 1 e 4';
    END IF;

    INSERT INTO public.aca_ciclo (
        id,
        id_entidade,
        id_modulo,
        descricao,
        ano_semestre,
        turno,
        quantidade_periodos,
        data_ini,
        data_fim,
        criado_por,
        modificado_por,
        modificado_em
    )
    VALUES (
        COALESCE(p_id, gen_random_uuid()),
        p_id_entidade,
        p_id_modulo,
        p_descricao,
        p_ano_semestre,
        p_turno,
        v_quantidade_periodos,
        p_data_ini,
        p_data_fim,
        p_usuario_id,
        p_usuario_id,
        NOW()
    )
    ON CONFLICT (id) DO UPDATE SET
        id_modulo           = COALESCE(p_id_modulo, aca_ciclo.id_modulo),
        descricao           = COALESCE(p_descricao, aca_ciclo.descricao),
        ano_semestre        = p_ano_semestre,
        turno               = COALESCE(p_turno, aca_ciclo.turno),
        quantidade_periodos = COALESCE(
            p_quantidade_periodos,
            aca_ciclo.quantidade_periodos
        ),
        data_ini            = COALESCE(p_data_ini, aca_ciclo.data_ini),
        data_fim            = COALESCE(p_data_fim, aca_ciclo.data_fim),
        modificado_por      = p_usuario_id,
        modificado_em       = NOW()
    RETURNING id, quantidade_periodos
    INTO v_id_ciclo, v_quantidade_periodos;

    IF p_id_programa IS NOT NULL THEN
        INSERT INTO public.aca_ciclo_programa (
            id_ciclo,
            id_programa,
            id_entidade,
            criado_por
        )
        VALUES (v_id_ciclo, p_id_programa, p_id_entidade, p_usuario_id)
        ON CONFLICT DO NOTHING;
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'id', v_id_ciclo,
        'quantidade_periodos', v_quantidade_periodos,
        'message', 'Ciclo salvo com sucesso'
    );
END;
$$;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_ciclo_v1(
    uuid, uuid, uuid, uuid, text, varchar, public.tipo_turno, smallint, date, date, uuid
) FROM PUBLIC, anon, service_role;

GRANT EXECUTE ON FUNCTION public.aca_upsert_ciclo_v1(
    uuid, uuid, uuid, uuid, text, varchar, public.tipo_turno, smallint, date, date, uuid
) TO authenticated;

-- Compatibilidade com callers que ainda não conhecem quantidade_periodos.
CREATE OR REPLACE FUNCTION public.aca_upsert_ciclo_v1(
    p_id UUID DEFAULT NULL,
    p_id_entidade UUID DEFAULT NULL,
    p_id_modulo UUID DEFAULT NULL,
    p_id_programa UUID DEFAULT NULL,
    p_descricao TEXT DEFAULT NULL,
    p_data_ini DATE DEFAULT NULL,
    p_data_fim DATE DEFAULT NULL,
    p_usuario_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
    RETURN public.aca_upsert_ciclo_v1(
        p_id => p_id,
        p_id_entidade => p_id_entidade,
        p_id_modulo => p_id_modulo,
        p_id_programa => p_id_programa,
        p_descricao => p_descricao,
        p_quantidade_periodos => NULL,
        p_data_ini => p_data_ini,
        p_data_fim => p_data_fim,
        p_usuario_id => p_usuario_id
    );
END;
$$;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_ciclo_v1(
    uuid, uuid, uuid, uuid, text, date, date, uuid
) FROM PUBLIC, anon, service_role;

GRANT EXECUTE ON FUNCTION public.aca_upsert_ciclo_v1(
    uuid, uuid, uuid, uuid, text, date, date, uuid
) TO authenticated;

CREATE OR REPLACE FUNCTION public.aca_upsert_ciclo_v1(
    p_id UUID DEFAULT NULL,
    p_id_entidade UUID DEFAULT NULL,
    p_id_modulo UUID DEFAULT NULL,
    p_id_programa UUID DEFAULT NULL,
    p_descricao TEXT DEFAULT NULL,
    p_ano_semestre VARCHAR DEFAULT NULL,
    p_turno public.tipo_turno DEFAULT NULL,
    p_data_ini DATE DEFAULT NULL,
    p_data_fim DATE DEFAULT NULL,
    p_usuario_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
    RETURN public.aca_upsert_ciclo_v1(
        p_id => p_id,
        p_id_entidade => p_id_entidade,
        p_id_modulo => p_id_modulo,
        p_id_programa => p_id_programa,
        p_descricao => p_descricao,
        p_ano_semestre => p_ano_semestre,
        p_turno => p_turno,
        p_quantidade_periodos => NULL,
        p_data_ini => p_data_ini,
        p_data_fim => p_data_fim,
        p_usuario_id => p_usuario_id
    );
END;
$$;

REVOKE EXECUTE ON FUNCTION public.aca_upsert_ciclo_v1(
    uuid, uuid, uuid, uuid, text, varchar, public.tipo_turno, date, date, uuid
) FROM PUBLIC, anon, service_role;

GRANT EXECUTE ON FUNCTION public.aca_upsert_ciclo_v1(
    uuid, uuid, uuid, uuid, text, varchar, public.tipo_turno, date, date, uuid
) TO authenticated;

-- Retorno usado pelo editor de programas, agora incluindo a configuração
-- que pertence ao ciclo.
CREATE OR REPLACE FUNCTION public.aca_get_ciclos_do_programa(
    p_id_programa UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
    RETURN COALESCE((
        SELECT jsonb_agg(
            jsonb_build_object(
                'id_ciclo', c.id,
                'id_modulo', c.id_modulo,
                'nome_modulo', m.nome_modulo,
                'descricao', c.descricao,
                'data_ini', c.data_ini,
                'data_fim', c.data_fim,
                'ano_semestre', c.ano_semestre,
                'turno', c.turno,
                'quantidade_periodos', c.quantidade_periodos,
                'id_vinculo', cp.id
            )
            ORDER BY c.data_ini ASC
        )
        FROM public.aca_ciclo_programa cp
        JOIN public.aca_ciclo c ON c.id = cp.id_ciclo
        JOIN public.aca_modulo m ON m.id = c.id_modulo
        WHERE cp.id_programa = p_id_programa
    ), '[]'::jsonb);
END;
$$;

ALTER FUNCTION public.aca_get_ciclos_do_programa(uuid)
    SET search_path = public, pg_temp;

