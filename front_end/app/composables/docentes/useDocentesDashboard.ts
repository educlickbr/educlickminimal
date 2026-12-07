import { ref } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";

export interface DocentesDashboardResumo {
    total_docentes: number;
    ativos: number;
    inativos: number;
    com_conta: number;
    aguardando_conta: number;
    media_hora_aula_centavos: number;
    editais_ativos: number;
    inscricoes_aguardando: number;
    propostas_nao_vistas: number;
}

export interface DocentesDashboardComponente {
    id_componente: string;
    nome_componente: string;
    total_elegiveis: number;
    ativos_elegiveis: number;
    total_alocados: number;
}

export interface DocentesDashboardListaItem {
    id: string;
    nome_completo: string;
    email: string;
    ativo: boolean;
    tem_conta: boolean;
    valor_hora_aula: number | null;
    criado_em: string | null;
    componentes: string[];
}

export function useDocentesDashboard() {
    const store = useAppStore();
    const loading = ref(false);
    const erro = ref<string | null>(null);

    const resumo = ref<DocentesDashboardResumo>({
        total_docentes: 0,
        ativos: 0,
        inativos: 0,
        com_conta: 0,
        aguardando_conta: 0,
        media_hora_aula_centavos: 0,
        editais_ativos: 0,
        inscricoes_aguardando: 0,
        propostas_nao_vistas: 0,
    });
    const porComponente = ref<DocentesDashboardComponente[]>([]);
    const listaDocentes = ref<DocentesDashboardListaItem[]>([]);

    async function fetchDashboard() {
        loading.value = true;
        erro.value = null;
        try {
            if (!store.entidade_ativa?.id) {
                await store.initSession();
            }
            const res = (await $fetch("/api/docentes/dashboard")) as any;
            if (res?.success && res?.resumo) {
                resumo.value = {
                    total_docentes: Number(res.resumo.total_docentes || 0),
                    ativos: Number(res.resumo.ativos || 0),
                    inativos: Number(res.resumo.inativos || 0),
                    com_conta: Number(res.resumo.com_conta || 0),
                    aguardando_conta: Number(
                        res.resumo.aguardando_conta || 0,
                    ),
                    media_hora_aula_centavos: Number(
                        res.resumo.media_hora_aula_centavos || 0,
                    ),
                    editais_ativos: Number(res.resumo.editais_ativos || 0),
                    inscricoes_aguardando: Number(
                        res.resumo.inscricoes_aguardando || 0,
                    ),
                    propostas_nao_vistas: Number(
                        res.resumo.propostas_nao_vistas || 0,
                    ),
                };
                porComponente.value = Array.isArray(res.por_componente)
                    ? res.por_componente
                    : [];
                listaDocentes.value = Array.isArray(res.lista_docentes)
                    ? res.lista_docentes
                    : [];
            }
        } catch (e: any) {
            console.error("Erro ao carregar dashboard de docentes:", e);
            erro.value =
                e?.data?.message ||
                e?.message ||
                "Erro ao carregar painel de docentes";
        } finally {
            loading.value = false;
        }
    }

    function formatHoraAula(centavos: number | null | undefined): string {
        if (!centavos || centavos <= 0) return "—";
        return (centavos / 100).toLocaleString("pt-BR", {
            style: "currency",
            currency: "BRL",
        });
    }

    function exportarPdf() {
        const maxComp = Math.max(
            ...porComponente.value.map((c) => c.total_elegiveis),
            1,
        );
        const brandColor = store.branding?.cor_principal || "#4E45D5";

        printEditorialReport({
            eyebrow: "CORPO DOCENTE • RELATÓRIO E CONTATOS",
            title: "Lista Geral de Docentes e Contatos",
            entityName:
                store.entidade_ativa?.nome ||
                store.entidade_ativa?.nome_entidade ||
                "EduClick",
            brandColor,
            kpis: [
                {
                    label: "Total de Docentes",
                    value: resumo.value.total_docentes,
                    hint: `${resumo.value.ativos} ativos · ${resumo.value.inativos} inativos`,
                },
                {
                    label: "Contas de Acesso",
                    value: `${resumo.value.com_conta}/${resumo.value.total_docentes}`,
                    hint: `${resumo.value.aguardando_conta} aguardando conta`,
                },
                {
                    label: "Média Hora/Aula",
                    value: formatHoraAula(
                        resumo.value.media_hora_aula_centavos,
                    ),
                    hint: "Entre docentes com valor definido",
                },
                {
                    label: "Seleção Docente",
                    value: resumo.value.editais_ativos,
                    hint: `${resumo.value.inscricoes_aguardando} candidaturas aguardando`,
                },
            ],
            bars: [
                {
                    title: "Docentes Elegíveis por Componente",
                    items: porComponente.value.slice(0, 8).map((c) => ({
                        label: c.nome_componente,
                        value: c.total_elegiveis,
                        detail: `${c.total_elegiveis} elegível(is) · ${c.total_alocados} alocado(s)`,
                        percentage: Math.round(
                            (c.total_elegiveis / maxComp) * 100,
                        ),
                    })),
                },
            ],
            tables: [
                {
                    title: "Lista Completa de Docentes",
                    columns: [
                        { label: "Nome Completo" },
                        { label: "Email de Contato" },
                        { label: "Componentes Vinculados" },
                        { label: "Hora/Aula", align: "right", mono: true },
                        { label: "Status", align: "center" },
                    ],
                    rows: listaDocentes.value.map((d) => [
                        d.nome_completo || "—",
                        d.email || "—",
                        d.componentes?.length
                            ? d.componentes.join(", ")
                            : "Sem vínculo",
                        formatHoraAula(d.valor_hora_aula),
                        d.ativo
                            ? d.tem_conta
                                ? "Ativo"
                                : "Ativo (Sem conta)"
                            : "Inativo",
                    ]),
                    emptyText: "Nenhum docente cadastrado.",
                },
            ],
        });
    }

    return {
        loading,
        erro,
        resumo,
        porComponente,
        listaDocentes,
        fetchDashboard,
        formatHoraAula,
        exportarPdf,
    };
}

export type DocentesDashboardContext = ReturnType<typeof useDocentesDashboard>;
