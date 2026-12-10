import { ref, computed, watch } from "vue";
import {
    getAnoSemestreAtual,
    getSemestresParaDrop,
} from "~/utils/anoSemestre";
import type { useMatriculasCore } from "./useMatriculasCore";

/**
 * Composable de dados da página /matriculas.
 * Padrão baseado em useProcessos.ts, adaptado para a tabela aca_matricula.
 */
export function useMatriculas(core: ReturnType<typeof useMatriculasCore>) {
    // ── Estado ──────────────────────────────────────────────
    const loading = ref(false);
    const matriculas = ref<any[]>([]);
    const fotos = ref<Record<string, string>>({});

    // ── Filtros ─────────────────────────────────────────────
    const filtroAnoSemestre = ref<string>(getAnoSemestreAtual());
    const filtroPrograma = ref<string>("");
    const filtroTurma = ref<string>("");
    const filtroBusca = ref("");
    const filtroStatus = ref<string>(""); // '' = todos, 'ativa', 'inativa'

    // ── Paginação ──────────────────────────────────────────
    const pagina = ref(1);
    const total = ref(0);
    const limite = 20;
    const totalPaginas = computed(() => Math.ceil(total.value / limite) || 1);

    // ── Opções dos drops ───────────────────────────────────
    const opcoesAnoSemestre = computed(() => getSemestresParaDrop(3));

    // Turmas carregadas pela RPC própria para que o filtro funcione além da
    // página atualmente visível.
    const turmas = ref<any[]>([]);
    const opcoesTurmas = computed(() => {
        const semestreSelecionado = filtroAnoSemestre.value;
        const vistos = new Set<string>();

        return turmas.value
            .filter(
                (turma) =>
                    !semestreSelecionado ||
                    String(turma.ano_semestre || "") === semestreSelecionado,
            )
            .filter((turma) => {
                const id = String(turma.id || "");
                if (!id || vistos.has(id)) return false;
                vistos.add(id);
                return true;
            })
            .map((turma) => ({
                id: String(turma.id),
                nome: String(turma.nome_turma || "—"),
                ano_semestre: turma.ano_semestre || "",
            }));
    });

    // Programa e ciclo são filtros independentes. Ambos só recebem opções
    // do semestre selecionado; nenhum deles obriga a seleção do outro.
    const opcoesProgramas = computed(() => {
        const semestreSelecionado = filtroAnoSemestre.value;
        const vistos = new Set<string>();

        return turmas.value
            .filter(
                (turma) =>
                    !semestreSelecionado ||
                    String(turma.ano_semestre || "") === semestreSelecionado,
            )
            .filter((turma) => {
                const id = String(turma.id_programa || "");
                if (!id || vistos.has(id)) return false;
                vistos.add(id);
                return true;
            })
            .map((turma) => ({
                id: String(turma.id_programa),
                nome: String(turma.programa_descricao || "—"),
            }))
            .sort((a, b) => a.nome.localeCompare(b.nome, "pt-BR"));
    });

    // Ao trocar o semestre, não mantemos um ciclo que pertence ao semestre
    // anterior selecionado.
    watch(filtroAnoSemestre, () => {
        if (
            filtroPrograma.value &&
            !opcoesProgramas.value.some(
                (programa) => programa.id === filtroPrograma.value,
            )
        ) {
            filtroPrograma.value = "";
        }

        if (
            filtroTurma.value &&
            !opcoesTurmas.value.some((turma) => turma.id === filtroTurma.value)
        ) {
            filtroTurma.value = "";
        }
    });

    const matriculasVisiveis = computed(() => matriculas.value);

    // ── Fetch ───────────────────────────────────────────────
    async function fetchMatriculas(idArea?: string | null) {
        loading.value = true;
        try {
            await core.garantirEntidade();
            const params: Record<string, string> = {
                pagina: String(pagina.value),
                limite: String(limite),
            };
            if (idArea && idArea !== "todas") params.id_area = idArea;
            if (filtroPrograma.value) params.id_programa = filtroPrograma.value;
            if (filtroTurma.value) params.id_turma = filtroTurma.value;
            if (filtroAnoSemestre.value)
                params.ano_semestre = filtroAnoSemestre.value;
            if (filtroBusca.value) params.busca = filtroBusca.value;
            if (filtroStatus.value) params.status = filtroStatus.value;

            const res = (await $fetch("/api/matriculas/lista", {
                params,
            })) as any;

            if (res?.success && Array.isArray(res.itens)) {
                matriculas.value = res.itens;
                total.value = res.total || 0;
                await fetchFotos(res.itens);
            }
        } catch (e) {
            console.error("Erro ao carregar matrículas:", e);
        } finally {
            loading.value = false;
        }
    }

    async function fetchTurmas() {
        try {
            await core.garantirEntidade();
            const res = (await $fetch("/api/matriculas/turmas")) as any;
            if (res?.success && Array.isArray(res.itens)) {
                turmas.value = res.itens;
            }
        } catch (e) {
            console.error("Erro ao carregar turmas:", e);
        }
    }

    function getInitial(nome: string) {
        return (nome || "?").charAt(0).toUpperCase();
    }

    function formatDateTime(dateStr: string) {
        if (!dateStr) return "-";
        try {
            const date = new Date(dateStr);
            if (Number.isNaN(date.getTime())) return dateStr;
            return new Intl.DateTimeFormat("pt-BR", {
                timeZone: "America/Sao_Paulo",
                day: "2-digit",
                month: "2-digit",
                year: "numeric",
                hour: "2-digit",
                minute: "2-digit",
            }).format(date);
        } catch {
            return dateStr;
        }
    }

    function statusConfig(status: string | undefined) {
        switch (status) {
            case "ativa":
                return { cls: "status--ativa", dot: "#34d399", label: "Ativa" };
            case "inativa":
                return {
                    cls: "status--inativa",
                    dot: "var(--color-secondary)",
                    label: "Inativa",
                };
            case "cancelada":
                return { cls: "status--cancelada", dot: "#f87171", label: "Cancelada" };
            default:
                return {
                    cls: "status--pendente",
                    dot: "#fbbf24",
                    label: status || "—",
                };
        }
    }

    function irParaPagina(p: number) {
        pagina.value = p;
    }

    // ── Fotos ───────────────────────────────────────────────
    async function fetchFotos(itens: any[]) {
        const idsComFoto = itens
            .filter((i) => i.id_foto)
            .map((i) => ({ id_matricula: i.id, id_foto: i.id_foto }));

        if (idsComFoto.length === 0) return;

        const promessas = idsComFoto.map(
            async ({ id_matricula, id_foto }) => {
                try {
                    const signRes = (await $fetch("/api/r2/sign", {
                        params: { id: id_foto },
                    })) as any;
                    if (signRes.signedUrl) {
                        fotos.value[id_matricula] = signRes.signedUrl;
                    }
                } catch {
                    // sem foto → avatar padrão
                }
            },
        );
        await Promise.all(promessas);
    }

    // ── Atualização in-place (para reatividade após inativar) ─
    function atualizarStatusInPlace(id: string, novoStatus: string) {
        const item = matriculas.value.find((m) => m.id === id);
        if (item) {
            item.status = novoStatus;
        }
    }

    // ── Reset ───────────────────────────────────────────────
    function resetFiltros() {
        filtroAnoSemestre.value = getAnoSemestreAtual();
        filtroPrograma.value = "";
        filtroTurma.value = "";
        filtroBusca.value = "";
        filtroStatus.value = "";
    }

    return {
        loading,
        matriculas,
        fotos,
        turmas,
        filtroAnoSemestre,
        filtroPrograma,
        filtroTurma,
        filtroBusca,
        filtroStatus,
        opcoesAnoSemestre,
        opcoesTurmas,
        opcoesProgramas,
        matriculasVisiveis,
        pagina,
        total,
        totalPaginas,
        fetchMatriculas,
        fetchTurmas,
        irParaPagina,
        getInitial,
        formatDateTime,
        statusConfig,
        atualizarStatusInPlace,
        resetFiltros,
    };
}
