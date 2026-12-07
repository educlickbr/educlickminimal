import { ref } from "vue"
import { useAppStore } from "~~/stores/app"

export function useMeusCursos() {
  const store = useAppStore()
  const pedidos = ref<any[]>([])
  const loading = ref(true)

  async function carregar() {
    if (!store.initialized) await store.initSession()

    loading.value = true
    try {
      // A entidade e a identidade comercial são resolvidas pelo BFF a partir
      // da sessão/host. O cliente não escolhe tenant nem user_expandido.
      const res = await $fetch("/api/comercial/pedidos", {
        params: { status: "concluido", page: 1, limit: 50 },
      }) as any

      pedidos.value = Array.isArray(res?.itens) ? res.itens : []
    } catch {
      // Preserva o contrato visual atual: falha de consulta resulta em lista vazia.
      pedidos.value = []
    } finally {
      loading.value = false
    }
  }

  function entrarNoCurso(ped: any) {
    if (ped?.status !== "concluido") return
    void navigateTo("/minhas_atividades")
  }

  function formatarData(iso: string | null | undefined): string {
    if (!iso) return "—"
    return new Date(iso).toLocaleDateString("pt-BR")
  }

  return {
    pedidos,
    loading,
    carregar,
    entrarNoCurso,
    formatarData,
  }
}
