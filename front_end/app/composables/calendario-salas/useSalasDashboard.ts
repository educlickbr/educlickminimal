import { ref } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";

export interface SalasDashboardResumo {
    data_inicio: string;
    data_fim: string;
    total_salas: number;
    salas_ativas: number;
    horarios_ativos: number;
    intervalos: number;
    capacidade_slots: number;
    total_reservas: number;
    reservas_aula: number;
    reservas_evento: number;
    taxa_ocupacao: number;
}

export interface SalasDashboardPorSala {
    id_sala: string;
    nome_sala: string;
    capacidade: number | null;
    cor: string;
    total_reservas: number;
    reservas_aula: number;
    reservas_evento: number;
}

export interface SalasDashboardPorTurno {
    turno: string;
    total_horarios: number;
    total_reservas: number;
}

export interface SalasDashboardListaSala {
    id_sala: string;
    nome: string;
    capacidade: number | null;
    ativo: boolean;
    total_reservas: number;
}

export interface SalasDashboardListaReserva {
    data: string;
    hora_ini: string;
    hora_fim: string;
    turno_nome: string;
    sala_nome: string;
    tipo: string;
    titulo: string;
    docente_nome: string;
    observacoes: string;
}

function emptyResumo(): SalasDashboardResumo {
    return {
        data_inicio: "",
        data_fim: "",
        total_salas: 0,
        salas_ativas: 0,
        horarios_ativos: 0,
        intervalos: 0,
        capacidade_slots: 0,
        total_reservas: 0,
        reservas_aula: 0,
        reservas_evento: 0,
        taxa_ocupacao: 0,
    };
}

function formatDateBr(dateStr: string | null | undefined): string {
    if (!dateStr) return "—";
    const match = /^(\d{4})-(\d{2})-(\d{2})/.exec(dateStr);
    if (match) {
        return `${match[3]}/${match[2]}/${match[1]}`;
    }
    const parsed = new Date(dateStr);
    if (Number.isNaN(parsed.getTime())) return "—";
    return parsed.toLocaleDateString("pt-BR", {
        timeZone: "America/Sao_Paulo",
    });
}

