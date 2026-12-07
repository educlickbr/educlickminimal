import { useAppStore } from "~~/stores/app"

/** Contexto de entidade da página /atribuicao. */
export function useAtribuicaoCore() {
  const store = useAppStore()

  function isEntidadeAcademica(entidade: any): boolean {
    return entidade?.tipo === "empresa" &&
      Array.isArray(entidade.produtos) &&
      entidade.produtos.some((produto: any) => produto.slug === "academico")
  }

  function getEntidadeAtivaId(): string | null {
    const ativaId = store.entidade_ativa?.id
    const entidadeAtiva = (store.entidades || []).find((entidade: any) => entidade.id === ativaId)
      || store.entidade_ativa

    return isEntidadeAcademica(entidadeAtiva) ? entidadeAtiva.id : null
  }

  async function garantirEntidade(): Promise<string> {
    let id = getEntidadeAtivaId()
    if (!id) {
      await store.initSession()
      id = getEntidadeAtivaId()
    }
    if (!id) {
      throw new Error("Entidade ativa compatível com o produto acadêmico não encontrada")
    }
    return id
  }

  return { getEntidadeAtivaId, garantirEntidade }
}
