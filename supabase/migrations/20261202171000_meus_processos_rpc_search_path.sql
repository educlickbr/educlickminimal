-- ============================================================
-- RPC: aca_get_minhas_inscricoes — proteção de search_path
-- Data: 2026-12-02
-- Descrição: fixa o search_path sem alterar assinatura, retorno ou lógica.
-- ============================================================

ALTER FUNCTION public.aca_get_minhas_inscricoes(integer, integer)
  SET search_path = public, pg_temp;
