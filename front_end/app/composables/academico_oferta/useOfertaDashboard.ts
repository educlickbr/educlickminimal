import { ref } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";

export interface OfertaDashboardResumo {
    areas: number;
    componentes: number;
    modulos: number;
    cursos: number;
    ciclos: number;
    programas: number;
    total_matriculas: number;
    matriculas_ativas: number;
}

export interface OfertaDashboardArea {
    id_area: string;
    nome_area: string;
    total_cursos: number;
    total_programas: number;
    total_matriculas: number;
    matriculas_ativas: number;
}

export interface OfertaDashboardPrograma {
    id_programa: string;
    descricao: string;
    nome_area: string;
    nome_curso: string | null;
    gratuito: boolean;
    exige_processo_seletivo: boolean;
    total_ciclos: number;
    total_matriculas: number;
    matriculas_ativas: number;
}

export interface OfertaDashboardProcesso {
    id: string;
    nome_processo: string;
    id_programa: string;
    programa_descricao: string;
    nome_area: string;
    data_inicio: string | null;
    data_fim: string | null;
    matricula_inicio: string | null;
    matricula_fim: string | null;
    inscricao_aberta: boolean;
    matricula_aberta: boolean;
    total_inscritos: number;
}

export function useOfertaDashboard() {
    const store = useAppStore();
    const loading = ref(false);
    const erro = ref<string | null>(null);
    const resumo = ref<OfertaDashboardResumo>({
        areas: 0,
        componentes: 0,
        modulos: 0,
        cursos: 0,
        ciclos: 0,
        programas: 0,
        total_matriculas: 0,
        matriculas_ativas: 0,
    });
    const porArea = ref<OfertaDashboardArea[]>([]);
    const porPrograma = ref<OfertaDashboardPrograma[]>([]);
    const processosAbertos = ref<OfertaDashboardProcesso[]>([]);

    async function fetchDashboard() {
        loading.value = true;
        erro.value = null;
        try {
            if (!store.entidade_ativa?.id) {
                await store.initSession();
            }
            const res = (await $fetch("/api/academico_oferta/dashboard")) as any;
            if (res?.success && res?.resumo) {
                resumo.value = {
                    areas: Number(res.resumo.areas || 0),
                    componentes: Number(res.resumo.componentes || 0),
                    modulos: Number(res.resumo.modulos || 0),
                    cursos: Number(res.resumo.cursos || 0),
                    ciclos: Number(res.resumo.ciclos || 0),
                    programas: Number(res.resumo.programas || 0),
                    total_matriculas: Number(res.resumo.total_matriculas || 0),
                    matriculas_ativas: Number(res.resumo.matriculas_ativas || 0),
                };
                porArea.value = Array.isArray(res.por_area) ? res.por_area : [];
                porPrograma.value = Array.isArray(res.por_programa)
                    ? res.por_programa
                    : [];
                processosAbertos.value = Array.isArray(res.processos_abertos)
                    ? res.processos_abertos
                    : [];
            }
        } catch (e: any) {
            console.error("Erro ao carregar dashboard de oferta:", e);
            erro.value =
                e?.data?.message ||
                e?.message ||
                "Erro ao carregar painel de oferta";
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
        const maxAreaAlunos = Math.max(
            ...porArea.value.map((a) => a.matriculas_ativas),
            1,
        );
        const brandColor =
            store.branding?.cor_principal || "#4E45D5";

        printEditorialReport({
            eyebrow: "OFERTA ACADÊMICA • PANORAMA GERAL",
            title: "Relatório Geral de Oferta Acadêmica",
            entityName:
                store.entidade_ativa?.nome ||
                store.entidade_ativa?.nome_entidade ||
                "EduClick",
            brandColor,
            kpis: [
                {
                    label: "Áreas / Cursos",
                    value: `${resumo.value.areas} / ${resumo.value.cursos}`,
                    hint: `${resumo.value.modulos} módulos · ${resumo.value.componentes} comp.`,
                },
                {
                    label: "Ciclos / Ofertas",
                    value: `${resumo.value.ciclos} / ${resumo.value.programas}`,
                    hint: "Turmas e programas ativos",
                },
                {
                    label: "Alunos Ativos",
                    value: resumo.value.matriculas_ativas,
                    hint: `${resumo.value.total_matriculas} matrículas totais`,
                },
                {
                    label: "Processos Abertos",
                    value: processosAbertos.value.length,
                    hint: "Em período de inscrição/matrícula",
                },
            ],
            bars: [
                {
                    title: "Alunos Ativos por Área",
                    items: porArea.value.map((a) => ({
                        label: a.nome_area,
                        value: a.matriculas_ativas,
                        detail: `${a.matriculas_ativas} aluno(s) · ${a.total_programas} prog.`,
                        percentage: Math.round(
                            (a.matriculas_ativas / maxAreaAlunos) * 100,
                        ),
                    })),
                },
            ],
            tables: [
                {
                    title: "Distribuição por Área Acadêmica",
                    columns: [
                        { label: "Área" },
                        { label: "Cursos", align: "right", mono: true },
                        { label: "Programas", align: "right", mono: true },
                        { label: "Alunos Ativos", align: "right", mono: true },
                        { label: "Matrículas Totais", align: "right", mono: true },
                    ],
                    rows: porArea.value.map((a) => [
                        a.nome_area,
                        a.total_cursos,
                        a.total_programas,
                        a.matriculas_ativas,
                        a.total_matriculas,
                    ]),
                },
                {
                    title: "Programas / Ofertas Cadastradas",
                    columns: [
                        { label: "Programa" },
                        { label: "Área" },
                        { label: "Modalidade", align: "center" },
                        { label: "Ciclos", align: "right", mono: true },
                        { label: "Alunos Ativos", align: "right", mono: true },
                    ],
                    rows: porPrograma.value.map((p) => [
                        p.descricao,
                        p.nome_area,
                        p.gratuito ? "Gratuito" : "Pago",
                        p.total_ciclos,
                        p.matriculas_ativas,
                    ]),
                },
                {
                    title: "Processos Seletivos / Matrículas em Aberto",
                    columns: [
                        { label: "Processo" },
                        { label: "Programa" },
                        { label: "Inscrições", mono: true },
                        { label: "Matrículas", mono: true },
                        { label: "Inscritos", align: "right", mono: true },
                    ],
                    rows: processosAbertos.value.map((ps) => [
                        ps.nome_processo,
                        ps.programa_descricao,
                        `${formatShortDate(ps.data_inicio)} — ${formatShortDate(ps.data_fim)}`,
                        `${formatShortDate(ps.matricula_inicio)} — ${formatShortDate(ps.matricula_fim)}`,
                        ps.total_inscritos,
                    ]),
                    emptyText: "Nenhum processo aberto neste momento.",
                },
            ],
        });
    }

    return {
        loading,
        erro,
        resumo,
        porArea,
        porPrograma,
        processosAbertos,
        fetchDashboard,
        exportarPdf,
    };
}

export type OfertaDashboardContext = ReturnType<typeof useOfertaDashboard>;
