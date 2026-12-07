<script setup lang="ts">
import { computed } from "vue";
import type { SalasDashboardContext } from "~/composables/calendario-salas/useSalasDashboard";

const props = defineProps<{
    dashboard: SalasDashboardContext;
}>();

function formatShortDayMonth(dateStr: string | null | undefined): string {
    if (!dateStr) return "";
    const match = /^(\d{4})-(\d{2})-(\d{2})/.exec(dateStr);
    if (!match) return "";
    return `${match[3]}/${match[2]}`;
}

const periodoBadge = computed(() => {
    const ini = formatShortDayMonth(props.dashboard.resumo.value.data_inicio);
    const fim = formatShortDayMonth(props.dashboard.resumo.value.data_fim);
    if (ini && fim) return `${ini} — ${fim}`;
    return `${props.dashboard.resumo.value.salas_ativas} ATIVA(S)`;
});

const taxaOcupacaoFormatada = computed(() => {
    const val = Number(props.dashboard.resumo.value.taxa_ocupacao || 0);
    return val.toLocaleString("pt-BR", {
        minimumFractionDigits: val % 1 === 0 ? 0 : 1,
        maximumFractionDigits: 1,
    });
});

const barSalasItems = computed(() =>
    props.dashboard.porSala.value.slice(0, 8).map((s) => ({
        id: s.id_sala,
        label: s.nome_sala,
        value: s.total_reservas,
        secondaryText: `${s.total_reservas} res. (${s.reservas_aula}a · ${s.reservas_evento}e)`,
        tone: "accent" as const,
    })),
);

const barTurnosItems = computed(() =>
    props.dashboard.porTurno.value.map((t) => ({
        id: t.turno,
        label: t.turno,
        value: t.total_reservas,
        secondaryText: `${t.total_reservas} res. · ${t.total_horarios} hor.`,
        tone: "neutral" as const,
    })),
);
</script>

<template>
    <!-- Bloco 1: Painel & Relatório PDF (somente segunda natureza) -->
    <div class="ed-aside-box p-6 flex flex-col gap-4">
        <div
            class="flex items-center justify-between gap-2 pb-2 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">
                PAINEL • SALAS
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ periodoBadge }}
            </span>
        </div>

        <button
            type="button"
            class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
            :disabled="dashboard.loading.value"
            @click="dashboard.exportarPdf()"
        >
            <Icon name="ph:file-pdf-bold" class="w-4 h-4" />
            <span>Exportar Grade PDF</span>
        </button>
    </div>

    <!-- Bloco 2: KPIs & Gráficos de Ocupação -->
    <section
        aria-label="Indicadores de ocupação de salas"
        class="ed-aside-box flex flex-col"
    >
        <template v-if="dashboard.loading.value">
            <div v-for="i in 4" :key="i" class="ed-kpi-cell p-5 flex flex-col gap-2">
                <div class="ed-skeleton h-3 w-28" />
                <div class="ed-skeleton h-8 w-20" />
            </div>
        </template>

        <template v-else>
            <!-- KPI 1: Reservas na Semana -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-1">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    RESERVAS NA SEMANA
                </span>
                <div class="flex flex-wrap items-baseline justify-between gap-2">
                    <span class="ed-kpi-number tabular-nums">
                        {{ dashboard.resumo.value.total_reservas }}
                    </span>
                    <span
                        class="text-xs font-medium tabular-nums"
                        style="color: var(--ed-secondary)"
                    >
                        {{ taxaOcupacaoFormatada }}% ·
                        {{ dashboard.resumo.value.reservas_aula }} aula(s) vs
                        {{ dashboard.resumo.value.reservas_evento }} evento(s)
                    </span>
                </div>
            </div>

            <!-- KPI 2: Grid 3x1 Infraestrutura -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-2.5">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    ESTRUTURA DA GRADE
                </span>
                <div class="ed-mini-3grid">
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.salas_ativas }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            SALAS ATIVAS
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.horarios_ativos }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            HORÁRIOS
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.intervalos }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            INTERVALOS
                        </span>
                    </div>
                </div>
            </div>

            <!-- Gráfico 1: Ocupação por Sala -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="OCUPAÇÃO POR SALA"
                    :subtitle="`${dashboard.porSala.value.length} SALA(S)`"
                    :items="barSalasItems"
                    emptyText="Nenhuma sala com ocupação no período"
                />
            </div>

            <!-- Gráfico 2: Distribuição por Turno -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="DISTRIBUIÇÃO POR TURNO"
                    :subtitle="`${dashboard.porTurno.value.length} TURNO(S)`"
                    :items="barTurnosItems"
                    emptyText="Nenhum turno com horários cadastrados"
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
    font-size: 34px;
    line-height: 40px;
    letter-spacing: -0.75px;
    font-weight: 700;
    color: var(--ed-on-surface);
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
    padding: 8px 4px;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 2px;
    border-right: 1px solid var(--ed-outline-variant);
    text-align: center;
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
