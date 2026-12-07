import { ref } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";

export interface AtribuicaoDashboardResumo {
    total_ciclos: number;
    total_slots: number;
    slots_cobertos: number;
    slots_sem_titular: number;
    slots_pendentes: number;
    taxa_cobertura: number;
    total_atribuicoes: number;
    titulares: number;
    substitutos: number;
    auxiliares: number;
}

export interface AtribuicaoDashboardDocente {
    id_docente: string;
    nome_docente: string;
    email: string;
    total_atribuicoes: number;
    titulares: number;
    substitutos: number;
    auxiliares: number;
}

export interface AtribuicaoDashboardPrograma {
    id_programa: string;
    programa_descricao: string;
    total_slots: number;
    slots_cobertos: number;
    slots_pendentes: number;
    total_atribuicoes: number;
    taxa_cobertura: number;
}

export interface AtribuicaoDashboardEscalaItem {
    programa_descricao: string;
    ciclo_descricao: string;
    modulo_nome: string;
    componente_nome: string;
    carga_horaria: number;
    obrigatorio: boolean;
    titulares: string;
    substitutos: string;
    auxiliares: string;
    coberto: boolean;
}

const DEFAULT_RESUMO: AtribuicaoDashboardResumo = {
    total_ciclos: 0,
    total_slots: 0,
    slots_cobertos: 0,
    slots_sem_titular: 0,
    slots_pendentes: 0,
    taxa_cobertura: 0,
    total_atribuicoes: 0,
    titulares: 0,
    substitutos: 0,
    auxiliares: 0,
};

