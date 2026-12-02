import { watch } from "vue";
import { useMatriculas } from "./useMatriculas";
import { useMatriculasAcoes } from "./useMatriculasAcoes";
import { useMatriculasCore } from "./useMatriculasCore";
import { useMatriculasDetalhes } from "./useMatriculasDetalhes";

export function useMatriculasPage() {
    const core = useMatriculasCore();
    const lista = useMatriculas(core);
    const detalhes = useMatriculasDetalhes();
    let initialized = false;

    async function recarregar() {
        const areaId = core.activeTab.value === "todas" ? null : core.activeTab.value;
        await lista.fetchMatriculas(areaId);
    }

    const acoes = useMatriculasAcoes({
        onInativada: (idMatricula) => {
            lista.atualizarStatusInPlace(idMatricula, "inativa");
            void recarregar();
        },
    });

    async function init() {
        await core.init();
        await lista.fetchTurmas();
        await recarregar();
        initialized = true;
    }

    watch(
        [
            core.activeTab,
            lista.filtroAnoSemestre,
            lista.filtroTurma,
            lista.filtroBusca,
            lista.filtroStatus,
        ],
        () => {
            if (!initialized) return;
            if (lista.pagina.value !== 1) {
                lista.pagina.value = 1;
                return;
            }
            void recarregar();
        },
    );

    watch(lista.pagina, () => {
        if (initialized) void recarregar();
    });

    function abrirDetalhes(id: string) {
        void detalhes.abrir(id);
    }

    function abrirInativacao(id: string, dados: any) {
        acoes.abrir(id, dados);
    }

    return {
        core,
        lista,
        detalhes,
        acoes,
        init,
        abrirDetalhes,
        abrirInativacao,
    };
}

export type MatriculasPageContext = ReturnType<typeof useMatriculasPage>;
