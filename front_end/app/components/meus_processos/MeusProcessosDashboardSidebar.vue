<script setup lang="ts">
import { computed, unref } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";
import type { useMeusProcessos } from "~/composables/meus-processos/useMeusProcessos";
import type { EdBarChartItem } from "~/components/global/EdBarChart.vue";

const props = defineProps<{
    ctx: ReturnType<typeof useMeusProcessos>;
}>();

const store = useAppStore();

const inscricoesList = computed<any[]>(
    () => unref(props.ctx.inscricoes) || [],
);
const totalGeral = computed<number>(() => Number(unref(props.ctx.total) || 0));
const isLoading = computed<boolean>(() => Boolean(unref(props.ctx.isLoading)));

const aprovadasCount = computed(
    () =>
        inscricoesList.value.filter(
            (i) => i?.status_candidatura === "aprovado",
        ).length,
);

const reprovadasCount = computed(
    () =>
        inscricoesList.value.filter(
            (i) => i?.status_candidatura === "reprovado",
        ).length,
);

const pendentesCount = computed(
    () =>
        inscricoesList.value.filter(
            (i) =>
                i?.status_candidatura !== "aprovado" &&
                i?.status_candidatura !== "reprovado",
        ).length,
);

const matriculadasCount = computed(
    () =>
        inscricoesList.value.filter((i) => i?.ja_matriculado === true).length,
);

const resumoEtapasItems = computed<EdBarChartItem[]>(() => {
    if (inscricoesList.value.length === 0) return [];
    return [
        {
            id: "aprovadas",
            label: "Aprovadas",
            value: aprovadasCount.value,
            tone: "success",
        },
        {
            id: "pendentes",
            label: "Pendentes",
            value: pendentesCount.value,
            tone: "warning",
        },
        {
            id: "matriculadas",
            label: "Matriculadas",
            value: matriculadasCount.value,
            tone: "accent",
        },
        {
            id: "reprovadas",
            label: "Reprovadas",
            value: reprovadasCount.value,
            tone: "danger",
        },
    ];
});

function statusTexto(status: string | null | undefined): string {
    switch (status) {
        case "aprovado":
            return "Aprovado";
        case "reprovado":
            return "Reprovado";
        case "pendente":
            return "Pendente";
        default:
            return "Em análise";
    }
}

function situacaoMatricula(insc: any): string {
    if (insc?.ja_matriculado) return "Matriculado";
    if (insc?.status_candidatura === "aprovado") return "Liberada";
    if (insc?.status_candidatura === "reprovado") return "Não aprovada";
    return "Aguardando";
}

