<script setup lang="ts">
import { computed } from "vue";
import type { ProgramacaoDashboardContext } from "~/composables/programacao_atividades/useProgramacaoDashboard";
import type { useProgAtividadesCurriculo } from "~/composables/programacao_atividades/useProgAtividadesCurriculo";

const props = defineProps<{
    dashboard: ProgramacaoDashboardContext;
    activeTab: string;
    ctxCurriculo: ReturnType<typeof useProgAtividadesCurriculo>;
}>();

const barBlocosItems = computed(() =>
    props.dashboard.topBlocos.value.map((b) => ({
        id: b.id_bloco,
        label: b.titulo,
        value: b.total_conteudos,
        secondaryText: `${b.total_conteudos} item(ns)`,
        tone: "accent" as const,
    })),
);

const barEscoposItems = computed(() =>
    props.dashboard.porEscopoDist.value.map((e) => ({
        id: e.escopo,
        label: e.escopo,
        value: e.total,
        secondaryText: `${e.total} assoc.`,
        tone: "neutral" as const,
    })),
);

const programaAtivoNome = computed(
    () => props.ctxCurriculo.programaSelecionado.value?.descricao || null,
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
                PAINEL • ATIVIDADES
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ dashboard.resumo.value.total_conteudos }} CONTEÚDO(S)
            </span>
        </div>

        <button
            type="button"
            class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
            :disabled="dashboard.loading.value"
            @click="dashboard.exportarPdf(programaAtivoNome)"
        >
            <Icon name="ph:file-pdf-bold" class="w-4 h-4" />
            <span>Exportar Relatório PDF</span>
        </button>
    </div>

    <!-- Bloco 2: Indicadores & Gráficos -->
    <section
        aria-label="Indicadores da programação de atividades"
        class="ed-aside-box flex flex-col"
    >
        <template v-if="dashboard.loading.value">
            <div
                v-for="i in 3"
                :key="i"
                class="ed-kpi-cell p-5 flex flex-col gap-2"
            >
                <div class="ed-skeleton h-3 w-28" />
                <div class="ed-skeleton h-8 w-20" />
            </div>
        </template>

        <template v-else>
            <!-- KPI 1: Repositório de Conteúdos + Breakdown por tipo -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-2.5">
                <div class="flex items-baseline justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        REPOSITÓRIO POR TIPO
                    </span>
                    <span
                        class="text-xs font-medium tabular-nums"
                        style="color: var(--ed-secondary)"
                    >
                        {{ dashboard.resumo.value.total_blocos }} bloco(s)
                    </span>
                </div>

                <div class="ed-mini-3grid">
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.materiais }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            MATERIAIS
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.atividades }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            ATIVIDADES
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ dashboard.resumo.value.avaliacoes }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            QUEST.
                        </span>
                    </div>
                </div>
            </div>

            <!-- KPI 2: Blueprint & Currículo Operacional -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-1">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    DISTRIBUIÇÃO & CURRÍCULO
                </span>
                <div class="flex items-baseline justify-between gap-2">
                    <span class="ed-kpi-number-md tabular-nums">
                        {{ dashboard.resumo.value.total_distribuicoes }}
                    </span>
                    <span
                        class="text-xs tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        blueprint ·
                        {{ dashboard.resumo.value.regras_operacionais }} regra(s)
                    </span>
                </div>
                <span
                    v-if="dashboard.resumo.value.regras_operacionais > 0"
                    class="text-xs tabular-nums"
                    style="color: var(--ed-success)"
                >
                    {{ dashboard.resumo.value.regras_visiveis }} visível(is) ·
                    {{ dashboard.resumo.value.regras_ocultas }} oculta(s)
                    <template v-if="dashboard.resumo.value.regras_destaque > 0">
                        · {{ dashboard.resumo.value.regras_destaque }} destaque(s)
                    </template>
                </span>
            </div>

            <!-- Gráfico 1: Top Blocos ou Distribuição por Escopo -->
            <div v-if="barBlocosItems.length > 0" class="ed-kpi-cell p-5">
                <EdBarChart
                    title="CONTEÚDOS POR BLOCO"
                    :subtitle="`${dashboard.resumo.value.total_blocos} BLOCO(S)`"
                    :items="barBlocosItems"
                    emptyText="Nenhum bloco organizado"
                />
            </div>

            <div v-if="barEscoposItems.length > 0" class="ed-kpi-cell p-5">
                <EdBarChart
                    title="DISTRIBUIÇÃO POR NÍVEL"
                    :subtitle="`${dashboard.resumo.value.total_distribuicoes} VÍNCULO(S)`"
                    :items="barEscoposItems"
                    emptyText="Nenhuma distribuição registrada"
                />
            </div>
        </template>
    </section>

    <!-- Bloco 3: Guia & Resumo Informativo (somente segunda natureza) -->
    <section
        aria-label="Instruções e resumo"
        class="ed-aside-box p-5 flex flex-col gap-3"
    >
        <template v-if="activeTab !== 'curriculo'">
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                GUIA DO MÓDULO
            </span>
            <ul class="ed-guide-list">
                <li>
                    <strong>Repositório:</strong> cadastre materiais,
                    atividades, questionários e blocos.
                </li>
                <li>
                    <strong>Distribuição:</strong> vincule conteúdos ao blueprint
                    (Áreas, Cursos, Módulos e Componentes).
                </li>
                <li>
                    <strong>Currículo:</strong> ajuste visibilidade, destaques e
                    prazos por programa.
                </li>
            </ul>
        </template>

        <template v-else-if="!ctxCurriculo.programaSelecionado.value">
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                CURRÍCULO DO PROGRAMA
            </span>
            <p class="text-xs leading-relaxed" style="color: var(--ed-on-surface-variant)">
                Selecione um programa no workspace principal para consultar os
                escopos e a cobertura operacional.
            </p>
        </template>

        <template v-else>
            <div
                class="flex items-center justify-between gap-2 pb-2 border-b"
                style="border-color: var(--ed-outline-variant)"
            >
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    ESCOPOS DO PROGRAMA
                </span>
                <span
                    v-if="ctxCurriculo.selectedScopeKey.value"
                    class="ed-label-sm uppercase tabular-nums"
                    style="color: var(--ed-secondary)"
                >
                    {{ ctxCurriculo.resumoCurriculo.value.repositorio.associados }}/{{
                        ctxCurriculo.resumoCurriculo.value.repositorio.total
                    }}
                </span>
            </div>

            <div class="flex flex-col gap-1.5">
                <button
                    v-if="ctxCurriculo.resumoCurriculo.value.escopos.componentes"
                    type="button"
                    class="ed-scope-info-btn"
                    @click="ctxCurriculo.irParaPasta('componentes')"
                >
                    <Icon
                        name="ph:folder-bold"
                        class="w-3.5 h-3.5 shrink-0"
                        style="color: var(--ed-secondary)"
                    />
                    <span>Componentes</span>
                    <span class="ed-scope-count tabular-nums">
                        {{ ctxCurriculo.resumoCurriculo.value.escopos.componentes }}
                    </span>
                </button>
                <button
                    v-if="ctxCurriculo.resumoCurriculo.value.escopos.modulos"
                    type="button"
                    class="ed-scope-info-btn"
                    @click="ctxCurriculo.irParaPasta('modulos')"
                >
                    <Icon
                        name="ph:squares-four-bold"
                        class="w-3.5 h-3.5 shrink-0"
                        style="color: var(--ed-secondary)"
                    />
                    <span>Módulos / Ciclos</span>
                    <span class="ed-scope-count tabular-nums">
                        {{ ctxCurriculo.resumoCurriculo.value.escopos.modulos }}
                    </span>
                </button>
                <button
                    v-if="ctxCurriculo.resumoCurriculo.value.escopos.aulas"
                    type="button"
                    class="ed-scope-info-btn"
                    @click="ctxCurriculo.irParaPasta('modulos')"
                >
                    <Icon
                        name="ph:calendar-blank-bold"
                        class="w-3.5 h-3.5 shrink-0"
                        style="color: var(--ed-secondary)"
                    />
                    <span>Aulas</span>
                    <span class="ed-scope-count tabular-nums">
                        {{ ctxCurriculo.resumoCurriculo.value.escopos.aulas }}
                    </span>
                </button>
            </div>

            <div
                class="pt-2 border-t"
                style="border-color: var(--ed-outline-variant)"
            >
                <span
                    class="ed-label-sm uppercase block mb-1.5"
                    style="color: var(--ed-on-surface-variant)"
                >
                    COMO USAR
                </span>
                <ul class="ed-guide-list">
                    <li><strong>Checkbox:</strong> associa ao escopo ativo.</li>
                    <li><strong>Switch:</strong> alterna Visível / Oculto para o aluno.</li>
                    <li><strong>Engrenagem:</strong> configura prazos, duração e tentativas.</li>
                    <li>Itens de distribuição entram visíveis por herança.</li>
                </ul>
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

