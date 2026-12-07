<script setup lang="ts">
import { computed } from "vue";
import type { ProcessosDashboardContext } from "~/composables/processos/useProcessosDashboard";

const props = defineProps<{
    dashboard: ProcessosDashboardContext;
    totalResultados: number;
}>();

const painelLabel = computed(() => {
    const refSem = props.dashboard.semestreReferencia.value;
    return refSem ? `PAINEL • ${refSem}` : "PAINEL • PROCESSOS";
});

const taxaFormatada = computed(() => {
    const val = props.dashboard.resumo.value.taxa_aprovacao || 0;
    return val.toLocaleString("pt-BR", {
        minimumFractionDigits: val % 1 === 0 ? 0 : 1,
        maximumFractionDigits: 1,
    });
});

const barFunilItems = computed(() =>
    props.dashboard.funil.value.map((etapa) => ({
        id: etapa.etapa,
        label: etapa.etapa,
        value: etapa.aprovados,
        secondaryText: `${etapa.aprovados} aprov. · ${etapa.pendentes} pend.`,
        tone: "success" as const,
    })),
);

const barAreasItems = computed(() =>
    props.dashboard.porArea.value.map((a) => ({
        id: a.id_area || a.nome_area,
        label: a.nome_area,
        value: a.total_inscricoes,
        secondaryText: `${a.total_inscricoes} insc. (${a.aprovados} aprov.)`,
        tone: "accent" as const,
    })),
);

function formatShortDate(dateStr: string | null): string {
    if (!dateStr) return "—";
    const d = new Date(dateStr);
    if (Number.isNaN(d.getTime())) return "—";
    return d.toLocaleDateString("pt-BR", {
        day: "2-digit",
        month: "2-digit",
    });
}
</script>

<template>
    <!-- Bloco 1: Ações & Exportar PDF -->
    <div class="ed-aside-box p-6 flex flex-col gap-4">
        <div
            class="flex items-center justify-between gap-2 pb-2 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">
                {{ painelLabel }}
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ totalResultados }} INSCRITO(S)
            </span>
        </div>

        <button
            type="button"
            class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
            :disabled="dashboard.loading.value"
            @click="dashboard.exportarPdf"
        >
            <Icon name="ph:file-pdf-bold" class="w-4 h-4" />
            <span>Exportar Relatório PDF</span>
        </button>
    </div>

    <!-- Bloco 2: KPIs + Funil + Distribuição -->
    <section
        aria-label="Indicadores de processos seletivos"
        class="ed-aside-box flex flex-col"
    >
        <template v-if="dashboard.loading.value">
            <div v-for="i in 3" :key="i" class="ed-kpi-cell p-5 flex flex-col gap-2">
                <div class="ed-skeleton h-3 w-28" />
                <div class="ed-skeleton h-8 w-20" />
            </div>
        </template>

        <template v-else>
            <!-- KPI 1: Total de Inscritos -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-1">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    TOTAL DE INSCRITOS
                </span>
                <div class="flex items-baseline justify-between gap-2">
                    <span class="ed-kpi-number tabular-nums">
                        {{ dashboard.resumo.value.total_inscricoes }}
                    </span>
                    <span
                        class="text-xs tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        +{{ dashboard.resumo.value.ultimos_7_dias }} últimos 7d
                    </span>
                </div>
            </div>

            <!-- KPI 2: Aprovados & Pendentes -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-1">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    CANDIDATURAS APROVADAS
                </span>
                <div class="flex items-baseline justify-between gap-2">
                    <span class="ed-kpi-number tabular-nums">
                        {{ dashboard.resumo.value.aprovados }}
                    </span>
                    <span
                        class="text-xs font-medium tabular-nums"
                        style="color: var(--ed-success)"
                    >
                        {{ taxaFormatada }}% aprovação ·
                        {{ dashboard.resumo.value.pendentes }} pend.
                    </span>
                </div>
            </div>

            <!-- Gráfico 1: Funil de Avaliação -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="FUNIL DE AVALIAÇÃO (APROVADOS)"
                    :items="barFunilItems"
                    :maxValue="Math.max(dashboard.resumo.value.total_inscricoes, 1)"
                    emptyText="Nenhuma avaliação registrada"
                />
            </div>

            <!-- Gráfico 2: Inscritos por Área -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="INSCRITOS POR ÁREA"
                    :subtitle="`${dashboard.porArea.value.length} ÁREA(S)`"
                    :items="barAreasItems"
                    emptyText="Nenhuma área com inscritos"
                />
            </div>

            <!-- Processos Seletivos Abertos -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-3">
                <div class="flex items-center justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        PROCESSOS ABERTOS
                    </span>
                    <span
                        class="ed-count-pill ed-label-sm uppercase tabular-nums"
                    >
                        {{ dashboard.resumo.value.processos_abertos }}
                    </span>
                </div>

                <div
                    v-if="dashboard.processosAbertos.value.length === 0"
                    class="text-xs py-1"
                    style="color: var(--ed-outline)"
                >
                    Nenhum processo seletivo aberto neste momento.
                </div>

                <div v-else class="flex flex-col gap-2">
                    <div
                        v-for="ps in dashboard.processosAbertos.value"
                        :key="ps.id"
                        class="ed-proc-row"
                    >
                        <div class="flex items-start justify-between gap-2">
                            <span class="text-xs font-semibold leading-snug">
                                {{ ps.nome_processo }}
                            </span>
                            <span
                                class="ed-label-sm uppercase tabular-nums shrink-0"
                                style="color: var(--ed-secondary)"
                            >
                                {{ ps.total_inscritos }} insc.
                            </span>
                        </div>
                        <span
                            class="text-[11px] truncate"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ ps.programa_descricao }}
                        </span>
                        <span
                            class="ed-label-sm uppercase tabular-nums mt-0.5"
                            style="color: var(--ed-on-surface-variant); font-size: 10px"
                        >
                            {{ formatShortDate(ps.data_inicio) }} —
                            {{ formatShortDate(ps.data_fim) }}
                        </span>
                    </div>
                </div>
            </div>
        </template>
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
}

.ed-kpi-cell {
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-kpi-cell:last-child {
    border-bottom: none;
}

.ed-kpi-number {
    font-family: var(--ed-font-display);
    font-size: 34px;
    line-height: 40px;
    letter-spacing: -0.75px;
    font-weight: 700;
    color: var(--ed-on-surface);
}

.ed-proc-row {
    padding: 10px 12px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    display: flex;
    flex-direction: column;
    gap: 2px;
}
</style>