export function useAtribuicaoDashboard(idEntidade?: () => string) {
    const store = useAppStore();
    const loading = ref(false);
    const erro = ref<string | null>(null);
    const semestreFiltro = ref<string | null>(null);

    const resumo = ref<AtribuicaoDashboardResumo>({ ...DEFAULT_RESUMO });
    const porDocente = ref<AtribuicaoDashboardDocente[]>([]);
    const porPrograma = ref<AtribuicaoDashboardPrograma[]>([]);
    const escala = ref<AtribuicaoDashboardEscalaItem[]>([]);

    async function fetchDashboard(paramsInput?: {
        anoSemestre?: string | null;
        idPrograma?: string | null;
    }) {
        loading.value = true;
        erro.value = null;
        try {
            if (!store.entidade_ativa?.id) {
                await store.initSession();
            }

            const params: Record<string, string> = {};
            const resolvedEntidade =
                idEntidade?.() || store.entidade_ativa?.id || "";
            if (resolvedEntidade) {
                params.id_entidade = resolvedEntidade;
            }
            if (paramsInput?.anoSemestre) {
                params.ano_semestre = paramsInput.anoSemestre;
            }
            if (paramsInput?.idPrograma) {
                params.id_programa = paramsInput.idPrograma;
            }

            semestreFiltro.value = paramsInput?.anoSemestre || null;

            const res = (await $fetch("/api/atribuicao/dashboard", {
                params,
            })) as any;

            if (res?.success && res?.resumo) {
                resumo.value = {
                    total_ciclos: Number(res.resumo.total_ciclos || 0),
                    total_slots: Number(res.resumo.total_slots || 0),
                    slots_cobertos: Number(res.resumo.slots_cobertos || 0),
                    slots_sem_titular: Number(
                        res.resumo.slots_sem_titular || 0,
                    ),
                    slots_pendentes: Number(res.resumo.slots_pendentes || 0),
                    taxa_cobertura: Number(res.resumo.taxa_cobertura || 0),
                    total_atribuicoes: Number(
                        res.resumo.total_atribuicoes || 0,
                    ),
                    titulares: Number(res.resumo.titulares || 0),
                    substitutos: Number(res.resumo.substitutos || 0),
                    auxiliares: Number(res.resumo.auxiliares || 0),
                };
                porDocente.value = Array.isArray(res.por_docente)
                    ? res.por_docente.map((d: any) => ({
                          id_docente: String(d?.id_docente || ""),
                          nome_docente: String(d?.nome_docente || "—"),
                          email: String(d?.email || ""),
                          total_atribuicoes: Number(d?.total_atribuicoes || 0),
                          titulares: Number(d?.titulares || 0),
                          substitutos: Number(d?.substitutos || 0),
                          auxiliares: Number(d?.auxiliares || 0),
                      }))
                    : [];
                porPrograma.value = Array.isArray(res.por_programa)
                    ? res.por_programa.map((p: any) => ({
                          id_programa: String(p?.id_programa || ""),
                          programa_descricao: String(
                              p?.programa_descricao || "—",
                          ),
                          total_slots: Number(p?.total_slots || 0),
                          slots_cobertos: Number(p?.slots_cobertos || 0),
                          slots_pendentes: Number(p?.slots_pendentes || 0),
                          total_atribuicoes: Number(p?.total_atribuicoes || 0),
                          taxa_cobertura: Number(p?.taxa_cobertura || 0),
                      }))
                    : [];
                escala.value = Array.isArray(res.escala)
                    ? res.escala.map((e: any) => ({
                          programa_descricao: String(
                              e?.programa_descricao || "—",
                          ),
                          ciclo_descricao: String(e?.ciclo_descricao || "—"),
                          modulo_nome: String(e?.modulo_nome || "—"),
                          componente_nome: String(e?.componente_nome || "—"),
                          carga_horaria: Number(e?.carga_horaria || 0),
                          obrigatorio: Boolean(e?.obrigatorio),
                          titulares: String(e?.titulares || ""),
                          substitutos: String(e?.substitutos || ""),
                          auxiliares: String(e?.auxiliares || ""),
                          coberto: Boolean(e?.coberto),
                      }))
                    : [];
            } else {
                resumo.value = { ...DEFAULT_RESUMO };
                porDocente.value = Array.isArray(res?.por_docente)
                    ? res.por_docente
                    : [];
                porPrograma.value = Array.isArray(res?.por_programa)
                    ? res.por_programa
                    : [];
                escala.value = Array.isArray(res?.escala) ? res.escala : [];
            }
        } catch (e: any) {
            console.error("Erro ao carregar dashboard de atribuição:", e);
            erro.value =
                e?.data?.message ||
                e?.message ||
                "Erro ao carregar painel de atribuição";
        } finally {
            loading.value = false;
        }
    }

    function exportarPdf() {
        const brandColor = store.branding?.cor_principal || "#4E45D5";
        const taxaFmt = resumo.value.taxa_cobertura.toLocaleString("pt-BR", {
            minimumFractionDigits: resumo.value.taxa_cobertura % 1 === 0 ? 0 : 1,
            maximumFractionDigits: 1,
        });
        const maxDocente = Math.max(
            ...porDocente.value.map((d) => d.total_atribuicoes),
            1,
        );

        printEditorialReport({
            eyebrow: `ATRIBUIÇÃO DOCENTE • ${semestreFiltro.value || "GERAL"}`,
            title: "Escala Docente e Cobertura de Componentes",
            entityName:
                store.entidade_ativa?.nome ||
                store.entidade_ativa?.nome_entidade ||
                "EduClick",
            brandColor,
            kpis: [
                {
                    label: "Cobertura",
                    value: `${taxaFmt}%`,
                    hint: `${resumo.value.slots_cobertos}/${resumo.value.total_slots} componente(s)`,
                },
                {
                    label: "Pendentes",
                    value: resumo.value.slots_pendentes,
                    hint: `${resumo.value.slots_sem_titular} sem titular · ${resumo.value.total_ciclos} ciclo(s)`,
                },
                {
                    label: "Total de Atribuições",
                    value: resumo.value.total_atribuicoes,
                    hint: `${porDocente.value.length} docente(s) alocado(s)`,
                },
                {
                    label: "Papéis Alocados",
                    value: `${resumo.value.titulares}T · ${resumo.value.substitutos}S · ${resumo.value.auxiliares}A`,
                    hint: "Titulares · Substitutos · Auxiliares",
                },
            ],
            bars: [
                {
                    title: "Carga por Docente",
                    items: porDocente.value.map((d) => ({
                        label: d.nome_docente,
                        value: d.total_atribuicoes,
                        detail: `${d.total_atribuicoes} atr. (${d.titulares} tit. · ${d.substitutos} sub. · ${d.auxiliares} aux.)`,
                        percentage: Math.round(
                            (d.total_atribuicoes / maxDocente) * 100,
                        ),
                    })),
                },
                {
                    title: "Cobertura por Programa",
                    items: porPrograma.value.map((p) => {
                        const pct =
                            p.total_slots > 0
                                ? Math.round(
                                      (p.slots_cobertos / p.total_slots) * 100,
                                  )
                                : Math.round(p.taxa_cobertura || 0);
                        return {
                            label: p.programa_descricao,
                            value: p.slots_cobertos,
                            detail: `${p.slots_cobertos}/${p.total_slots} (${pct}%) · ${p.slots_pendentes} pend.`,
                            percentage: pct,
                        };
                    }),
                },
            ],
            tables: [
                {
                    title: "Escala Docente",
                    columns: [
                        { label: "Programa" },
                        { label: "Ciclo / Módulo" },
                        { label: "Componente" },
                        { label: "CH", align: "right", mono: true },
                        { label: "Titular(es)" },
                        { label: "Substituto / Auxiliar" },
                        { label: "Status", align: "center" },
                    ],
                    rows: escala.value.map((item) => {
                        const extras = [
                            item.substitutos ? `Sub: ${item.substitutos}` : "",
                            item.auxiliares ? `Aux: ${item.auxiliares}` : "",
                        ]
                            .filter(Boolean)
                            .join(" · ");

                        return [
                            item.programa_descricao || "—",
                            `${item.ciclo_descricao || "—"} · ${item.modulo_nome || "—"}`,
                            `${item.componente_nome || "—"} (${item.obrigatorio ? "Obrig." : "Elet."})`,
                            item.carga_horaria > 0
                                ? `${item.carga_horaria}m`
                                : "—",
                            item.titulares || "—",
                            extras || "—",
                            item.coberto ? "Coberto" : "Pendente",
                        ];
                    }),
                    emptyText: "Nenhum componente registrado na escala docente.",
                },
            ],
        });
    }

    return {
        loading,
        erro,
        semestreFiltro,
        resumo,
        porDocente,
        porPrograma,
        escala,
        fetchDashboard,
        exportarPdf,
    };
}

export type AtribuicaoDashboardContext = ReturnType<
    typeof useAtribuicaoDashboard
>;
