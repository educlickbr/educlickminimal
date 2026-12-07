<script setup lang="ts">
import { computed } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";

const props = defineProps<{
    pedidos: any[];
    loading: boolean;
    formatarData: (iso: string | null | undefined) => string;
}>();

const store = useAppStore();

const totalCursos = computed(() => props.pedidos.length);

const ativosCount = computed(
    () => props.pedidos.filter((p) => p?.status === "concluido").length,
);

const pendentesCount = computed(() =>
    Math.max(0, totalCursos.value - ativosCount.value),
);

const gratuitosCount = computed(
    () =>
        props.pedidos.filter((p) => Number(p?.valor_pago_centavos || 0) === 0)
            .length,
);

const pagosCount = computed(() =>
    Math.max(0, totalCursos.value - gratuitosCount.value),
);

const totalInvestidoCentavos = computed(() =>
    props.pedidos.reduce(
        (acc, p) => acc + Math.max(0, Number(p?.valor_pago_centavos || 0)),
        0,
    ),
);

const ultimaAquisicao = computed(() => {
    if (props.pedidos.length === 0) return null;
    const ordenado = [...props.pedidos].sort((a, b) => {
        const ta = a?.criado_em ? new Date(a.criado_em).getTime() : 0;
        const tb = b?.criado_em ? new Date(b.criado_em).getTime() : 0;
        return tb - ta;
    });
    return ordenado[0]?.criado_em
        ? props.formatarData(ordenado[0].criado_em)
        : null;
});

function formatBrl(centavos: number): string {
    return (Number(centavos || 0) / 100).toLocaleString("pt-BR", {
        style: "currency",
        currency: "BRL",
    });
}

function exportarPdf() {
    const brandColor = store.branding?.cor_principal || "#4E45D5";

    printEditorialReport({
        eyebrow: "PORTAL DO ESTUDANTE • MEUS CURSOS",
        title: "Histórico de Cursos Adquiridos",
        entityName:
            store.entidade_ativa?.nome ||
            store.entidade_ativa?.nome_entidade ||
            "EduClick",
        brandColor,
        kpis: [
            {
                label: "Total de Cursos",
                value: totalCursos.value,
                hint: `${ativosCount.value} ativo(s) · ${pendentesCount.value} pendente(s)`,
            },
            {
                label: "Modalidade",
                value: `${gratuitosCount.value} / ${pagosCount.value}`,
                hint: "Gratuito(s) / Pago(s)",
            },
            {
                label: "Total Investido",
                value: formatBrl(totalInvestidoCentavos.value),
                hint: ultimaAquisicao.value
                    ? `Última compra: ${ultimaAquisicao.value}`
                    : "Sem aquisições",
            },
        ],
        tables: [
            {
                title: "Relação de Matrículas e Pedidos",
                columns: [
                    { label: "Programa / Curso" },
                    { label: "Código", mono: true },
                    { label: "Status", align: "center" },
                    { label: "Valor Pago", align: "right", mono: true },
                    { label: "Adquirido em", align: "right", mono: true },
                ],
                rows: props.pedidos.map((ped) => [
                    ped.programa_descricao || ped.nome_curso || "—",
                    ped.nome_curto || "—",
                    ped.status === "concluido" ? "Ativo" : "Pendente",
                    Number(ped.valor_pago_centavos || 0) > 0
                        ? formatBrl(ped.valor_pago_centavos)
                        : "Gratuito",
                    props.formatarData(ped.criado_em),
                ]),
                emptyText: "Nenhum curso adquirido até o momento.",
            },
        ],
    });
}

const guideSteps = [
    {
        code: "01 / CURSOS ATIVOS",
        text: "Clique em qualquer cartão com status Ativo para abrir imediatamente suas aulas e atividades no LMS.",
    },
    {
        code: "02 / COMPENSAÇÃO",
        text: "Pedidos com status Pendente aguardam confirmação automática do gateway antes da liberação do acesso.",
    },
];
</script>

