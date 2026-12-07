import { watch } from "vue";
import { useProcessos } from "./useProcessos";
import { useProcessosAvaliacao } from "./useProcessosAvaliacao";
import { useProcessosCore } from "./useProcessosCore";
import { useProcessosDashboard } from "./useProcessosDashboard";
import { useProcessosDetalhes } from "./useProcessosDetalhes";

export function useProcessosPage() {
  const core = useProcessosCore();
  const lista = useProcessos(core);
  const dashboard = useProcessosDashboard(core);
  const detalhes = useProcessosDetalhes();
  let initialized = false;

  async function recarregarDashboard() {
    await dashboard.fetchDashboard(lista.filtroAnoSemestre.value || undefined);
  }

  const avaliacao = useProcessosAvaliacao({
    onAvaliado: ({ idInscricao, campo, valor }) => {
      const item = lista.inscricoes.value.find((inscricao: any) =>
        inscricao.id === idInscricao,
      );
      if (item) item[campo] = valor;
      void recarregarDashboard();
    },
  });

  async function init() {
    await core.init();
    await Promise.all([
      lista.fetchInscricoes(
        core.activeTab.value === "todas" ? null : core.activeTab.value,
      ),
      recarregarDashboard(),
    ]);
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

  watch(lista.filtroAnoSemestre, () => {
    if (!initialized) return;
    void recarregarDashboard();
  });

  function abrirDetalhes(id: string) {
    void detalhes.abrir(id);
  }

  function abrirAvaliacao(id: string, dados: any) {
    avaliacao.abrir(id, dados);
  }

  return {
    core,
    lista,
    dashboard,
    detalhes,
    avaliacao,
    init,
    abrirDetalhes,
    abrirAvaliacao,
  };
}

export type ProcessosPageContext = ReturnType<typeof useProcessosPage>;
