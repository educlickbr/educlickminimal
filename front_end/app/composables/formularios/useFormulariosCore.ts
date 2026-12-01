/**
 * useFormulariosCore
 *
 * Composable compartilhado entre todas as tabs de formulários.
 */

import { useAppStore } from "~~/stores/app"

export const mapTipoPergunta: Record<string, string> = {
  text: "Texto Curto", textarea: "Texto Longo", number: "Número",
  email: "E-mail", data: "Data", date: "Data", select: "Seleção", file: "Arquivo",
}

export function useFormulariosCore() {
  const store = useAppStore()

  function getEntidadeAtivaId(): string | null {
    return store.entidade_ativa?.id || null
  }

  async function garantirEntidade(): Promise<string> {
    let id = getEntidadeAtivaId()
    if (!id) { await store.initSession(); id = getEntidadeAtivaId() }
    if (!id) throw new Error("Entidade ativa não encontrada")
    return id
  }

  function getTipoPerguntaLabel(tipo: string) {
    return mapTipoPergunta[tipo] || tipo
  }

  return { getEntidadeAtivaId, garantirEntidade, getTipoPerguntaLabel }
}
