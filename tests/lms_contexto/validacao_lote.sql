SET ROLE authenticated;
SET test.papel = 'aluno';
DO $$ DECLARE lote jsonb; unico jsonb; esc jsonb := '[{"chave":"programa","tipo":"programa","id":"00000000-0000-0000-0000-000000000007"},{"chave":"componente:1","tipo":"componente","id":"00000000-0000-0000-0000-000000000021"},{"chave":"modulo:vazio","tipo":"modulo","id":"00000000-0000-0000-0000-000000000022"}]'; e jsonb; BEGIN
 lote := public.lms_get_conteudos_do_aluno_lote('00000000-0000-0000-0000-000000000007','00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000008',esc);
 IF (lote->>'success')::boolean IS NOT TRUE THEN RAISE EXCEPTION 'lote falhou: %',lote; END IF;
 FOR e IN SELECT value FROM jsonb_array_elements(esc) LOOP
  unico := public.lms_get_conteudos_do_aluno('00000000-0000-0000-0000-000000000007','00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000008',e->>'tipo',(e->>'id')::uuid);
  IF lote->'escopos'->(e->>'chave') IS DISTINCT FROM unico->'conteudos' THEN RAISE EXCEPTION 'divergência no escopo %',e->>'chave'; END IF;
 END LOOP;
 lote := public.lms_get_conteudos_do_aluno_lote('00000000-0000-0000-0000-000000000007','00000000-0000-0000-0000-000000000099','00000000-0000-0000-0000-000000000008',esc);
 IF lote->>'code' IS DISTINCT FROM 'ACESSO_NEGADO' THEN RAISE EXCEPTION 'outra entidade autorizada'; END IF;
 lote := public.lms_get_conteudos_do_aluno_lote('00000000-0000-0000-0000-000000000007','00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000099',esc);
 IF lote->>'code' IS DISTINCT FROM 'ACESSO_NEGADO' THEN RAISE EXCEPTION 'outra matrícula autorizada'; END IF;
 lote := public.lms_get_conteudos_do_aluno_lote('00000000-0000-0000-0000-000000000007','00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000008',esc || esc);
 IF lote->>'code' IS DISTINCT FROM 'ESCOPOS_INVALIDOS' THEN RAISE EXCEPTION 'chaves duplicadas não rejeitadas'; END IF;
END $$;
