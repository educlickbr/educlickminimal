<script setup lang="ts">
import { computed } from "vue";
import type { DocentesDashboardContext } from "~/composables/docentes/useDocentesDashboard";

const props = defineProps<{
    dashboard: DocentesDashboardContext;
}>();

const barComponentesItems = computed(() =>
    props.dashboard.porComponente.value.slice(0, 6).map((c) => ({
        id: c.id_componente,
        label: c.nome_componente,
        value: c.total_elegiveis,
        secondaryText: `${c.total_elegiveis} eleg. · ${c.total_alocados} aloc.`,
        tone: "accent" as const,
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
                PAINEL • DOCENTES
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ dashboard.resumo.value.total_docentes }} DOCENTE(S)
            </span>
        </div>

        <!-- PDF Lista de Docentes e Contatos -->
        <button
            type="button"
            class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
            :disabled="dashboard.loading.value"
            @click="dashboard.exportarPdf"
        >
            <Icon name="ph:file-pdf-bold" class="w-4 h-4" />
            <span>Exportar PDF (Contatos)</span>
        </button>
    </div>

    <!-- Bloco 2: Indicadores + Gráfico por Componente -->
    <section
        aria-label="Indicadores do corpo docente"
        class="ed-aside-box flex flex-col"
    >
        <template v-if="dashboard.loading.value">
            <div v-for="i in 3" :key="i" class="ed-kpi-cell p-5 flex flex-col gap-2">
                <div class="ed-skeleton h-3 w-28" />
                <div class="ed-skeleton h-8 w-20" />
            </div>
        </template>

        <template v-else>
            <!-- KPI 1: Docentes Ativos -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-1">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    CORPO DOCENTE ATIVO
                </span>
                <div class="flex items-baseline justify-between gap-2">
                    <span class="ed-kpi-number tabular-nums">
                        {{ dashboard.resumo.value.ativos }}
                    </span>
                    <span
                        class="text-xs tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ dashboard.resumo.value.aguardando_conta }} aguardando conta
                    </span>
                </div>
            </div>

            <!-- KPI 2: Seleção & Currículos (grid 3 col compacto) -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-2.5">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    RECRUTAMENTO DOCENTE
                </span>
                <div class="ed-mini-3grid">
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.editais_ativos }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            EDITAIS
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.inscricoes_aguardando }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            PENDENTES
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.propostas_nao_vistas }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            CURRÍCULOS
                        </span>
                    </div>
                </div>
            </div>

            <!-- KPI 3: Média Hora/Aula -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-1">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    MÉDIA HORA / AULA
                </span>
                <div class="flex items-baseline justify-between gap-2">
                    <span class="ed-kpi-number-md tabular-nums">
                        {{
                            dashboard.formatHoraAula(
                                dashboard.resumo.value.media_hora_aula_centavos,
                            )
                        }}
                    </span>
                    <span
                        class="text-xs tabular-nums"
                        style="color: var(--ed-success)"
                    >
                        {{ dashboard.resumo.value.com_conta }} com acesso
                    </span>
                </div>
            </div>

            <!-- Gráfico: Docentes por Componente -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="DOCENTES POR COMPONENTE"
                    :subtitle="`${dashboard.porComponente.value.length} COMP.`"
                    :items="barComponentesItems"
                    emptyText="Nenhum componente vinculado"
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

.ed-kpi-number-md {
    font-family: var(--ed-font-display);
    font-size: 26px;
    line-height: 32px;
    letter-spacing: -0.5px;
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
