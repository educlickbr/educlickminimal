<script setup lang="ts">
import { computed } from "vue";
import type { AtribuicaoDashboardContext } from "~/composables/atribuicao/useAtribuicaoDashboard";

const props = defineProps<{
    dashboard: AtribuicaoDashboardContext;
}>();

const totalAtribuicoesLabel = computed(() => {
    const total = props.dashboard.resumo.value.total_atribuicoes;
    return total === 1 ? "1 ATRIBUIÇÃO" : `${total} ATRIBUIÇÕES`;
});

const taxaCoberturaFormatada = computed(() => {
    const val = props.dashboard.resumo.value.taxa_cobertura || 0;
    return val.toLocaleString("pt-BR", {
        minimumFractionDigits: val % 1 === 0 ? 0 : 1,
        maximumFractionDigits: 1,
    });
});

const coberturaCor = computed(() => {
    const { total_slots, slots_pendentes } = props.dashboard.resumo.value;
    if (total_slots === 0) return "var(--ed-on-surface-variant)";
    return slots_pendentes > 0 ? "var(--ed-warning)" : "var(--ed-success)";
});

const barDocentesItems = computed(() =>
    props.dashboard.porDocente.value.slice(0, 6).map((d) => ({
        id: d.id_docente || d.nome_docente,
        label: d.nome_docente,
        value: d.total_atribuicoes,
        secondaryText: `${d.total_atribuicoes} atr. (${d.titulares} tit. · ${d.substitutos} sub.)`,
        tone: "accent" as const,
    })),
);

const barProgramasItems = computed(() =>
    props.dashboard.porPrograma.value.slice(0, 6).map((p) => {
        const pct =
            p.total_slots > 0
                ? Math.round((p.slots_cobertos / p.total_slots) * 100)
                : Math.round(Number(p.taxa_cobertura || 0));
        return {
            id: p.id_programa || p.programa_descricao,
            label: p.programa_descricao,
            value: pct,
            secondaryText: `${p.slots_cobertos}/${p.total_slots} · ${p.slots_pendentes} pend.`,
            tone:
                p.total_slots > 0 && p.slots_pendentes === 0
                    ? ("success" as const)
                    : ("neutral" as const),
        };
    }),
);
</script>

<template>
    <!-- Bloco 1: Ações & Escala PDF -->
    <div class="ed-aside-box p-5 sm:p-6 flex flex-col gap-4">
        <div
            class="flex flex-wrap items-center justify-between gap-2 pb-2 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">
                PAINEL • ATRIBUIÇÃO
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums whitespace-nowrap">
                {{ totalAtribuicoesLabel }}
            </span>
        </div>

        <button
            type="button"
            class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
            :disabled="dashboard.loading.value"
            @click="dashboard.exportarPdf"
        >
            <Icon name="ph:file-pdf-bold" class="w-4 h-4" />
            <span>Exportar Escala PDF</span>
        </button>
    </div>

    <!-- Bloco 2: Indicadores & Gráficos -->
    <section
        aria-label="Indicadores de atribuição docente"
        class="ed-aside-box flex flex-col"
    >
        <!-- Skeleton enquanto carrega -->
        <template v-if="dashboard.loading.value">
            <div v-for="i in 4" :key="i" class="ed-kpi-cell p-5 flex flex-col gap-2">
                <div class="ed-skeleton h-3 w-32" />
                <div class="flex items-baseline justify-between gap-2 mt-1">
                    <div class="ed-skeleton h-8 w-20" />
                    <div class="ed-skeleton h-3 w-24" />
                </div>
            </div>
        </template>

        <template v-else>
            <!-- KPI 1: Cobertura dos Componentes -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-1">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    COBERTURA DOS COMPONENTES
                </span>
                <div class="flex flex-wrap items-baseline justify-between gap-2">
                    <span class="ed-kpi-number tabular-nums">
                        {{ dashboard.resumo.value.slots_cobertos }}/{{
                            dashboard.resumo.value.total_slots
                        }}
                    </span>
                    <span
                        class="text-xs font-medium tabular-nums"
                        :style="{ color: coberturaCor }"
                    >
                        {{ taxaCoberturaFormatada }}% ·
                        {{ dashboard.resumo.value.slots_pendentes }} pend.
                    </span>
                </div>
                <span
                    v-if="dashboard.resumo.value.slots_sem_titular > 0"
                    class="text-xs tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ dashboard.resumo.value.slots_sem_titular }} componente(s)
                    sem titular
                </span>
            </div>

            <!-- KPI 2: Alocações por Papel (grid 3x1) -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-2.5">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    ALOCAÇÕES POR PAPEL
                </span>
                <div class="ed-mini-3grid">
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.titulares }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            TITULAR
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.substitutos }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            SUBSTITUTO
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.auxiliares }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            AUXILIAR
                        </span>
                    </div>
                </div>
            </div>

            <!-- Gráfico 1: Carga por Docente -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="CARGA POR DOCENTE"
                    :subtitle="`${dashboard.porDocente.value.length} DOC.`"
                    :items="barDocentesItems"
                    emptyText="Nenhuma atribuição registrada"
                />
            </div>

            <!-- Gráfico 2: Cobertura por Programa -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="COBERTURA POR PROGRAMA"
                    :subtitle="`${dashboard.porPrograma.value.length} PROG.`"
                    :items="barProgramasItems"
                    :maxValue="100"
                    emptyText="Nenhum programa encontrado"
                />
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
    font-size: 32px;
    line-height: 38px;
    letter-spacing: -0.75px;
    font-weight: 700;
    color: var(--ed-on-surface);
}

.ed-mini-3grid {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
}

.ed-mini-3cell {
    padding: 8px 4px;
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
    font-size: 18px;
    line-height: 22px;
    font-weight: 700;
    color: var(--ed-on-surface);
}

.ed-mini-3lbl {
    font-size: 9px;
    line-height: 12px;
    color: var(--ed-on-surface-variant);
}
</style>
