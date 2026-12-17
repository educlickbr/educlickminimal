-- Ajuste pontual do ambiente EduClick de testes, fora da esteira de migrations.
-- Mantém o início e as aulas existentes; não reproduz nem desloca o calendário.
-- A data final de 2026-12-31 mantém o ciclo de teste disponível em dezembro.
BEGIN;
DO $$
DECLARE
  v_fim date;
BEGIN
  SELECT c.data_fim INTO v_fim
  FROM public.aca_ciclo c
  WHERE c.id = 'e8697234-a0b0-4588-bce6-e9dfd30c3a40'
    AND c.descricao = 'Jornada do herói -26IIs'
    AND c.data_ini = DATE '2026-08-03'
    AND c.id_entidade = '00ca60ea-6667-482d-8a96-09b877707b08'
    AND EXISTS (SELECT 1 FROM public.aca_ciclo_programa cp
                WHERE cp.id_ciclo = c.id AND cp.id_programa = '4c157c1f-e4d8-490b-b546-991ac81ab487')
    AND NOT EXISTS (SELECT 1 FROM public.aca_ciclo_programa cp
                    WHERE cp.id_ciclo = c.id AND cp.id_programa <> '4c157c1f-e4d8-490b-b546-991ac81ab487')
  FOR UPDATE;

  IF NOT FOUND OR v_fim NOT IN (DATE '2026-09-23', DATE '2026-12-31') THEN
    RAISE EXCEPTION 'Ciclo de teste diferente do esperado; nenhum ajuste aplicado';
  END IF;
  IF EXISTS (SELECT 1 FROM public.aca_calendario cal WHERE cal.id_ciclo = 'e8697234-a0b0-4588-bce6-e9dfd30c3a40' AND cal.dt_hora_fim::date > DATE '2026-12-31') THEN
    RAISE EXCEPTION 'Há aula posterior ao novo fim; nenhum ajuste aplicado';
  END IF;
  UPDATE public.aca_ciclo SET data_fim = DATE '2026-12-31', modificado_em = now()
  WHERE id = 'e8697234-a0b0-4588-bce6-e9dfd30c3a40' AND data_fim = DATE '2026-09-23';
END;
$$;
COMMIT;
