import { watch } from "vue";
import { useProcessos } from "./useProcessos";
import { useProcessosAvaliacao } from "./useProcessosAvaliacao";
import { useProcessosCore } from "./useProcessosCore";
import { useProcessosDetalhes } from "./useProcessosDetalhes";

export function useProcessosPage() {
  const core = useProcessosCore();
  const lista = useProcessos(core);
  const detalhes = useProcessosDetalhes();
  let initialized = false;

  const avaliacao = useProcessosAvaliacao({
    onAvaliado: ({ idInscricao, campo, valor }) => {
      const item = lista.inscricoes.value.find((inscricao: any) =>
        inscricao.id === idInscricao,
      );
      if (item) item[campo] = valor;
    },
  });

  async function init() {
    await core.init();
    await lista.fetchInscricoes(
      core.activeTab.value === "todas" ? null : core.activeTab.value,
    );
    initialized = true;
  }

  watch(
    [
      core.activeTab,
      lista.filtroAnoSemestre,
      lista.filtroBusca,
      lista.pagina,
    ],
    () => {
      if (!initialized) return;
      const areaId =
        core.activeTab.value === "todas" ? null : core.activeTab.value;
      void lista.fetchInscricoes(areaId);
    },
  );

  function abrirDetalhes(id: string) {
    void detalhes.abrir(id);
  }

  function abrirAvaliacao(id: string, dados: any) {
    avaliacao.abrir(id, dados);
  }

  return {
    core,
    lista,
    detalhes,
    avaliacao,
    init,
    abrirDetalhes,
    abrirAvaliacao,
  };
}

export type ProcessosPageContext = ReturnType<typeof useProcessosPage>;
