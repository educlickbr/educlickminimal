SET ROLE authenticated;
SET test.papel = 'aluno';
DO $$ DECLARE x jsonb; subid uuid; nota numeric; BEGIN
 IF (SELECT count(*) FROM public.lms_gabarito) <> 0 THEN RAISE EXCEPTION 'gabarito visível ao aluno'; END IF;
 BEGIN PERFORM correta FROM public.lms_resposta_possivel; RAISE EXCEPTION 'coluna antiga acessível'; EXCEPTION WHEN undefined_column THEN NULL; END;
 x := public.lms_iniciar_submissao_avaliacao('00000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000008');
 IF (x->>'success')::boolean IS NOT TRUE THEN RAISE EXCEPTION 'início falhou: %', x; END IF;
 subid := (x->>'id')::uuid;
 UPDATE public.lms_submissao_avaliacao SET nota_total=99 WHERE id=subid;
 IF FOUND THEN RAISE EXCEPTION 'aluno alterou nota diretamente'; END IF;
 x := public.lms_finalizar_submissao_avaliacao(subid,'00000000-0000-0000-0000-000000000001','[{"id_pergunta":"00000000-0000-0000-0000-000000000004","id_resposta_possivel":"00000000-0000-0000-0000-000000000005"}]');
 IF (x->>'success')::boolean IS NOT TRUE OR (x->>'nota_total')::numeric <> 1 THEN RAISE EXCEPTION 'correção automática falhou: %', x; END IF;
END $$;
SET test.papel = 'gestor';
DO $$ DECLARE x jsonb; BEGIN
 IF (SELECT count(*) FROM public.lms_gabarito) <> 1 THEN RAISE EXCEPTION 'gestor não vê gabarito'; END IF;
 x := public.lms_get_avaliacao_completa('00000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001');
 IF x#>>'{perguntas,0,alternativas,0,correta}' IS DISTINCT FROM 'true' THEN RAISE EXCEPTION 'consulta docente falhou'; END IF;
END $$;
