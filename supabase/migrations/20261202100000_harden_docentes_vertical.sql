-- Docentes — detalhe administrativo e compatibilidade de segurança.
--
-- Migration aplicada no projeto remoto após revisão local.
-- Não remove RPCs, tabelas, overloads ou rotas. A identidade de negócio
-- continua sendo public.user_expandido.id; auth.uid() só comprova a sessão
-- por meio das policies existentes.

CREATE OR REPLACE FUNCTION public.aca_get_docente_detalhes_admin(
    p_id_docente uuid,
    p_pergunta_ids uuid[] DEFAULT '{}'::uuid[]
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_docente record;
    v_respostas jsonb;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Usuário não autenticado.'
        );
    END IF;

    SELECT
        d.id,
        d.id_user_expandido,
        d.valor_hora_aula,
        d.id_entidade,
        d.ativo,
        ue.nome_completo,
        ue.email
    INTO v_docente
    FROM public.aca_docente AS d
    JOIN public.user_expandido AS ue
      ON ue.id = d.id_user_expandido
    WHERE d.id = p_id_docente;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Docente não encontrado.'
        );
    END IF;

    v_respostas := public.aca_get_respostas_usuario(
        v_docente.id_user_expandido,
        p_pergunta_ids
    );

    RETURN jsonb_build_object(
        'success', true,
        'docente', jsonb_build_object(
            'id', v_docente.id,
            'id_user_expandido', v_docente.id_user_expandido,
            'valor_hora_aula', v_docente.valor_hora_aula,
            'id_entidade', v_docente.id_entidade,
            'ativo', v_docente.ativo,
            'nome_completo', v_docente.nome_completo,
            'email', v_docente.email,
            'respostas', COALESCE(v_respostas, '{}'::jsonb)
        )
    );
END;
$function$;

REVOKE ALL ON FUNCTION public.aca_get_docente_detalhes_admin(uuid, uuid[])
    FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.aca_get_docente_detalhes_admin(uuid, uuid[])
    TO authenticated;

-- As RPCs administrativas já existentes mantêm assinatura, retorno e corpo.
-- O patch somente fixa a resolução de nomes e fecha callers públicos
-- acidentais; conversões DEFINER → INVOKER ficam em migrations próprias,
-- após validação individual de RLS e callers.
ALTER FUNCTION public.aca_get_editais_docente(uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_get_editais_para_dropdown(uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_get_inscricoes_edital(uuid, integer, integer)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_get_propostas_docente(uuid, text, integer, integer)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_get_vinculos_docente(uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_set_valor_hora_aula(uuid, integer, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_toggle_docente(uuid, boolean, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_upsert_docente(uuid, uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_upsert_edital_docente(uuid, text, text, date, date, text, uuid, uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_upsert_vinculos_docente(uuid, jsonb, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.aca_upsert_resposta_form(uuid, uuid, uuid, text, uuid, uuid)
    SET search_path = public, pg_temp;
ALTER FUNCTION public.frm_get_formularios_salvos(uuid)
    SET search_path = public, pg_temp;
