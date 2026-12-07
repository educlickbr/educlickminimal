<script setup lang="ts">
import { computed } from "vue";
import type { MatriculasDashboardContext } from "~/composables/matriculas/useMatriculasDashboard";

const props = defineProps<{
    dashboard: MatriculasDashboardContext;
    totalResultados: number;
    podeExportar: boolean;
}>();

const emit = defineEmits<{
    (e: "exportar"): void;
}>();

const painelLabel = computed(() => {
    const refSemestre = props.dashboard.semestreReferencia.value;
    return refSemestre ? `PAINEL • ${refSemestre}` : "PAINEL • GERAL";
});

const percentualAtivasFormatado = computed(() => {
    const val = props.dashboard.resumo.value.percentual_ativas || 0;
    return val.toLocaleString("pt-BR", {
        minimumFractionDigits: val % 1 === 0 ? 0 : 1,
        maximumFractionDigits: 1,
    });
});
</script>

<template>
    <!-- Bloco de Ação + Contador -->
    <div class="ed-aside-box p-6 flex flex-col gap-4">
        <div
            class="flex items-center justify-between gap-2 pb-2 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-secondary)"
            >
                {{ painelLabel }}
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ totalResultados }} MATRÍCULA(S)
            </span>
        </div>

        <button
            type="button"
            class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
            :disabled="!podeExportar"
            @click="emit('exportar')"
        >
            <Icon name="ph:download-simple-bold" class="w-4 h-4" />
            <span>Exportar Relatório</span>
        </button>
    </div>

    <!-- Bloco de Indicadores (KPIs) -->
    <section
        aria-label="Indicadores de matrículas"
        class="ed-aside-box ed-kpi-stack grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-1"
    >
        <!-- Skeleton enquanto carrega -->
        <template v-if="dashboard.loading.value">
            <div v-for="i in 4" :key="i" class="ed-kpi-cell p-6 flex flex-col gap-2">
                <div class="ed-skeleton h-3 w-28" />
                <div class="flex items-baseline justify-between gap-2 mt-1">
                    <div class="ed-skeleton h-9 w-16" />
                    <div class="ed-skeleton h-3 w-24" />
                </div>
            </div>
        </template>

        <template v-else>
            <!-- KPI 1: Total de Matrículas -->
            <div class="ed-kpi-cell p-6 flex flex-col gap-1">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    TOTAL DE MATRÍCULAS
                </span>
                <div class="flex items-baseline justify-between gap-2">
                    <span class="ed-kpi-number tabular-nums">
                        {{ dashboard.resumo.value.total_matriculas }}
                    </span>
                    <span
                        class="text-xs tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        <template v-if="dashboard.resumo.value.ultimos_30_dias > 0">
                            +{{ dashboard.resumo.value.ultimos_30_dias }} nos últimos 30d
                        </template>
                        <template v-else>
                            {{ dashboard.resumo.value.total_turmas }} turma(s) vinculada(s)
                        </template>
                    </span>
                </div>
            </div>

            <!-- KPI 2: Matrículas Ativas -->
            <div class="ed-kpi-cell p-6 flex flex-col gap-1">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    MATRÍCULAS ATIVAS
                </span>
                <div class="flex items-baseline justify-between gap-2">
                    <span class="ed-kpi-number tabular-nums">
                        {{ dashboard.resumo.value.total_ativas }}
                    </span>
                    <span
                        class="text-xs font-medium tabular-nums"
                        style="color: var(--ed-success)"
                    >
                        {{ percentualAtivasFormatado }}% ativas
                    </span>
                </div>
            </div>

            <!-- KPIs dinâmicos por área -->
            <div
                v-for="area in dashboard.porArea.value"
                :key="area.id_area || area.nome_area"
                class="ed-kpi-cell p-6 flex flex-col gap-1"
            >
                <span
                    class="ed-label-sm uppercase truncate"
                    style="color: var(--ed-on-surface-variant)"
                    :title="area.nome_area"
                >
                    {{ area.nome_area }}
                </span>
                <div class="flex items-baseline justify-between gap-2">
                    <span class="ed-kpi-number tabular-nums">
                        {{ area.total_matriculas }}
                    </span>
                    <span
                        class="text-xs tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ area.total_turmas }}
                        {{
                            area.total_turmas === 1
                                ? "turma em andamento"
                                : "turmas em andamento"
                        }}
                    </span>
                </div>
            </div>

            <!-- Fallback se não houver áreas com matrículas -->
            <div
                v-if="dashboard.porArea.value.length === 0"
                class="ed-kpi-cell p-6 flex flex-col gap-1"
            >
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    INATIVAS / CANCELADAS
                </span>
                <div class="flex items-baseline justify-between gap-2">
                    <span class="ed-kpi-number tabular-nums">
                        {{
                            dashboard.resumo.value.total_inativas +
                            dashboard.resumo.value.total_canceladas
                        }}
                    </span>
                    <span
                        class="text-xs tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ dashboard.resumo.value.total_inativas }} inat. ·
                        {{ dashboard.resumo.value.total_canceladas }} canc.
                    </span>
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
    padding: 4px 8px;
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

@media (min-width: 640px) and (max-width: 1023px) {
    .ed-kpi-cell {
        border-right: 1px solid var(--ed-outline-variant);
    }
    .ed-kpi-cell:nth-child(2n) {
        border-right: none;
    }
}

.ed-kpi-number {
    font-family: var(--ed-font-display);
    font-size: 36px;
    line-height: 42px;
    letter-spacing: -0.75px;
    font-weight: 700;
    color: var(--ed-on-surface);
}

.ed-skeleton {
    border-radius: 2px;
    background-color: var(--ed-surface-container);
    animation: edPulse 1.4s ease-in-out infinite;
}

@keyframes edPulse {
    0%,
    100% {
        opacity: 0.45;
    }
    50% {
        opacity: 0.9;
    }
}
</style>
