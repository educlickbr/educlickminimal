import { ref } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";

export interface ProdutosDashboardResumo {
    total_programas: number;
    programas_pagos: number;
    programas_gratuitos: number;
    total_produtos: number;
    produtos_ativos: number;
    produtos_inativos: number;
    total_ofertas: number;
    ofertas_ativas: number;
    ofertas_publicas: number;
    ofertas_ocultas: number;
    ofertas_gratuitas: number;
    ofertas_recorrentes: number;
    ofertas_unicas: number;
    pedidos_concluidos: number;
    receita_centavos: number;
}

export interface ProdutosDashboardPrograma {
    id_programa: string;
    programa_descricao: string;
    total_produtos: number;
    produtos_ativos: number;
    total_ofertas: number;
    ofertas_ativas: number;
}

export interface ProdutosDashboardCatalogoItem {
    programa_descricao: string;
    nome_produto: string;
    produto_ativo: boolean;
    slug: string;
    nome_curto: string;
    valor_centavos: number;
    tipo_pagamento: string;
    parcelamento_maximo: number;
    recorrencia_periodo: string;
    visibilidade: string;
    oferta_ativa: boolean;
}

const DEFAULT_RESUMO: ProdutosDashboardResumo = {
    total_programas: 0,
    programas_pagos: 0,
    programas_gratuitos: 0,
    total_produtos: 0,
    produtos_ativos: 0,
    produtos_inativos: 0,
    total_ofertas: 0,
    ofertas_ativas: 0,
    ofertas_publicas: 0,
    ofertas_ocultas: 0,
    ofertas_gratuitas: 0,
    ofertas_recorrentes: 0,
    ofertas_unicas: 0,
    pedidos_concluidos: 0,
    receita_centavos: 0,
};

function toSafeNumber(value: unknown, fallback = 0): number {
    const parsed = Number(value);
    return Number.isFinite(parsed) ? parsed : fallback;
}

