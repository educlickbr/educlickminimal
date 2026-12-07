import { ref } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";
import type { useCalendarioCore } from "./useCalendarioCore";

export interface CalendarioDashboardResumo {
    ano: number;
    total_aulas: number;
    aulas_proximos_7d: number;
    programas_com_aulas: number;
    total_feriados: number;
    feriados_recorrentes: number;
    total_eventos: number;
    eventos_sobrescrevem: number;
}

export interface CalendarioDashboardPrograma {
    id_programa: string;
    programa_descricao: string;
    total_aulas: number;
    aulas_futuras: number;
    total_ciclos: number;
}

export interface CalendarioDashboardMarco {
    tipo: "feriado" | "evento";
    titulo: string;
    data_inicio: string;
    data_fim: string | null;
    flag: boolean;
}

export interface CalendarioDashboardFeriado {
    id: string;
    nome: string;
    data: string;
    recorrente_anual: boolean;
    is_global: boolean;
}

export interface CalendarioDashboardEvento {
    id: string;
    nome_evento: string;
    data_inicio: string;
    data_fim: string;
    descricao: string;
    sobrescrever_calendario: boolean;
}

export function useCalendarioDashboard(
    core: ReturnType<typeof useCalendarioCore>,
) {
    const store = useAppStore();
    const defaultYear = new Date().getUTCFullYear();

    const loading = ref(false);
    const erro = ref<string | null>(null);
    const resumo = ref<CalendarioDashboardResumo>({
        ano: defaultYear,
        total_aulas: 0,
        aulas_proximos_7d: 0,
        programas_com_aulas: 0,
        total_feriados: 0,
        feriados_recorrentes: 0,
        total_eventos: 0,
        eventos_sobrescrevem: 0,
    });
    const porPrograma = ref<CalendarioDashboardPrograma[]>([]);
    const proximosMarcos = ref<CalendarioDashboardMarco[]>([]);
    const listaFeriados = ref<CalendarioDashboardFeriado[]>([]);
    const listaEventos = ref<CalendarioDashboardEvento[]>([]);

    async function fetchDashboard(paramsInput?: {
        ano?: number;
        idPrograma?: string | null;
    }) {
        loading.value = true;
        erro.value = null;
        try {
            let idEntidade = core.getEntidadeAtivaId();
            if (!idEntidade) {
                try {
                    idEntidade = await core.garantirEntidade();
                } catch {
                    // Fallback para resolução pela sessão no BFF
                }
            }

            const params: Record<string, string | number> = {};
            if (idEntidade) params.id_entidade = idEntidade;
            if (paramsInput?.ano) params.ano = paramsInput.ano;
            if (paramsInput?.idPrograma) {
                params.id_programa = paramsInput.idPrograma;
            }

            const res = (await $fetch("/api/calendario/dashboard", {
                params,
            })) as any;

            if (res?.success && res?.resumo) {
                resumo.value = {
                    ano: Number(
                        res.resumo.ano || paramsInput?.ano || defaultYear,
                    ),
                    total_aulas: Number(res.resumo.total_aulas || 0),
                    aulas_proximos_7d: Number(
                        res.resumo.aulas_proximos_7d || 0,
                    ),
                    programas_com_aulas: Number(
                        res.resumo.programas_com_aulas || 0,
                    ),
                    total_feriados: Number(res.resumo.total_feriados || 0),
                    feriados_recorrentes: Number(
                        res.resumo.feriados_recorrentes || 0,
                    ),
                    total_eventos: Number(res.resumo.total_eventos || 0),
                    eventos_sobrescrevem: Number(
                        res.resumo.eventos_sobrescrevem || 0,
                    ),
                };
                porPrograma.value = Array.isArray(res.por_programa)
                    ? res.por_programa
                    : [];
                proximosMarcos.value = Array.isArray(res.proximos_marcos)
                    ? res.proximos_marcos
                    : [];
                listaFeriados.value = Array.isArray(res.lista_feriados)
                    ? res.lista_feriados
                    : [];
                listaEventos.value = Array.isArray(res.lista_eventos)
                    ? res.lista_eventos
                    : [];
            }
        } catch (e: any) {
            console.error("Erro ao carregar dashboard do calendário:", e);
            erro.value =
                e?.data?.message ||
                e?.message ||
                "Erro ao carregar indicadores do calendário";
        } finally {
            loading.value = false;
        }
    }

    function formatDateBr(dateStr: string | null | undefined): string {
        if (!dateStr) return "—";
        const isoDate = String(dateStr).slice(0, 10);
        if (/^\d{4}-\d{2}-\d{2}$/.test(isoDate)) {
            return isoDate.split("-").reverse().join("/");
        }
        const d = new Date(dateStr);
        if (Number.isNaN(d.getTime())) return "—";
        return d.toLocaleDateString("pt-BR", { timeZone: "UTC" });
    }

    function exportarPdf() {
        const ano = resumo.value.ano || defaultYear;
        const maxAulas = Math.max(
            ...porPrograma.value.map((p) => Number(p.total_aulas || 0)),
            1,
        );
        const brandColor = store.branding?.cor_principal || "#4E45D5";

        printEditorialReport({
            eyebrow: `CALENDÁRIO ACADÊMICO • ${ano}`,
            title: `Relatório do Calendário Acadêmico ${ano}`,
            entityName:
                store.entidade_ativa?.nome ||
                store.entidade_ativa?.nome_entidade ||
                "EduClick",
            brandColor,
            kpis: [
                {
                    label: "Aulas Programadas",
                    value: resumo.value.total_aulas,
                    hint: `+${resumo.value.aulas_proximos_7d} nos próximos 7d`,
                },
                {
                    label: "Programas c/ Aulas",
                    value: resumo.value.programas_com_aulas,
                    hint: "Ofertas com grade no ano",
                },
                {
                    label: "Feriados do Ano",
                    value: resumo.value.total_feriados,
                    hint: `${resumo.value.feriados_recorrentes} recorrente(s) anual(is)`,
                },
                {
                    label: "Eventos Acadêmicos",
                    value: resumo.value.total_eventos,
                    hint: `${resumo.value.eventos_sobrescrevem} com sobreposição`,
                },
            ],
            bars: [
                {
                    title: "Aulas por Programa",
                    items: porPrograma.value.map((p) => {
                        const totalAulas = Number(p.total_aulas || 0);
                        return {
                            label: p.programa_descricao,
                            value: totalAulas,
                            detail: `${totalAulas} aula(s) · ${Number(p.aulas_futuras || 0)} futura(s) · ${Number(p.total_ciclos || 0)} ciclo(s)`,
                            percentage: Math.round(
                                (totalAulas / maxAulas) * 100,
                            ),
                        };
                    }),
                },
            ],
            tables: [
                {
                    title: "Feriados do Ano",
                    columns: [
                        { label: "Data", mono: true },
                        { label: "Nome do Feriado" },
                        { label: "Recorrência", align: "center" },
                        { label: "Abrangência", align: "center" },
                    ],
                    rows: listaFeriados.value.map((f) => [
                        formatDateBr(f.data),
                        f.nome,
                        f.recorrente_anual ? "Anual" : "Único",
                        f.is_global ? "Global" : "Local",
                    ]),
                    emptyText: "Nenhum feriado registrado para este ano.",
                },
                {
                    title: "Eventos Acadêmicos",
                    columns: [
                        { label: "Início", mono: true },
                        { label: "Término", mono: true },
                        { label: "Evento" },
                        { label: "Sobrepor Aulas", align: "center" },
                    ],
                    rows: listaEventos.value.map((e) => [
                        formatDateBr(e.data_inicio),
                        formatDateBr(e.data_fim),
                        e.nome_evento,
                        e.sobrescrever_calendario ? "Sim" : "Não",
                    ]),
                    emptyText: "Nenhum evento acadêmico registrado para este ano.",
                },
                {
                    title: "Distribuição de Aulas por Programa",
                    columns: [
                        { label: "Programa" },
                        { label: "Ciclos", align: "right", mono: true },
                        { label: "Aulas Futuras", align: "right", mono: true },
                        { label: "Total de Aulas", align: "right", mono: true },
                    ],
                    rows: porPrograma.value.map((p) => [
                        p.programa_descricao,
                        Number(p.total_ciclos || 0),
                        Number(p.aulas_futuras || 0),
                        Number(p.total_aulas || 0),
                    ]),
                    emptyText: "Nenhuma aula programada para este ano.",
                },
            ],
        });
    }

    return {
        loading,
        erro,
        resumo,
        porPrograma,
        proximosMarcos,
        listaFeriados,
        listaEventos,
        fetchDashboard,
        exportarPdf,
    };
}

export type CalendarioDashboardContext = ReturnType<
    typeof useCalendarioDashboard
>;
