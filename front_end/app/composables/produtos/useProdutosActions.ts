import { ref, computed } from "vue";

export function useProdutosActions(deps: {
  toast: {
    showToast: (
      msg: string,
      opts?: { type?: "info" | "error" | "success" },
    ) => void;
  };
  refresh: () => Promise<void>;
  upsertOfertaLocal: (produtoId: string, ofertaData: any) => void;
}) {
  const isModalOpen = ref(false);
  const selectedItem = ref<any>(null);
  const filtroPrograma = ref<string | null>(null);
  const ofertaModalProdutoId = ref<string | null>(null);
  const ofertaEditData = ref<any>(null);

  function handleNew() {
    selectedItem.value = null;
    filtroPrograma.value = null;
    isModalOpen.value = true;
  }

  function handleNewForPrograma(programaId: string) {
    selectedItem.value = null;
    filtroPrograma.value = programaId;
    isModalOpen.value = true;
  }

  function handleEdit(produto: any) {
    selectedItem.value = { ...produto };
    filtroPrograma.value = null;
    isModalOpen.value = true;
  }

  function closeModal() {
    isModalOpen.value = false;
    selectedItem.value = null;
    filtroPrograma.value = null;
  }

  async function handleSave(data: any): Promise<boolean> {
    try {
      const res = (await $fetch("/api/comercial/produtos", {
        method: "POST",
        body: data,
      })) as any;

      if (res?.success) {
        deps.toast.showToast("Produto salvo com sucesso!", { type: "success" });
        await deps.refresh();
        closeModal();
        return true;
      }
      throw new Error(res?.message || "Erro ao salvar produto");
    } catch (e: any) {
      deps.toast.showToast(e?.message || "Erro ao salvar", { type: "error" });
      return false;
    }
  }

  function abrirNovaOferta(produtoId: string) {
    ofertaModalProdutoId.value = produtoId;
    ofertaEditData.value = null;
  }

  function abrirEditarOferta(ofertaData: any, produtoId: string) {
    ofertaModalProdutoId.value = produtoId;
    ofertaEditData.value = ofertaData;
  }

  function fecharModalOferta() {
    ofertaModalProdutoId.value = null;
    ofertaEditData.value = null;
  }

  async function handleSaveOferta(data: any): Promise<boolean> {
    try {
      const res = (await $fetch("/api/comercial/ofertas", {
        method: "POST",
        body: data,
      })) as any;

      if (res?.success) {
        deps.toast.showToast(
          data.id ? "Oferta atualizada!" : "Oferta criada com sucesso!",
          { type: "success" },
        );
        deps.upsertOfertaLocal(data.id_produto, {
          ...data,
          id: res.id || data.id,
        });
        fecharModalOferta();
        return true;
      }
      throw new Error(res?.message || "Erro ao salvar oferta");
    } catch (e: any) {
      deps.toast.showToast(e?.message || "Erro ao salvar oferta", {
        type: "error",
      });
      return false;
    }
  }

  return {
    isModalOpen: computed(() => isModalOpen.value),
    selectedItem: computed(() => selectedItem.value),
    filtroPrograma: computed(() => filtroPrograma.value),
    handleNew,
    handleNewForPrograma,
    handleEdit,
    closeModal,
    handleSave,
    ofertaModalProdutoId: computed(() => ofertaModalProdutoId.value),
    ofertaEditData: computed(() => ofertaEditData.value),
    abrirNovaOferta,
    abrirEditarOferta,
    fecharModalOferta,
    handleSaveOferta,
  };
}
