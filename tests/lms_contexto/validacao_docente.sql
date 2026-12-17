SET ROLE authenticated;
SET test.papel = 'gestor';
DO $$ DECLARE x jsonb; BEGIN
 x := public.lms_upsert_avaliacao_completa('00000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','Nova',NULL,'[{"tipo":"multipla_escolha","enunciado":"Nova pergunta","pontuacao":2,"alternativas":[{"texto":"A","correta":true},{"texto":"B","correta":false}]}]'::jsonb);
 IF (x->>'success')::boolean IS NOT TRUE THEN RAISE EXCEPTION 'edição docente falhou: %', x; END IF;
 x := public.lms_get_avaliacao_completa('00000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001');
 IF jsonb_array_length(x#>'{perguntas,0,alternativas}') <> 2 OR x#>>'{perguntas,0,alternativas,0,correta}' IS DISTINCT FROM 'true' THEN RAISE EXCEPTION 'gabarito editado não retornou'; END IF;
END $$;
