-- Correção pontual derivada de pg_get_functiondef no remoto em 15/12/2026.
-- A avaliação completa contém gabarito e deve permanecer restrita à gestão.
-- Corrige os ORDER BY que referiam colunas ausentes das subconsultas.
-- Esta migration NÃO resolve a exposição direta de lms_resposta_possivel.correta.

CREATE OR REPLACE FUNCTION public.lms_get_avaliacao_completa(p_id_conteudo uuid, p_id_entidade uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_avaliacao RECORD;
    v_perguntas JSONB;
    v_result JSONB;
BEGIN
    IF public.lms_usuario_eh_gestor() IS NOT TRUE
       OR public.lms_usuario_pertence_entidade(p_id_entidade) IS NOT TRUE THEN
        RETURN jsonb_build_object('success', false, 'code', 'ACESSO_NEGADO', 'message', 'Acesso negado');
    END IF;

    SELECT av.*
    INTO v_avaliacao
    FROM public.lms_avaliacao av
    JOIN public.lms_conteudo c ON c.id = av.id_conteudo
    WHERE av.id_conteudo = p_id_conteudo
      AND c.id_entidade = p_id_entidade;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('avaliacao', 'null'::jsonb, 'perguntas', '[]'::jsonb);
    END IF;

    SELECT COALESCE((
        SELECT jsonb_agg(sub ORDER BY sub.ordem) FROM (
            SELECT
                p.id, p.tipo, p.enunciado, p.pontuacao, p.obrigatoria, p.ordem, p.id_arquivo,
                COALESCE((
                    SELECT jsonb_agg(alt ORDER BY alt.ordem) FROM (
                        SELECT rp.id, rp.texto, rp.correta, rp.ordem, rp.id_arquivo
                        FROM public.lms_resposta_possivel rp
                        WHERE rp.id_pergunta = p.id
                    ) alt
                ), '[]'::jsonb) AS alternativas
            FROM public.lms_pergunta p
            WHERE p.id_avaliacao = v_avaliacao.id
        ) sub
    ), '[]'::jsonb)
    INTO v_perguntas;

    SELECT jsonb_build_object(
        'avaliacao', jsonb_build_object(
            'id', v_avaliacao.id,
            'nome', v_avaliacao.nome,
            'descricao', v_avaliacao.descricao,
            'id_arquivo_referencia', v_avaliacao.id_arquivo_referencia,
            'ordem_perguntas', v_avaliacao.ordem_perguntas,
            'ambiente_seguro', COALESCE(v_avaliacao.ambiente_seguro, false),
            'autoavaliacao', COALESCE(v_avaliacao.autoavaliacao, false)
        ),
        'perguntas', v_perguntas
    ) INTO v_result;

    RETURN v_result;
END;
$function$
;

