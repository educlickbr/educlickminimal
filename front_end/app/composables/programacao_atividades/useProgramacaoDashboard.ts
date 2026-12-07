import { ref } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";

export interface ProgramacaoDashboardResumo {
    total_conteudos: number;
    materiais: number;
    atividades: number;
    avaliacoes: number;
    total_blocos: number;
    total_distribuicoes: number;
    regras_operacionais: number;
    regras_visiveis: number;
    regras_ocultas: number;
    regras_destaque: number;
}

export interface ProgramacaoDashboardBloco {
    id_bloco: string;
    titulo: string;
    cor_ident: string;
    total_conteudos: number;
}

export interface ProgramacaoDashboardEscopoDist {
    escopo: string;
    total: number;
}

export interface ProgramacaoDashboardConteudo {
    id: string;
    titulo: string;
    tipo: string;
    tem_arquivo: boolean;
    tem_url: boolean;
    blocos: string;
    autor: string;
    criado_em: string | null;
}

const DEFAULT_RESUMO: ProgramacaoDashboardResumo = {
    total_conteudos: 0,
    materiais: 0,
    atividades: 0,
    avaliacoes: 0,
    total_blocos: 0,
    total_distribuicoes: 0,
    regras_operacionais: 0,
    regras_visiveis: 0,
    regras_ocultas: 0,
    regras_destaque: 0,
};

