RESET ROLE;
INSERT INTO public.aca_matricula VALUES ('00000000-0000-0000-0000-000000000010','00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000006','00000000-0000-0000-0000-000000000007');
SET ROLE authenticated;
SET test.papel = 'aluno';
DO $$ DECLARE x jsonb; subid uuid; bloqueou boolean := false; BEGIN
 x := public.lms_iniciar_submissao_avaliacao_contextual('00000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000010','00000000-0000-0000-0000-000000000009');
 IF (x->>'success')::boolean IS NOT TRUE THEN RAISE EXCEPTION 'início falhou: %', x; END IF;
 subid := (x->>'id')::uuid;
 BEGIN
  PERFORM public.lms_finalizar_submissao_avaliacao(subid,'00000000-0000-0000-0000-000000000001','[{"id_pergunta":"00000000-0000-0000-0000-000000000099"}]');
 EXCEPTION WHEN insufficient_privilege THEN bloqueou := true;
 END;
 IF NOT bloqueou THEN RAISE EXCEPTION 'pergunta de outra prova não foi bloqueada'; END IF;
 IF (SELECT status FROM public.lms_submissao_avaliacao WHERE id=subid) <> 'em_andamento' THEN RAISE EXCEPTION 'resposta inválida alterou submissão'; END IF;
END $$;
