import { watch } from "vue";
import { useMatriculas } from "./useMatriculas";
import { useMatriculasAcoes } from "./useMatriculasAcoes";
import { useMatriculasCore } from "./useMatriculasCore";
import { useMatriculasDashboard } from "./useMatriculasDashboard";
import { useMatriculasDetalhes } from "./useMatriculasDetalhes";

export function useMatriculasPage() {
    const core = useMatriculasCore();
    const lista = useMatriculas(core);
    const dashboard = useMatriculasDashboard(core);
    const detalhes = useMatriculasDetalhes();
    let initialized = false;

    async function recarregar() {
        const areaId =
            core.activeTab.value === "todas" ? null : core.activeTab.value;
        await lista.fetchMatriculas(areaId);
    }

    async function recarregarDashboard() {
        await dashboard.fetchDashboard({
            anoSemestre: lista.filtroAnoSemestre.value || undefined,
            idPrograma: lista.filtroPrograma.value || undefined,
            idTurma: lista.filtroTurma.value || undefined,
        });
    }

    const acoes = useMatriculasAcoes({
        onInativada: (idMatricula) => {
            lista.atualizarStatusInPlace(idMatricula, "inativa");
            void recarregar();
            void recarregarDashboard();
        },
    });

    async function init() {
        await core.init();
        await Promise.all([
            lista.fetchTurmas(),
            recarregar(),
            recarregarDashboard(),
        ]);
        initialized = true;
    }

    watch(
        [
            core.activeTab,
            lista.filtroAnoSemestre,
            lista.filtroPrograma,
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

    watch(
        [lista.filtroAnoSemestre, lista.filtroPrograma, lista.filtroTurma],
        () => {
            if (!initialized) return;
            void recarregarDashboard();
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

    function exportarCsv() {
        const itens = lista.matriculasVisiveis.value;
        if (!itens.length || typeof window === "undefined") return;

        const headers = [
            "Aluno",
            "Email",
            "Área",
            "Turma",
            "Programa",
            "Status",
            "Matrícula em",
        ];
        const escapeCell = (val: unknown) =>
            `"${String(val ?? "").replace(/"/g, '""')}"`;

        const linhas = itens.map((m) =>
            [
                m.nome_completo || "",
                m.email || "",
                m.nome_area || "",
                m.turma?.nome_turma || "",
                m.programa_descricao || "",
                m.status || "",
                lista.formatDateTime(m.criado_em),
            ]
                .map(escapeCell)
                .join(";"),
        );

        const csv = "\uFEFF" + [headers.join(";"), ...linhas].join("\n");
        const blob = new Blob([csv], { type: "text/csv;charset=utf-8;" });
        const url = URL.createObjectURL(blob);
        const link = document.createElement("a");
        link.href = url;
        link.download = `matriculas-${new Date().toISOString().slice(0, 10)}.csv`;
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
        URL.revokeObjectURL(url);
    }

    return {
        core,
        lista,
        dashboard,
        detalhes,
        acoes,
        init,
        abrirDetalhes,
        abrirInativacao,
        exportarCsv,
    };
}

export type MatriculasPageContext = ReturnType<typeof useMatriculasPage>;
