<script setup lang="ts">
import { computed } from "vue";
import type { ProdutosDashboardContext } from "~/composables/produtos/useProdutosDashboard";

const props = defineProps<{
    dashboard: ProdutosDashboardContext;
}>();

const barProgramasItems = computed(() =>
    props.dashboard.porPrograma.value.map((p) => ({
        id: p.id_programa,
        label: p.programa_descricao,
        value: p.total_ofertas,
        secondaryText: `${p.total_ofertas} of. · ${p.total_produtos} prod.`,
        tone: (p.ofertas_ativas > 0 ? "accent" : "neutral") as
            | "accent"
            | "neutral",
    })),
);
</script>

<template>
    <!-- Bloco 1: Painel & Exportação PDF (somente segunda natureza) -->
    <div class="ed-aside-box p-6 flex flex-col gap-4">
        <div
            class="flex flex-wrap items-center justify-between gap-2 pb-2 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-secondary)"
            >
                PAINEL • PRODUTOS
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ dashboard.resumo.value.total_produtos }} PROD. ·
                {{ dashboard.resumo.value.total_ofertas }} OFERT.
            </span>
        </div>

        <button
            type="button"
            class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
            :disabled="dashboard.loading.value"
            @click="dashboard.exportarPdf()"
        >
            <Icon name="ph:file-pdf-bold" class="w-4 h-4" />
            <span>Exportar Catálogo PDF</span>
        </button>
    </div>

    <!-- Bloco 2: Indicadores Comerciais + Gráfico -->
    <section
        aria-label="Indicadores do catálogo de produtos e ofertas"
        class="ed-aside-box flex flex-col"
    >
        <!-- Skeleton -->
        <template v-if="dashboard.loading.value">
            <div
                v-for="i in 3"
                :key="i"
                class="ed-kpi-cell p-5 flex flex-col gap-2"
            >
                <div class="ed-skeleton h-3 w-28" />
                <div class="ed-skeleton h-8 w-24" />
                <div class="ed-skeleton h-2 w-full" />
            </div>
        </template>

        <template v-else>
            <!-- KPI 1: Estrutura Comercial (grid 3x1) -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-2.5">
                <div class="flex items-baseline justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        ESTRUTURA COMERCIAL
                    </span>
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-success)"
                    >
                        {{ dashboard.resumo.value.ofertas_ativas }} ativa(s)
                    </span>
                </div>

                <div class="ed-mini-3grid">
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.total_programas }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            PROGRAMAS
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.total_produtos }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            PRODUTOS
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.total_ofertas }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            OFERTAS
                        </span>
                    </div>
                </div>

                <div
                    class="flex flex-wrap items-center gap-x-2 gap-y-1 text-xs tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    <span>
                        {{ dashboard.resumo.value.produtos_ativos }} prod. ativo(s)
                    </span>
                    <span>·</span>
                    <span>
                        {{ dashboard.resumo.value.programas_pagos }} pago(s)
                    </span>
                    <span>·</span>
                    <span>
                        {{ dashboard.resumo.value.programas_gratuitos }} grat.
                    </span>
                </div>
            </div>

            <!-- KPI 2: Conversões / Vendas & Visibilidade -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-1.5">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    CONVERSÕES / VENDAS
                </span>

                <div class="flex flex-wrap items-baseline justify-between gap-2">
                    <span class="ed-kpi-number-md tabular-nums">
                        {{
                            dashboard.formatBrl(
                                dashboard.resumo.value.receita_centavos,
                            )
                        }}
                    </span>
                    <span
                        class="text-xs tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ dashboard.resumo.value.pedidos_concluidos }}
                        {{
                            dashboard.resumo.value.pedidos_concluidos === 1
                                ? "pedido concluído"
                                : "pedidos concluídos"
                        }}
                    </span>
                </div>

                <div
                    class="flex flex-wrap items-center gap-x-2 gap-y-1 text-xs tabular-nums mt-0.5"
                    style="color: var(--ed-on-surface-variant)"
                >
                    <span style="color: var(--ed-secondary)">
                        {{ dashboard.resumo.value.ofertas_publicas }} pública(s)
                    </span>
                    <span>·</span>
                    <span>
                        {{ dashboard.resumo.value.ofertas_ocultas }} oculta(s)
                    </span>
                    <template v-if="dashboard.resumo.value.ofertas_recorrentes > 0">
                        <span>·</span>
                        <span>
                            {{ dashboard.resumo.value.ofertas_recorrentes }} recorrente(s)
                        </span>
                    </template>
                </div>
            </div>

            <!-- Gráfico: Ofertas por Programa -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="OFERTAS POR PROGRAMA"
                    :subtitle="`${dashboard.porPrograma.value.length} PROG.`"
                    :items="barProgramasItems"
                    emptyText="Nenhuma oferta cadastrada por programa"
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
</style>