export function useProgramacaoDashboard(idEntidade?: () => string | null) {
    const store = useAppStore();
    const loading = ref(false);
    const erro = ref<string | null>(null);
    const programaIdFiltro = ref<string | null>(null);

    const resumo = ref<ProgramacaoDashboardResumo>({ ...DEFAULT_RESUMO });
    const topBlocos = ref<ProgramacaoDashboardBloco[]>([]);
    const porEscopoDist = ref<ProgramacaoDashboardEscopoDist[]>([]);
    const listaConteudos = ref<ProgramacaoDashboardConteudo[]>([]);

    async function fetchDashboard(paramsInput?: {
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
            if (paramsInput?.idPrograma) {
                params.id_programa = paramsInput.idPrograma;
            }
            programaIdFiltro.value = paramsInput?.idPrograma || null;

            const res = (await $fetch("/api/programacao_atividades/dashboard", {
                params,
            })) as any;

            if (res?.success && res?.resumo) {
                resumo.value = {
                    total_conteudos: Number(res.resumo.total_conteudos || 0),
                    materiais: Number(res.resumo.materiais || 0),
                    atividades: Number(res.resumo.atividades || 0),
                    avaliacoes: Number(res.resumo.avaliacoes || 0),
                    total_blocos: Number(res.resumo.total_blocos || 0),
                    total_distribuicoes: Number(
                        res.resumo.total_distribuicoes || 0,
                    ),
                    regras_operacionais: Number(
                        res.resumo.regras_operacionais || 0,
                    ),
                    regras_visiveis: Number(res.resumo.regras_visiveis || 0),
                    regras_ocultas: Number(res.resumo.regras_ocultas || 0),
                    regras_destaque: Number(res.resumo.regras_destaque || 0),
                };

                topBlocos.value = Array.isArray(res.top_blocos)
                    ? res.top_blocos.map((b: any) => ({
                          id_bloco: String(b?.id_bloco || ""),
                          titulo: String(b?.titulo || "—"),
                          cor_ident: String(b?.cor_ident || ""),
                          total_conteudos: Number(b?.total_conteudos || 0),
                      }))
                    : [];

                porEscopoDist.value = Array.isArray(res.por_escopo_dist)
                    ? res.por_escopo_dist.map((e: any) => ({
                          escopo: String(e?.escopo || "Outro"),
                          total: Number(e?.total || 0),
                      }))
                    : [];

                listaConteudos.value = Array.isArray(res.lista_conteudos)
                    ? res.lista_conteudos.map((c: any) => ({
                          id: String(c?.id || ""),
                          titulo: String(c?.titulo || "—"),
                          tipo: String(c?.tipo || "material"),
                          tem_arquivo: Boolean(c?.tem_arquivo),
                          tem_url: Boolean(c?.tem_url),
                          blocos: String(c?.blocos || ""),
                          autor: String(c?.autor || ""),
                          criado_em: c?.criado_em ? String(c.criado_em) : null,
                      }))
                    : [];
            } else {
                resumo.value = { ...DEFAULT_RESUMO };
                topBlocos.value = [];
                porEscopoDist.value = [];
                listaConteudos.value = [];
            }
        } catch (e: any) {
            erro.value =
                e?.message ||
                "Erro ao carregar painel de programação de atividades";
        } finally {
            loading.value = false;
        }
    }

    function formatTipoLabel(tipo: string): string {
        if (tipo === "avaliacao") return "Questionário";
        if (tipo === "atividade") return "Atividade";
        return "Material";
    }

    function exportarPdf(programaNome?: string | null) {
        const brandColor = store.branding?.cor_principal || "#4E45D5";
        const maxBloco = Math.max(
            ...topBlocos.value.map((b) => b.total_conteudos),
            1,
        );
        const maxDist = Math.max(
            ...porEscopoDist.value.map((e) => e.total),
            1,
        );

        printEditorialReport({
            eyebrow: programaNome
                ? `PROGRAMAÇÃO DE ATIVIDADES • ${programaNome.toUpperCase()}`
                : "PROGRAMAÇÃO DE ATIVIDADES • REPOSITÓRIO E CURRÍCULO",
            title: "Relatório de Programação de Atividades",
            entityName:
                store.entidade_ativa?.nome ||
                store.entidade_ativa?.nome_entidade ||
                "EduClick",
            brandColor,
            kpis: [
                {
                    label: "Total de Conteúdos",
                    value: resumo.value.total_conteudos,
                    hint: `${resumo.value.materiais} mat. · ${resumo.value.atividades} ativ. · ${resumo.value.avaliacoes} quest.`,
                },
                {
                    label: "Blocos Organizadores",
                    value: resumo.value.total_blocos,
                    hint: "Agrupadores de conteúdo",
                },
                {
                    label: "Distribuições Blueprint",
                    value: resumo.value.total_distribuicoes,
                    hint: "Associações em árvore acadêmica",
                },
                {
                    label: "Regras de Currículo",
                    value: resumo.value.regras_operacionais,
                    hint: `${resumo.value.regras_visiveis} visíveis · ${resumo.value.regras_ocultas} ocultas`,
                },
            ],
            bars: [
                ...(topBlocos.value.length > 0
                    ? [
                          {
                              title: "Conteúdos por Bloco",
                              items: topBlocos.value.map((b) => ({
                                  label: b.titulo,
                                  value: b.total_conteudos,
                                  detail: `${b.total_conteudos} conteúdo(s)`,
                                  percentage: Math.round(
                                      (b.total_conteudos / maxBloco) * 100,
                                  ),
                              })),
                          },
                      ]
                    : []),
                ...(porEscopoDist.value.length > 0
                    ? [
                          {
                              title: "Distribuição Blueprint por Escopo",
                              items: porEscopoDist.value.map((e) => ({
                                  label: e.escopo,
                                  value: e.total,
                                  detail: `${e.total} associação(ões)`,
                                  percentage: Math.round(
                                      (e.total / maxDist) * 100,
                                  ),
                              })),
                          },
                      ]
                    : []),
            ],
            tables: [
                {
                    title: "Catálogo de Conteúdos Cadastrados",
                    columns: [
                        { label: "Título" },
                        { label: "Tipo" },
                        { label: "Blocos" },
                        { label: "Recursos" },
                        { label: "Autor" },
                    ],
                    rows: listaConteudos.value.map((c) => {
                        const recursos = [
                            c.tem_arquivo ? "Arquivo" : "",
                            c.tem_url ? "URL" : "",
                        ]
                            .filter(Boolean)
                            .join(" + ");
                        return [
                            c.titulo,
                            formatTipoLabel(c.tipo),
                            c.blocos || "—",
                            recursos || "Texto",
                            c.autor || "—",
                        ];
                    }),
                    emptyText: "Nenhum conteúdo cadastrado.",
                },
            ],
        });
    }

    return {
        loading,
        erro,
        resumo,
        topBlocos,
        porEscopoDist,
        listaConteudos,
        fetchDashboard,
        exportarPdf,
    };
}

export type ProgramacaoDashboardContext = ReturnType<
    typeof useProgramacaoDashboard
>;