function exportarPdf() {
    const brandColor = store.branding?.cor_principal || "#4E45D5";
    const maxBar = Math.max(inscricoesList.value.length, 1);

    printEditorialReport({
        eyebrow: "PORTAL DO ESTUDANTE • MEUS PROCESSOS",
        title: "Histórico de Inscrições em Processos Seletivos",
        entityName:
            store.entidade_ativa?.nome ||
            store.entidade_ativa?.nome_entidade ||
            "EduClick",
        brandColor,
        kpis: [
            {
                label: "Total de Inscrições",
                value: totalGeral.value,
                hint:
                    inscricoesList.value.length < totalGeral.value
                        ? `${inscricoesList.value.length} exibida(s) na página`
                        : "Visão completa",
            },
            {
                label: "Aprovadas",
                value: aprovadasCount.value,
                hint: `${pendentesCount.value} pendente(s)`,
            },
            {
                label: "Matriculadas",
                value: matriculadasCount.value,
                hint: `${Math.max(0, aprovadasCount.value - matriculadasCount.value)} aguardando matrícula`,
            },
            {
                label: "Reprovadas",
                value: reprovadasCount.value,
                hint: "Nas inscrições exibidas",
            },
        ],
        bars: [
            {
                title: "Resumo por Etapa",
                items: [
                    {
                        label: "Aprovadas",
                        value: aprovadasCount.value,
                        detail: String(aprovadasCount.value),
                        percentage: Math.round(
                            (aprovadasCount.value / maxBar) * 100,
                        ),
                    },
                    {
                        label: "Pendentes",
                        value: pendentesCount.value,
                        detail: String(pendentesCount.value),
                        percentage: Math.round(
                            (pendentesCount.value / maxBar) * 100,
                        ),
                    },
                    {
                        label: "Matriculadas",
                        value: matriculadasCount.value,
                        detail: String(matriculadasCount.value),
                        percentage: Math.round(
                            (matriculadasCount.value / maxBar) * 100,
                        ),
                    },
                    {
                        label: "Reprovadas",
                        value: reprovadasCount.value,
                        detail: String(reprovadasCount.value),
                        percentage: Math.round(
                            (reprovadasCount.value / maxBar) * 100,
                        ),
                    },
                ],
            },
        ],
        tables: [
            {
                title: "Relação de Inscrições",
                columns: [
                    { label: "Curso / Processo" },
                    { label: "Área" },
                    { label: "Semestre", mono: true },
                    { label: "Dados / Docs / Candidatura" },
                    { label: "Matrícula", align: "center" },
                    { label: "Inscrito em", align: "right", mono: true },
                ],
                rows: inscricoesList.value.map((insc) => [
                    insc.nome_curso || insc.nome_processo || "—",
                    insc.nome_area || "—",
                    insc.ano_semestre
                        ? props.ctx.formatarAnoSemestre(insc.ano_semestre)
                        : "—",
                    `${statusTexto(insc.status_dados)} / ${statusTexto(insc.status_documentacao)} / ${statusTexto(insc.status_candidatura)}`,
                    situacaoMatricula(insc),
                    props.ctx.formatarData(insc.data_inscricao),
                ]),
                emptyText: "Nenhuma inscrição registrada até o momento.",
            },
        ],
    });
}

const guideSteps = [
    {
        code: "01 / ETAPAS DO PROCESSO",
        text: "Acompanhe nos cartões o andamento de Dados, Documentação e Candidatura e abra o registro completo ao selecionar uma inscrição.",
    },
    {
        code: "02 / MATRÍCULA LIBERADA",
        text: "Quando a candidatura for aprovada, o acesso para concluir a matrícula fica habilitado diretamente no cartão correspondente.",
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
                PAINEL • PROCESSOS
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ ctx.total.value }} INSCR.
            </span>
        </div>

        <button
            type="button"
            class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
            :disabled="isLoading"
            @click="exportarPdf()"
        >
            <Icon name="ph:file-pdf-bold" class="w-4 h-4" />
            <span>Exportar Histórico PDF</span>
        </button>
    </div>

    <!-- Bloco 2: Indicadores e Resumo por Etapa -->
    <section
        aria-label="Indicadores das inscrições"
        class="ed-aside-box flex flex-col"
    >
        <template v-if="isLoading">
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
            <!-- KPI 1: Grid 3x1 -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-2.5">
                <div class="flex items-baseline justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        SITUAÇÃO GERAL
                    </span>
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-success)"
                    >
                        {{ aprovadasCount }} aprovada(s)
                    </span>
                </div>

                <div class="ed-mini-3grid">
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ ctx.total.value }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            TOTAL
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ aprovadasCount }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            APROVADAS
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ matriculadasCount }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            MATRICULADAS
                        </span>
                    </div>
                </div>

                <div
                    class="flex flex-wrap items-center gap-x-2 gap-y-1 text-xs tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    <span>{{ pendentesCount }} pendente(s)</span>
                    <span>·</span>
                    <span>{{ reprovadasCount }} reprovada(s)</span>
                </div>
            </div>

            <!-- Gráfico: Resumo por Etapa -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="RESUMO POR ETAPA"
                    :subtitle="`${inscricoesList.length} EXIBIDA(S)`"
                    :items="resumoEtapasItems"
                    :maxValue="Math.max(inscricoesList.length, 1)"
                    emptyText="Nenhuma inscrição registrada"
                />
            </div>
        </template>
    </section>

    <!-- Bloco 3: Guia Rápido -->
    <section
        aria-label="Orientações sobre acompanhamento de inscrições"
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
                Como acompanhar sua inscrição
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
    min-width: 0;
    padding: 10px 4px;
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
    letter-spacing: 0.04em;
    text-align: center;
    color: var(--ed-on-surface-variant);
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
