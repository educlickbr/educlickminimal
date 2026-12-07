<script setup lang="ts">
import { computed } from "vue";
import type { CalendarioDashboardContext } from "~/composables/calendario/useCalendarioDashboard";

const props = defineProps<{
    dashboard: CalendarioDashboardContext;
    selectedYear: number;
}>();

const barProgramasItems = computed(() =>
    props.dashboard.porPrograma.value.map((p) => ({
        id: p.id_programa,
        label: p.programa_descricao,
        value: Number(p.total_aulas || 0),
        secondaryText: `${Number(p.total_aulas || 0)} aul. · ${Number(p.aulas_futuras || 0)} fut.`,
        tone: "accent" as const,
    })),
);

function formatShortDate(dateStr: string | null): string {
    if (!dateStr) return "—";
    const iso = String(dateStr).slice(0, 10);
    if (/^\d{4}-\d{2}-\d{2}$/.test(iso)) {
        const [, mm, dd] = iso.split("-");
        return `${dd}/${mm}`;
    }
    const d = new Date(dateStr);
    if (Number.isNaN(d.getTime())) return "—";
    return d.toLocaleDateString("pt-BR", {
        day: "2-digit",
        month: "2-digit",
        timeZone: "UTC",
    });
}

function formatMarcoPeriodo(
    inicio: string,
    fim: string | null,
): string {
    const iniStr = formatShortDate(inicio);
    if (!fim || fim.slice(0, 10) === inicio.slice(0, 10)) {
        return iniStr;
    }
    return `${iniStr} — ${formatShortDate(fim)}`;
}
</script>

<template>
    <!-- Bloco 1: Painel & Exportar PDF (somente segunda natureza) -->
    <div class="ed-aside-box p-6 flex flex-col gap-4">
        <div
            class="flex items-center justify-between gap-2 pb-2 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">
                PAINEL • {{ selectedYear }}
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ dashboard.resumo.value.total_aulas }} AULA(S)
            </span>
        </div>

        <button
            type="button"
            class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
            :disabled="dashboard.loading.value"
            @click="dashboard.exportarPdf"
        >
            <Icon name="ph:file-pdf-bold" class="w-4 h-4" />
            <span>Exportar Calendário PDF</span>
        </button>
    </div>

    <!-- Bloco 2: KPIs + Aulas por Programa + Próximos Marcos -->
    <section
        aria-label="Indicadores do calendário acadêmico"
        class="ed-aside-box flex flex-col"
    >
        <template v-if="dashboard.loading.value">
            <div v-for="i in 3" :key="i" class="ed-kpi-cell p-5 flex flex-col gap-2">
                <div class="ed-skeleton h-3 w-28" />
                <div class="ed-skeleton h-8 w-20" />
            </div>
        </template>

        <template v-else>
            <!-- KPI 1: Aulas Programadas -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-1">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    AULAS PROGRAMADAS
                </span>
                <div class="flex items-baseline justify-between gap-2">
                    <span class="ed-kpi-number tabular-nums">
                        {{ dashboard.resumo.value.total_aulas }}
                    </span>
                    <span
                        class="text-xs tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        +{{ dashboard.resumo.value.aulas_proximos_7d }} nos próximos 7d
                    </span>
                </div>
            </div>

            <!-- KPI 2: Feriados, Eventos & Recorrentes (grid 3x1) -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-2.5">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    MARCOS DO ANO
                </span>
                <div class="ed-mini-3grid">
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.total_feriados }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            FERIADOS
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.total_eventos }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            EVENTOS
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.feriados_recorrentes }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            RECORRENTES
                        </span>
                    </div>
                </div>
            </div>

            <!-- Gráfico: Aulas por Programa -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="AULAS POR PROGRAMA"
                    :subtitle="`${dashboard.porPrograma.value.length} PROG.`"
                    :items="barProgramasItems"
                    emptyText="Nenhuma aula programada no ano"
                />
            </div>

            <!-- Lista compacta: Próximos Marcos -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-3">
                <div class="flex items-center justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        PRÓXIMOS MARCOS
                    </span>
                    <span
                        class="ed-count-pill ed-label-sm uppercase tabular-nums"
                    >
                        {{ dashboard.proximosMarcos.value.length }}
                    </span>
                </div>

                <div
                    v-if="dashboard.proximosMarcos.value.length === 0"
                    class="text-xs py-1"
                    style="color: var(--ed-outline)"
                >
                    Nenhum feriado ou evento próximo neste ano.
                </div>

                <div v-else class="flex flex-col gap-2">
                    <div
                        v-for="(marco, idx) in dashboard.proximosMarcos.value"
                        :key="`${marco.tipo}-${marco.data_inicio}-${idx}`"
                        class="ed-marco-row"
                    >
                        <div class="flex items-start justify-between gap-2 min-w-0">
                            <div class="flex items-center gap-2 min-w-0">
                                <span
                                    class="ed-marco-dot shrink-0"
                                    :style="{
                                        backgroundColor:
                                            marco.tipo === 'feriado'
                                                ? 'var(--ed-error)'
                                                : 'var(--ed-secondary)',
                                    }"
                                    aria-hidden="true"
                                />
                                <span class="text-xs font-semibold leading-snug truncate">
                                    {{ marco.titulo }}
                                </span>
                            </div>
                            <span
                                class="ed-label-sm uppercase tabular-nums shrink-0"
                                :style="{
                                    color:
                                        marco.tipo === 'feriado'
                                            ? 'var(--ed-error)'
                                            : 'var(--ed-secondary)',
                                }"
                            >
                                {{ formatMarcoPeriodo(marco.data_inicio, marco.data_fim) }}
                            </span>
                        </div>
                        <div class="flex items-center justify-between gap-2 pl-3.5">
                            <span
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-on-surface-variant); font-size: 10px"
                            >
                                {{ marco.tipo === "feriado" ? "Feriado" : "Evento" }}
                            </span>
                            <span
                                v-if="marco.flag"
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-outline); font-size: 10px"
                            >
                                {{ marco.tipo === "feriado" ? "Anual" : "Sobrepõe" }}
                            </span>
                        </div>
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

.ed-marco-row {
    padding: 9px 11px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    display: flex;
    flex-direction: column;
    gap: 2px;
}

.ed-marco-dot {
    width: 6px;
    height: 6px;
    border-radius: 9999px;
}
</style>
