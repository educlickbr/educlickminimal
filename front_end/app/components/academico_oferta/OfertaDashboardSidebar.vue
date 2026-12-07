<script setup lang="ts">
import { computed } from "vue";
import type { OfertaDashboardContext } from "~/composables/academico_oferta/useOfertaDashboard";

const props = defineProps<{
    dashboard: OfertaDashboardContext;
    activeTab?: string;
}>();

const emit = defineEmits<{
    (e: "select-tab", tab: string): void;
}>();

const contadoresEstrutura = computed(() => [
    { key: "areas", label: "ÁREAS", val: props.dashboard.resumo.value.areas },
    { key: "cursos", label: "CURSOS", val: props.dashboard.resumo.value.cursos },
    {
        key: "modulos",
        label: "MÓDULOS",
        val: props.dashboard.resumo.value.modulos,
    },
    {
        key: "componentes",
        label: "COMPON.",
        val: props.dashboard.resumo.value.componentes,
    },
    { key: "ciclos", label: "CICLOS", val: props.dashboard.resumo.value.ciclos },
    {
        key: "programas",
        label: "PROGRAMAS",
        val: props.dashboard.resumo.value.programas,
    },
]);

const barAreasItems = computed(() =>
    props.dashboard.porArea.value.map((a) => ({
        id: a.id_area,
        label: a.nome_area,
        value: a.matriculas_ativas > 0 ? a.matriculas_ativas : a.total_programas,
        secondaryText: `${a.matriculas_ativas} al. · ${a.total_programas} prog.`,
        tone: "accent" as const,
    })),
);

const barProgramasItems = computed(() =>
    props.dashboard.porPrograma.value.slice(0, 5).map((p) => ({
        id: p.id_programa,
        label: p.descricao,
        value: p.matriculas_ativas > 0 ? p.matriculas_ativas : p.total_ciclos,
        secondaryText: `${p.matriculas_ativas} al. · ${p.total_ciclos} cic.`,
        tone: "neutral" as const,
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
    <!-- Bloco 1: Ações / Relatório PDF -->
    <div class="ed-aside-box p-6 flex flex-col gap-4">
        <div
            class="flex items-center justify-between gap-2 pb-2 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">
                PAINEL • OFERTA
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ dashboard.resumo.value.matriculas_ativas }} ALUNO(S)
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

    <!-- Bloco 2: Contadores Estruturais + Gráficos -->
    <section
        aria-label="Indicadores da oferta acadêmica"
        class="ed-aside-box flex flex-col"
    >
        <!-- Skeleton -->
        <template v-if="dashboard.loading.value">
            <div v-for="i in 3" :key="i" class="ed-kpi-cell p-5 flex flex-col gap-2">
                <div class="ed-skeleton h-3 w-28" />
                <div class="ed-skeleton h-8 w-20" />
                <div class="ed-skeleton h-2 w-full" />
            </div>
        </template>

        <template v-else>
            <!-- Grid 3x2 da Estrutura -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-3">
                <div class="flex items-center justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        ESTRUTURA DA OFERTA
                    </span>
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-success)"
                    >
                        {{ dashboard.resumo.value.total_matriculas }} matrículas
                    </span>
                </div>

                <div class="ed-mini-stats-grid">
                    <button
                        v-for="item in contadoresEstrutura"
                        :key="item.key"
                        type="button"
                        class="ed-mini-stat-cell"
                        :class="{
                            'ed-mini-stat-cell--active': activeTab === item.key,
                        }"
                        @click="emit('select-tab', item.key)"
                    >
                        <span class="ed-mini-stat-num tabular-nums">
                            {{ item.val }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-stat-lbl">
                            {{ item.label }}
                        </span>
                    </button>
                </div>
            </div>

            <!-- Gráfico 1: Alunos e Programas por Área -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="ALUNOS E OFERTAS POR ÁREA"
                    :subtitle="`${dashboard.porArea.value.length} ÁREA(S)`"
                    :items="barAreasItems"
                    emptyText="Nenhuma área cadastrada"
                />
            </div>

            <!-- Gráfico 2: Top Programas -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="TOP PROGRAMAS / ALUNOS"
                    :subtitle="`${dashboard.resumo.value.programas} TOTAL`"
                    :items="barProgramasItems"
                    emptyText="Nenhum programa cadastrado"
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
                        {{ dashboard.processosAbertos.value.length }}
                    </span>
                </div>

                <div
                    v-if="dashboard.processosAbertos.value.length === 0"
                    class="text-xs py-1"
                    style="color: var(--ed-outline)"
                >
                    Nenhum processo com janela aberta no momento.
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
                        <div class="flex items-center justify-between gap-2 mt-0.5">
                            <span
                                class="ed-label-sm uppercase tabular-nums"
                                style="color: var(--ed-on-surface-variant); font-size: 10px"
                            >
                                {{ formatShortDate(ps.data_inicio) }} —
                                {{ formatShortDate(ps.data_fim) }}
                            </span>
                            <EdStatusPill
                                :label="
                                    ps.inscricao_aberta
                                        ? 'Inscrições'
                                        : 'Matrículas'
                                "
                                :variant="
                                    ps.inscricao_aberta ? 'success' : 'warning'
                                "
                            />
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

.ed-mini-stats-grid {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    overflow: hidden;
    background-color: var(--ed-surface-low);
}

.ed-mini-stat-cell {
    padding: 10px 6px;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 2px;
    border-right: 1px solid var(--ed-outline-variant);
    border-bottom: 1px solid var(--ed-outline-variant);
    background: transparent;
    cursor: pointer;
    transition: background-color 100ms ease-out;
}

.ed-mini-stat-cell:nth-child(3n) {
    border-right: none;
}

.ed-mini-stat-cell:nth-last-child(-n + 3) {
    border-bottom: none;
}

.ed-mini-stat-cell:hover {
    background-color: var(--ed-surface-container);
}

.ed-mini-stat-cell--active {
    background-color: var(--ed-secondary-container);
}

.ed-mini-stat-num {
    font-family: var(--ed-font-display);
    font-size: 20px;
    line-height: 24px;
    font-weight: 700;
    color: var(--ed-on-surface);
}

.ed-mini-stat-lbl {
    font-size: 9px;
    line-height: 12px;
    color: var(--ed-on-surface-variant);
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