export function useSalasDashboard() {
    const store = useAppStore();
    const loading = ref(false);
    const erro = ref<string | null>(null);

    const resumo = ref<SalasDashboardResumo>(emptyResumo());
    const porSala = ref<SalasDashboardPorSala[]>([]);
    const porTurno = ref<SalasDashboardPorTurno[]>([]);
    const listaSalas = ref<SalasDashboardListaSala[]>([]);
    const listaReservas = ref<SalasDashboardListaReserva[]>([]);

    async function fetchDashboard(start?: string, end?: string) {
        loading.value = true;
        erro.value = null;
        try {
            if (!store.entidade_ativa?.id) {
                await store.initSession();
            }
            const params: Record<string, string> = {};
            if (start) params.start = start;
            if (end) params.end = end;

            const res = (await $fetch("/api/calendario-salas/dashboard", {
                params,
            })) as any;

            if (res && !Array.isArray(res) && res.success && res.resumo) {
                resumo.value = {
                    data_inicio: String(res.resumo.data_inicio || start || ""),
                    data_fim: String(res.resumo.data_fim || end || ""),
                    total_salas: Number(res.resumo.total_salas || 0),
                    salas_ativas: Number(res.resumo.salas_ativas || 0),
                    horarios_ativos: Number(res.resumo.horarios_ativos || 0),
                    intervalos: Number(res.resumo.intervalos || 0),
                    capacidade_slots: Number(res.resumo.capacidade_slots || 0),
                    total_reservas: Number(res.resumo.total_reservas || 0),
                    reservas_aula: Number(res.resumo.reservas_aula || 0),
                    reservas_evento: Number(res.resumo.reservas_evento || 0),
                    taxa_ocupacao: Number(res.resumo.taxa_ocupacao || 0),
                };
                porSala.value = Array.isArray(res.por_sala) ? res.por_sala : [];
                porTurno.value = Array.isArray(res.por_turno)
                    ? res.por_turno
                    : [];
                listaSalas.value = Array.isArray(res.lista_salas)
                    ? res.lista_salas
                    : [];
                listaReservas.value = Array.isArray(res.lista_reservas)
                    ? res.lista_reservas
                    : [];
            } else {
                resumo.value = {
                    ...emptyResumo(),
                    data_inicio: start || "",
                    data_fim: end || "",
                };
                porSala.value = [];
                porTurno.value = [];
                listaSalas.value = [];
                listaReservas.value = [];
            }
        } catch (e: any) {
            console.error("Erro ao carregar dashboard de salas:", e);
            erro.value =
                e?.data?.message ||
                e?.message ||
                "Erro ao carregar painel de salas";
        } finally {
            loading.value = false;
        }
    }

    function exportarPdf() {
        const maxSala = Math.max(
            ...porSala.value.map((s) => Number(s.total_reservas || 0)),
            1,
        );
        const maxTurno = Math.max(
            ...porTurno.value.map((t) => Number(t.total_reservas || 0)),
            1,
        );
        const brandColor = store.branding?.cor_principal || "#4E45D5";

        const periodoTexto =
            resumo.value.data_inicio && resumo.value.data_fim
                ? `${formatDateBr(resumo.value.data_inicio)} — ${formatDateBr(resumo.value.data_fim)}`
                : "Semana Atual";

        const taxaFormatada = Number(
            resumo.value.taxa_ocupacao || 0,
        ).toLocaleString("pt-BR", {
            minimumFractionDigits:
                Number(resumo.value.taxa_ocupacao || 0) % 1 === 0 ? 0 : 1,
            maximumFractionDigits: 1,
        });

        printEditorialReport({
            eyebrow: `CALENDÁRIO DE SALAS • ${periodoTexto}`,
            title: "Relatório de Ocupação e Agenda de Salas",
            entityName:
                store.entidade_ativa?.nome ||
                store.entidade_ativa?.nome_entidade ||
                "EduClick",
            brandColor,
            kpis: [
                {
                    label: "Reservas na Semana",
                    value: resumo.value.total_reservas,
                    hint: `${resumo.value.reservas_aula} aula(s) · ${resumo.value.reservas_evento} evento(s)`,
                },
                {
                    label: "Taxa de Ocupação",
                    value: `${taxaFormatada}%`,
                    hint: `${resumo.value.capacidade_slots} slot(s) disponíveis`,
                },
                {
                    label: "Salas Ativas",
                    value: resumo.value.salas_ativas,
                    hint: `${resumo.value.total_salas} sala(s) cadastrada(s)`,
                },
                {
                    label: "Grade de Horários",
                    value: resumo.value.horarios_ativos,
                    hint: `${resumo.value.intervalos} intervalo(s)`,
                },
            ],
            bars: [
                {
                    title: "Ocupação por Sala",
                    items: porSala.value.map((s) => ({
                        label: s.nome_sala,
                        value: s.total_reservas,
                        detail: `${s.total_reservas} res. (${s.reservas_aula} aulas · ${s.reservas_evento} eventos)`,
                        percentage: Math.round(
                            (Number(s.total_reservas || 0) / maxSala) * 100,
                        ),
                    })),
                },
                {
                    title: "Distribuição por Turno",
                    items: porTurno.value.map((t) => ({
                        label: t.turno,
                        value: t.total_reservas,
                        detail: `${t.total_reservas} res. · ${t.total_horarios} horário(s)`,
                        percentage: Math.round(
                            (Number(t.total_reservas || 0) / maxTurno) * 100,
                        ),
                    })),
                },
            ],
            tables: [
                {
                    title: "Salas Cadastradas",
                    columns: [
                        { label: "Sala" },
                        { label: "Capacidade", align: "right", mono: true },
                        { label: "Status", align: "center" },
                        { label: "Reservas", align: "right", mono: true },
                    ],
                    rows: listaSalas.value.map((s) => [
                        s.nome || "—",
                        s.capacidade !== null && s.capacidade !== undefined
                            ? `${s.capacidade} lug.`
                            : "—",
                        s.ativo ? "Ativa" : "Inativa",
                        s.total_reservas,
                    ]),
                    emptyText: "Nenhuma sala cadastrada.",
                },
                {
                    title: "Agenda de Reservas do Período",
                    columns: [
                        { label: "Data", mono: true },
                        { label: "Horário", mono: true },
                        { label: "Turno" },
                        { label: "Sala" },
                        { label: "Tipo", align: "center" },
                        { label: "Atividade / Evento" },
                        { label: "Docente / Observações" },
                    ],
                    rows: listaReservas.value.map((r) => [
                        formatDateBr(r.data),
                        `${r.hora_ini || "—"} — ${r.hora_fim || "—"}`,
                        r.turno_nome || "—",
                        r.sala_nome || "—",
                        r.tipo === "aula" ? "Aula" : "Evento",
                        r.titulo || "—",
                        [r.docente_nome, r.observacoes]
                            .filter(Boolean)
                            .join(" · ") || "—",
                    ]),
                    emptyText: "Nenhuma reserva registrada neste período.",
                },
            ],
        });
    }

    return {
        loading,
        erro,
        resumo,
        porSala,
        porTurno,
        listaSalas,
        listaReservas,
        fetchDashboard,
        exportarPdf,
    };
}

export type SalasDashboardContext = ReturnType<typeof useSalasDashboard>;
