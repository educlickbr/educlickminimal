<script setup lang="ts">
import { computed } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";
import type { useDocenteEntregas } from "~/composables/programacao_atividades/useDocenteEntregas";
import type { EdBarChartItem } from "~/components/global/EdBarChart.vue";

const props = defineProps<{
    ctx: ReturnType<typeof useDocenteEntregas>;
}>();

const store = useAppStore();

const totalEntregas = computed(
    () =>
        props.ctx.resumo.value.corrigidas + props.ctx.resumo.value.pendentes,
);

const pctCorrigido = computed(() => {
    if (totalEntregas.value === 0) return 0;
    return Math.round(
        (props.ctx.resumo.value.corrigidas / totalEntregas.value) * 100,
    );
});

const topConteudos = computed(() =>
    [...props.ctx.conteudos.value]
        .sort(
            (a, b) =>
                b.qtd_pendentes - a.qtd_pendentes ||
                b.qtd_total - a.qtd_total,
        )
        .slice(0, 6),
);

const barPendenciasItems = computed<EdBarChartItem[]>(() =>
    topConteudos.value.map((c) => ({
        id: c.id_conteudo,
        label: c.titulo,
        value: c.qtd_pendentes,
        secondaryText: `${c.qtd_pendentes}/${c.qtd_total} pend.`,
        tone: c.qtd_pendentes > 0 ? "warning" : "success",
    })),
);

function exportarPdf() {
    const brandColor = store.branding?.cor_principal || "#4E45D5";
    const conteudos = props.ctx.conteudos.value;
    const {
        conteudos: totalConteudos,
        pendentes,
        corrigidas,
    } = props.ctx.resumo.value;
    const totalSubmissoes = pendentes + corrigidas;
    const maxPendentes = Math.max(
        ...conteudos.map((c) => c.qtd_pendentes),
        1,
    );

    printEditorialReport({
        eyebrow: "PORTAL DOCENTE • ATIVIDADES E ENTREGAS",
        title: "Resumo de Entregas e Correções",
        entityName:
            store.entidade_ativa?.nome ||
            store.entidade_ativa?.nome_entidade ||
            "EduClick",
        brandColor,
        kpis: [
            {
                label: "Conteúdos",
                value: totalConteudos,
                hint: `${conteudos.filter((c) => c.qtd_pendentes > 0).length} com pendências`,
            },
            {
                label: "Pendentes",
                value: pendentes,
                hint: `de ${totalSubmissoes} entrega(s)`,
            },
            {
                label: "Corrigidas",
                value: corrigidas,
                hint: `${pctCorrigido.value}% concluído`,
            },
            {
                label: "Progresso",
                value: `${pctCorrigido.value}%`,
                hint:
                    totalSubmissoes === 0
                        ? "Sem entregas"
                        : `${corrigidas} de ${totalSubmissoes}`,
            },
        ],
        bars: [
            {
                title: "Pendências por Conteúdo",
                items: topConteudos.value.map((c) => ({
                    label: c.titulo,
                    value: c.qtd_pendentes,
                    detail: `${c.qtd_pendentes} pend. · ${c.qtd_total} total`,
                    percentage: Math.round(
                        (c.qtd_pendentes / maxPendentes) * 100,
                    ),
                })),
            },
        ],
        tables: [
            {
                title: "Relação de Conteúdos com Entregas",
                columns: [
                    { label: "Conteúdo" },
                    { label: "Tipo", align: "center" },
                    { label: "Acesso", align: "center" },
                    { label: "Pendentes", align: "right", mono: true },
                    { label: "Corrigidas", align: "right", mono: true },
                    { label: "Total", align: "right", mono: true },
                ],
                rows: conteudos.map((c) => [
                    c.titulo,
                    c.tipo === "avaliacao" ? "Avaliação" : "Atividade",
                    c.eh_meu ? "Corrigível" : "Somente leitura",
                    c.qtd_pendentes,
                    c.qtd_corrigidas,
                    c.qtd_total,
                ]),
                emptyText: "Nenhum conteúdo registrado até o momento.",
            },
        ],
    });
}

const guideSteps = [
    {
        code: "01 / CONTEÚDOS",
        text: "Atividades e avaliações com entregas registradas; conteúdos com pendências aparecem primeiro.",
    },
    {
        code: "02 / ALUNOS E GABARITO",
        text: "Clique em um conteúdo para listar os alunos e abrir a entrega (com gabarito em avaliações).",
    },
    {
        code: "03 / CORREÇÃO E LEITURA",
        text: "Atribua nota e comentário nos conteúdos criados por você. Conteúdos de outros docentes permanecem em modo somente leitura.",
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
                PAINEL • ENTREGAS
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ ctx.resumo.value.pendentes }} PEND.
            </span>
        </div>

        <button
            type="button"
            class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
            :disabled="ctx.loadingConteudos.value"
            @click="exportarPdf()"
        >
            <Icon name="ph:file-pdf-bold" class="w-4 h-4" />
            <span>Exportar Resumo PDF</span>
        </button>
    </div>

    <!-- Bloco 2: Indicadores + Progresso + Gráfico -->
    <section
        aria-label="Indicadores de entregas e correções"
        class="ed-aside-box flex flex-col"
    >
        <template v-if="ctx.loadingConteudos.value">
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
            <div class="ed-kpi-cell p-5 flex flex-col gap-2.5">
                <div class="flex items-baseline justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        RESUMO DE ENTREGAS
                    </span>
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        :style="{
                            color:
                                pctCorrigido === 100 && totalEntregas > 0
                                    ? 'var(--ed-success)'
                                    : 'var(--ed-on-surface-variant)',
                        }"
                    >
                        {{ pctCorrigido }}% corrigido
                    </span>
                </div>

                <div class="ed-mini-3grid">
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ ctx.resumo.value.conteudos }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            CONTEÚDOS
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ ctx.resumo.value.pendentes }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            PENDENTES
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ ctx.resumo.value.corrigidas }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            CORRIGIDAS
                        </span>
                    </div>
                </div>

                <div class="flex flex-col gap-1.5 pt-1">
                    <div class="ed-progress-track">
                        <div
                            class="ed-progress-fill"
                            :style="{ width: `${pctCorrigido}%` }"
                        />
                    </div>
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ pctCorrigido }}% das entregas corrigidas
                    </span>
                </div>
            </div>

            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="PENDÊNCIAS POR CONTEÚDO"
                    :subtitle="`${ctx.conteudos.value.length} CONT.`"
                    :items="barPendenciasItems"
                    emptyText="Sem entregas registradas"
                />
            </div>
        </template>
    </section>

    <!-- Bloco 3: Guia Editorial -->
    <section
        aria-label="Guia de funcionamento das entregas"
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
                GUIA EDITORIAL
            </span>
            <h3
                class="ed-font-headline text-base"
                style="color: var(--ed-on-surface)"
            >
                Como funciona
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

.ed-progress-track {
    width: 100%;
    height: 6px;
    border-radius: 2px;
    background-color: var(--ed-surface-container);
    overflow: hidden;
}

.ed-progress-fill {
    height: 100%;
    border-radius: 2px;
    background-color: var(--ed-secondary);
    transition: width 240ms cubic-bezier(0.2, 0, 0, 1);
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