.ed-kpi-number-md {
    font-family: var(--ed-font-display);
    font-size: 1.75rem;
    font-weight: 800;
    letter-spacing: -0.02em;
    line-height: 1;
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
    padding: 8px 6px;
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
    font-size: 1.125rem;
    font-weight: 800;
    line-height: 1.1;
    color: var(--ed-on-surface);
}

.ed-mini-3lbl {
    font-size: 9px;
    color: var(--ed-on-surface-variant);
    text-align: center;
}

.ed-guide-list {
    list-style: none;
    padding: 0;
    margin: 0;
    display: flex;
    flex-direction: column;
    gap: 6px;
    font-size: 0.75rem;
    line-height: 1.45;
    color: var(--ed-on-surface-variant);
}

.ed-guide-list strong {
    color: var(--ed-on-surface);
    font-weight: 600;
}

.ed-scope-info-btn {
    display: flex;
    align-items: center;
    gap: 8px;
    width: 100%;
    padding: 7px 10px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
    font-size: 0.75rem;
    font-weight: 600;
    text-align: left;
    transition: border-color 0.15s ease, background-color 0.15s ease;
}

.ed-scope-info-btn:hover {
    border-color: var(--ed-secondary);
    background-color: var(--ed-surface-container);
}

.ed-scope-count {
    margin-left: auto;
    font-family: var(--ed-font-mono);
    font-size: 0.6875rem;
    padding: 1px 6px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface-variant);
}
</style>