<template>
    <!-- Bloco 1: Painel & Exportação PDF (somente segunda natureza) -->
    <div class="ed-aside-box p-5 sm:p-6 flex flex-col gap-4">
        <div
            class="flex flex-wrap items-center justify-between gap-2 pb-2 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-secondary)"
            >
                PAINEL • MEUS CURSOS
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ totalCursos }} CURS.
            </span>
        </div>

        <button
            type="button"
            class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
            :disabled="loading"
            @click="exportarPdf()"
        >
            <Icon name="ph:file-pdf-bold" class="w-4 h-4" />
            <span>Exportar Histórico PDF</span>
        </button>
    </div>

    <!-- Bloco 2: Indicadores do Aluno -->
    <section
        aria-label="Resumo das aquisições do aluno"
        class="ed-aside-box flex flex-col"
    >
        <template v-if="loading">
            <div
                v-for="i in 2"
                :key="i"
                class="ed-kpi-cell p-5 flex flex-col gap-2"
            >
                <div class="ed-skeleton h-3 w-28" />
                <div class="ed-skeleton h-8 w-24" />
                <div class="ed-skeleton h-2 w-full" />
            </div>
        </template>

        <template v-else>
            <!-- KPI 1: Matrículas e Status (grid 3x1) -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-2.5">
                <div class="flex items-baseline justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        MATRÍCULAS E STATUS
                    </span>
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-success)"
                    >
                        {{ ativosCount }} ativo(s)
                    </span>
                </div>

                <div class="ed-mini-3grid">
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ totalCursos }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            TOTAL
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ ativosCount }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            ATIVOS
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ pendentesCount }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            PEND.
                        </span>
                    </div>
                </div>

                <div
                    class="flex flex-wrap items-center gap-x-2 gap-y-1 text-xs tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    <span>{{ gratuitosCount }} gratuito(s)</span>
                    <span>·</span>
                    <span>{{ pagosCount }} pago(s)</span>
                </div>
            </div>

            <!-- KPI 2: Total Investido -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-1.5">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    INVESTIMENTO TOTAL
                </span>

                <span class="ed-kpi-number-md tabular-nums">
                    {{ formatBrl(totalInvestidoCentavos) }}
                </span>

                <span
                    class="text-xs tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{
                        ultimaAquisicao
                            ? `Última aquisição em ${ultimaAquisicao}`
                            : "Nenhuma aquisição registrada"
                    }}
                </span>
            </div>
        </template>
    </section>

    <!-- Bloco 3: Orientações de Acesso -->
    <section
        aria-label="Orientações de acesso aos cursos"
        class="ed-aside-box p-5 sm:p-6 flex flex-col gap-3.5"
    >
        <div
            class="flex flex-col gap-1 pb-2 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-secondary)"
            >
                GUIA RÁPIDO
            </span>
            <h3
                class="ed-font-headline text-base"
                style="color: var(--ed-on-surface)"
            >
                Como acessar suas aulas
            </h3>
        </div>

        <ol class="flex flex-col gap-2.5">
            <li
                v-for="step in guideSteps"
                :key="step.code"
                class="ed-guide-step"
            >
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-secondary)"
                >
                    {{ step.code }}
                </span>
                <p
                    class="text-xs leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ step.text }}
                </p>
            </li>
        </ol>
    </section>
</template>

<style scoped>
.ed-aside-box {
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

.ed-count-pill {
    padding: 3px 8px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface);
    white-space: nowrap;
}

.ed-kpi-cell {
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-kpi-cell:last-child {
    border-bottom: none;
}

.ed-mini-3grid {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    overflow: hidden;
    background-color: var(--ed-surface-low);
}

.ed-mini-3cell {
    padding: 10px 6px;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 2px;
    border-right: 1px solid var(--ed-outline-variant);
}

.ed-mini-3cell:last-child {
    border-right: none;
}

.ed-mini-3num {
    font-family: var(--ed-font-display);
    font-size: 20px;
    line-height: 24px;
    font-weight: 700;
    color: var(--ed-on-surface);
}

.ed-mini-3lbl {
    font-size: 9px;
    line-height: 12px;
    color: var(--ed-on-surface-variant);
}

.ed-kpi-number-md {
    font-family: var(--ed-font-display);
    font-size: 26px;
    line-height: 32px;
    letter-spacing: -0.5px;
    font-weight: 700;
    color: var(--ed-on-surface);
}

.ed-guide-step {
    padding: 10px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    display: flex;
    flex-direction: column;
    gap: 4px;
}
</style>