export function useProdutosDashboard() {
    const store = useAppStore();
    const loading = ref(false);
    const erro = ref<string | null>(null);

    const resumo = ref<ProdutosDashboardResumo>({ ...DEFAULT_RESUMO });
    const porPrograma = ref<ProdutosDashboardPrograma[]>([]);
    const catalogo = ref<ProdutosDashboardCatalogoItem[]>([]);

    function formatBrl(centavos: number): string {
        return new Intl.NumberFormat("pt-BR", {
            style: "currency",
            currency: "BRL",
        }).format(toSafeNumber(centavos, 0) / 100);
    }

    async function fetchDashboard() {
        loading.value = true;
        erro.value = null;
        try {
            if (!store.entidade_ativa?.id) {
                await store.initSession();
            }

            const res = (await $fetch(
                "/api/comercial/produtos-dashboard",
            )) as any;

            if (res?.success && res?.resumo && typeof res.resumo === "object") {
                const r = res.resumo;
                resumo.value = {
                    total_programas: toSafeNumber(r.total_programas),
                    programas_pagos: toSafeNumber(r.programas_pagos),
                    programas_gratuitos: toSafeNumber(r.programas_gratuitos),
                    total_produtos: toSafeNumber(r.total_produtos),
                    produtos_ativos: toSafeNumber(r.produtos_ativos),
                    produtos_inativos: toSafeNumber(r.produtos_inativos),
                    total_ofertas: toSafeNumber(r.total_ofertas),
                    ofertas_ativas: toSafeNumber(r.ofertas_ativas),
                    ofertas_publicas: toSafeNumber(r.ofertas_publicas),
                    ofertas_ocultas: toSafeNumber(r.ofertas_ocultas),
                    ofertas_gratuitas: toSafeNumber(r.ofertas_gratuitas),
                    ofertas_recorrentes: toSafeNumber(r.ofertas_recorrentes),
                    ofertas_unicas: toSafeNumber(r.ofertas_unicas),
                    pedidos_concluidos: toSafeNumber(r.pedidos_concluidos),
                    receita_centavos: toSafeNumber(r.receita_centavos),
                };

                porPrograma.value = Array.isArray(res.por_programa)
                    ? res.por_programa.map((p: any) => ({
                          id_programa: String(p?.id_programa || ""),
                          programa_descricao: String(
                              p?.programa_descricao || "Programa",
                          ),
                          total_produtos: toSafeNumber(p?.total_produtos),
                          produtos_ativos: toSafeNumber(p?.produtos_ativos),
                          total_ofertas: toSafeNumber(p?.total_ofertas),
                          ofertas_ativas: toSafeNumber(p?.ofertas_ativas),
                      }))
                    : [];

                catalogo.value = Array.isArray(res.catalogo)
                    ? res.catalogo.map((c: any) => ({
                          programa_descricao: String(
                              c?.programa_descricao || "—",
                          ),
                          nome_produto: String(c?.nome_produto || "—"),
                          produto_ativo: Boolean(c?.produto_ativo),
                          slug: String(c?.slug || ""),
                          nome_curto: String(c?.nome_curto || ""),
                          valor_centavos: toSafeNumber(c?.valor_centavos),
                          tipo_pagamento: String(
                              c?.tipo_pagamento || "unico",
                          ),
                          parcelamento_maximo: toSafeNumber(
                              c?.parcelamento_maximo,
                              1,
                          ),
                          recorrencia_periodo: String(
                              c?.recorrencia_periodo || "mensal",
                          ),
                          visibilidade: String(c?.visibilidade || "publica"),
                          oferta_ativa: Boolean(c?.oferta_ativa),
                      }))
                    : [];
            } else {
                resumo.value = { ...DEFAULT_RESUMO };
                porPrograma.value = [];
                catalogo.value = [];
            }
        } catch (e: any) {
            erro.value =
                e?.data?.message ||
                e?.message ||
                "Erro ao carregar painel comercial de produtos";
        } finally {
            loading.value = false;
        }
    }

    function formatModalidade(item: ProdutosDashboardCatalogoItem): string {
        if (item.tipo_pagamento === "recorrente") {
            return item.recorrencia_periodo === "anual"
                ? "Recorrente (Anual)"
                : "Recorrente (Mensal)";
        }
        return item.parcelamento_maximo > 1
            ? `Parcelado (até ${item.parcelamento_maximo}x)`
            : "À vista";
    }

    function exportarPdf() {
        const brandColor = store.branding?.cor_principal || "#4E45D5";
        const maxOfertas = Math.max(
            ...porPrograma.value.map((p) => p.total_ofertas),
            1,
        );

        printEditorialReport({
            eyebrow: "COMERCIAL • CATÁLOGO DE PRODUTOS E OFERTAS",
            title: "Relatório do Catálogo Comercial",
            entityName:
                store.entidade_ativa?.nome ||
                store.entidade_ativa?.nome_entidade ||
                "EduClick",
            brandColor,
            kpis: [
                {
                    label: "Programas / Produtos",
                    value: `${resumo.value.total_programas} / ${resumo.value.total_produtos}`,
                    hint: `${resumo.value.produtos_ativos} ativo(s) · ${resumo.value.produtos_inativos} inativo(s)`,
                },
                {
                    label: "Ofertas Cadastradas",
                    value: resumo.value.total_ofertas,
                    hint: `${resumo.value.ofertas_ativas} ativa(s) · ${resumo.value.ofertas_gratuitas} gratuita(s)`,
                },
                {
                    label: "Visibilidade / Tipo",
                    value: `${resumo.value.ofertas_publicas} / ${resumo.value.ofertas_ocultas}`,
                    hint: `Públicas / Ocultas · ${resumo.value.ofertas_recorrentes} recor.`,
                },
                {
                    label: "Vendas Concluídas",
                    value: formatBrl(resumo.value.receita_centavos),
                    hint: `${resumo.value.pedidos_concluidos} pedido(s) concluído(s)`,
                },
            ],
            bars: [
                {
                    title: "Ofertas por Programa",
                    items: porPrograma.value.map((p) => ({
                        label: p.programa_descricao,
                        value: p.total_ofertas,
                        detail: `${p.total_ofertas} oferta(s) · ${p.total_produtos} prod.`,
                        percentage: Math.round(
                            (p.total_ofertas / maxOfertas) * 100,
                        ),
                    })),
                },
            ],
            tables: [
                {
                    title: "Catálogo de Produtos e Ofertas",
                    columns: [
                        { label: "Programa" },
                        { label: "Produto" },
                        { label: "Oferta / Slug", mono: true },
                        { label: "Valor", align: "right", mono: true },
                        { label: "Modalidade" },
                        { label: "Visibilidade", align: "center" },
                        { label: "Status", align: "center" },
                    ],
                    rows: catalogo.value.map((c) => [
                        c.programa_descricao,
                        c.produto_ativo
                            ? c.nome_produto
                            : `${c.nome_produto} (Inativo)`,
                        c.nome_curto
                            ? `/${c.slug} · ${c.nome_curto}`
                            : `/${c.slug}`,
                        c.valor_centavos === 0
                            ? "Gratuito"
                            : formatBrl(c.valor_centavos),
                        formatModalidade(c),
                        c.visibilidade === "oculta" ? "Oculta" : "Pública",
                        c.oferta_ativa ? "Ativa" : "Inativa",
                    ]),
                    emptyText: "Nenhuma oferta cadastrada no catálogo.",
                },
            ],
        });
    }

    return {
        loading,
        erro,
        resumo,
        porPrograma,
        catalogo,
        formatBrl,
        fetchDashboard,
        exportarPdf,
    };
}

export type ProdutosDashboardContext = ReturnType<typeof useProdutosDashboard>;
