import { ref } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";
import type { useProcessosCore } from "./useProcessosCore";

export interface ProcessosDashboardResumo {
    total_inscricoes: number;
    aprovados: number;
    pendentes: number;
    reprovados: number;
    taxa_aprovacao: number;
    ultimos_7_dias: number;
    processos_abertos: number;
}

export interface ProcessosDashboardFunilEtapa {
    etapa: string;
    aprovados: number;
    pendentes: number;
    reprovados: number;
}

export interface ProcessosDashboardArea {
    id_area: string | null;
    nome_area: string;
    total_inscricoes: number;
    aprovados: number;
    pendentes: number;
}

export interface ProcessosDashboardPrograma {
    id_programa: string;
    nome_programa: string;
    nome_area: string;
    total_inscricoes: number;
    aprovados: number;
    pendentes: number;
}

export interface ProcessosDashboardAberto {
    id: string;
    nome_processo: string;
    programa_descricao: string;
    nome_area: string;
    data_inicio: string | null;
    data_fim: string | null;
    total_inscritos: number;
}

export function useProcessosDashboard(core: ReturnType<typeof useProcessosCore>) {
    const store = useAppStore();
    const loading = ref(false);
    const erro = ref<string | null>(null);
    const semestreReferencia = ref<string | null>(null);

    const resumo = ref<ProcessosDashboardResumo>({
        total_inscricoes: 0,
        aprovados: 0,
        pendentes: 0,
        reprovados: 0,
        taxa_aprovacao: 0,
        ultimos_7_dias: 0,
        processos_abertos: 0,
    });
    const funil = ref<ProcessosDashboardFunilEtapa[]>([]);
    const porArea = ref<ProcessosDashboardArea[]>([]);
    const porPrograma = ref<ProcessosDashboardPrograma[]>([]);
    const processosAbertos = ref<ProcessosDashboardAberto[]>([]);

    async function fetchDashboard(anoSemestre?: string) {
        loading.value = true;
        erro.value = null;
        try {
            await core.garantirEntidade();
            const params: Record<string, string> = {};
            if (anoSemestre) params.ano_semestre = anoSemestre;

            const res = (await $fetch("/api/processos/dashboard", {
                params,
            })) as any;

            if (res?.success && res?.resumo) {
                semestreReferencia.value = res.semestre_referencia || null;
                resumo.value = {
                    total_inscricoes: Number(
                        res.resumo.total_inscricoes || 0,
                    ),
                    aprovados: Number(res.resumo.aprovados || 0),
                    pendentes: Number(res.resumo.pendentes || 0),
                    reprovados: Number(res.resumo.reprovados || 0),
                    taxa_aprovacao: Number(res.resumo.taxa_aprovacao || 0),
                    ultimos_7_dias: Number(res.resumo.ultimos_7_dias || 0),
                    processos_abertos: Number(
                        res.resumo.processos_abertos || 0,
                    ),
                };
                funil.value = Array.isArray(res.funil) ? res.funil : [];
                porArea.value = Array.isArray(res.por_area) ? res.por_area : [];
                porPrograma.value = Array.isArray(res.por_programa)
                    ? res.por_programa
                    : [];
                processosAbertos.value = Array.isArray(res.processos_abertos)
                    ? res.processos_abertos
                    : [];
            }
        } catch (e: any) {
            console.error("Erro ao carregar dashboard de processos:", e);
            erro.value =
                e?.data?.message ||
                e?.message ||
                "Erro ao carregar indicadores";
        } finally {
            loading.value = false;
        }
    }

    function formatShortDate(dateStr: string | null): string {
        if (!dateStr) return "—";
        const d = new Date(dateStr);
        if (Number.isNaN(d.getTime())) return "—";
        return d.toLocaleDateString("pt-BR", { timeZone: "America/Sao_Paulo" });
    }

    function exportarPdf() {
        const total = Math.max(resumo.value.total_inscricoes, 1);
        const maxArea = Math.max(
            ...porArea.value.map((a) => a.total_inscricoes),
            1,
        );
        const brandColor = store.branding?.cor_principal || "#4E45D5";

        printEditorialReport({
            eyebrow: `PROCESSOS SELETIVOS • ${semestreReferencia.value || "GERAL"}`,
            title: "Relatório de Processos Seletivos",
            entityName:
                store.entidade_ativa?.nome ||
                store.entidade_ativa?.nome_entidade ||
                "EduClick",
            brandColor,
            kpis: [
                {
                    label: "Total de Inscritos",
                    value: resumo.value.total_inscricoes,
                    hint: `+${resumo.value.ultimos_7_dias} nos últimos 7 dias`,
                },
                {
                    label: "Aprovados",
                    value: resumo.value.aprovados,
                    hint: `${resumo.value.taxa_aprovacao}% de aprovação`,
                },
                {
                    label: "Pendentes",
                    value: resumo.value.pendentes,
                    hint: `${resumo.value.reprovados} reprovados`,
                },
                {
                    label: "Processos Abertos",
                    value: resumo.value.processos_abertos,
                    hint: "Janelas de inscrição vigentes",
                },
            ],
            bars: [
                {
                    title: "Funil de Aprovação por Etapa",
                    items: funil.value.map((f) => ({
                        label: f.etapa,
                        value: f.aprovados,
                        detail: `${f.aprovados} aprov. · ${f.pendentes} pend. · ${f.reprovados} repr.`,
                        percentage: Math.round((f.aprovados / total) * 100),
                    })),
                },
                {
                    title: "Inscritos por Área",
                    items: porArea.value.map((a) => ({
                        label: a.nome_area,
                        value: a.total_inscricoes,
                        detail: `${a.total_inscricoes} insc. (${a.aprovados} aprov.)`,
                        percentage: Math.round(
                            (a.total_inscricoes / maxArea) * 100,
                        ),
                    })),
                },
            ],
            tables: [
                {
                    title: "Inscritos por Programa",
                    columns: [
                        { label: "Programa" },
                        { label: "Área" },
                        { label: "Inscritos", align: "right", mono: true },
                        { label: "Aprovados", align: "right", mono: true },
                        { label: "Pendentes", align: "right", mono: true },
                    ],
                    rows: porPrograma.value.map((p) => [
                        p.nome_programa,
                        p.nome_area,
                        p.total_inscricoes,
                        p.aprovados,
                        p.pendentes,
                    ]),
                    emptyText: "Nenhuma inscrição registrada por programa.",
                },
                {
                    title: "Processos Seletivos Abertos",
                    columns: [
                        { label: "Processo" },
                        { label: "Programa" },
                        { label: "Início", mono: true },
                        { label: "Fim", mono: true },
                        { label: "Inscritos", align: "right", mono: true },
                    ],
                    rows: processosAbertos.value.map((ps) => [
                        ps.nome_processo,
                        ps.programa_descricao,
                        formatShortDate(ps.data_inicio),
                        formatShortDate(ps.data_fim),
                        ps.total_inscritos,
                    ]),
                    emptyText: "Nenhum processo aberto no momento.",
                },
            ],
        });
    }

    return {
        loading,
        erro,
        semestreReferencia,
        resumo,
        funil,
        porArea,
        porPrograma,
        processosAbertos,
        fetchDashboard,
        exportarPdf,
    };
}

export type ProcessosDashboardContext = ReturnType<
    typeof useProcessosDashboard
>;
