<script setup lang="ts">
import { computed } from "vue";
import { useAppStore } from "~~/stores/app";
import { printEditorialReport } from "~/utils/editorialPdf";
import type { useMinhasAtividades } from "~/composables/programacao_atividades/useMinhasAtividades";
import type { EdBarChartItem } from "~/components/global/EdBarChart.vue";

const props = defineProps<{
    ctx: ReturnType<typeof useMinhasAtividades>;
}>();

const store = useAppStore();

const totalConteudos = computed(() => {
    const t = props.ctx.resumo.value.por_tipo;
    return t.material + t.atividade + t.avaliacao;
});

const pctConcluido = computed(() => {
    if (totalConteudos.value === 0) return 0;
    return Math.round(
        (props.ctx.resumo.value.por_status.concluidos / totalConteudos.value) *
            100,
    );
});

const barTipoItems = computed<EdBarChartItem[]>(() => {
    const t = props.ctx.resumo.value.por_tipo;
    return [
        {
            id: "material",
            label: "Materiais",
            value: t.material,
            secondaryText: `${t.material} item(ns)`,
            tone: "accent",
        },
        {
            id: "atividade",
            label: "Atividades",
            value: t.atividade,
            secondaryText: `${t.atividade} item(ns)`,
            tone: "success",
        },
        {
            id: "avaliacao",
            label: "Avaliações",
            value: t.avaliacao,
            secondaryText: `${t.avaliacao} item(ns)`,
            tone: "warning",
        },
    ];
});

const totalCiclos = computed(() =>
    props.ctx.programas.value.reduce(
        (acc, p) => acc + Number(p.qtd_ciclos || 0),
        0,
    ),
);

function tipoTexto(tipo: string): string {
    if (tipo === "avaliacao") return "Avaliação";
    if (tipo === "atividade") return "Atividade";
    return "Material";
}

function statusItemTexto(item: any): string {
    if (item.concluido) return "Concluído";
    if (item.status_visibilidade === "agendado") return "Agendado";
    if (item.status_visibilidade === "prazo_encerrado") return "Encerrado";
    if (item.atividade_status === "rascunho") return "Rascunho";
    return "Pendente";
}

function selecionarEscopoSidebar(chave: string) {
    props.ctx.visaoCentral.value = "menu";
    props.ctx.irParaEscopo(chave);
}

function exportarPdf() {
    const prog = props.ctx.programaSelecionado.value;
    if (!prog) return;
    const brandColor = store.branding?.cor_principal || "#4E45D5";
    const { por_tipo, por_status } = props.ctx.resumo.value;
    const maxTipo = Math.max(
        por_tipo.material,
        por_tipo.atividade,
        por_tipo.avaliacao,
        1,
    );

    const rows: Array<Array<string | number>> = [];
    for (const sec of props.ctx.secoesLista.value) {
        for (const item of sec.itens) {
            const nota = item.atividade_nota ?? item.avaliacao_nota;
            rows.push([
                sec.nome,
                item.titulo || "—",
                tipoTexto(item.tipo),
                statusItemTexto(item),
                nota !== null && nota !== undefined ? String(nota) : "—",
            ]);
        }
    }

    printEditorialReport({
        eyebrow: "PORTAL DO ESTUDANTE • MINHAS ATIVIDADES",
        title: `Progresso — ${prog.descricao}`,
        entityName:
            store.entidade_ativa?.nome ||
            store.entidade_ativa?.nome_entidade ||
            "EduClick",
        brandColor,
        kpis: [
            {
                label: "Progresso Geral",
                value: `${pctConcluido.value}%`,
                hint: `${por_status.concluidos} de ${totalConteudos.value} concluído(s)`,
            },
            {
                label: "Pendentes",
                value: por_status.pendentes,
                hint: `${por_status.rascunhos} rascunho(s)`,
            },
            {
                label: "Prazo ≤ 7 dias",
                value: por_status.prazos,
                hint: `${por_status.encerrados} encerrado(s)`,
            },
        ],
        bars: [
            {
                title: "Conteúdos por Tipo",
                items: barTipoItems.value.map((b) => ({
                    label: b.label,
                    value: b.value,
                    detail: `${b.value} item(ns)`,
                    percentage: Math.round((b.value / maxTipo) * 100),
                })),
            },
        ],
        tables: [
            {
                title: "Relação de Conteúdos do Curso",
                columns: [
                    { label: "Seção" },
                    { label: "Conteúdo" },
                    { label: "Tipo" },
                    { label: "Status", align: "center" },
                    { label: "Nota", align: "right", mono: true },
                ],
                rows,
                emptyText: "Nenhum conteúdo disponível neste filtro.",
            },
        ],
    });
}

const guideSteps = [
    {
        code: "01 / MATERIAL",
        text: "Abra o arquivo ou link para marcar automaticamente o item como concluído.",
    },
    {
        code: "02 / ATIVIDADE",
        text: "Escreva sua resposta, anexe arquivos e clique em Entregar (ou salve rascunho antes).",
    },
    {
        code: "03 / AVALIAÇÃO",
        text: "Inicie a tentativa, acompanhe o cronômetro e clique em Finalizar e entregar.",
    },
    {
        code: "04 / PRAZOS",
        text: "Conteúdos fora da janela de disponibilidade ficam bloqueados com indicação do prazo.",
    },
];
</script>

<template>
    <!-- Sem programa selecionado -->
    <template v-if="!ctx.programaSelecionado.value">
        <section
            aria-label="Resumo do ambiente de estudos"
            class="ed-aside-box p-5 sm:p-6 flex flex-col gap-4"
        >
            <div
                class="flex flex-wrap items-center justify-between gap-2 pb-2 border-b"
                style="border-color: var(--ed-outline-variant)"
            >
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-secondary)"
                >
                    PAINEL • ESTUDOS
                </span>
                <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                    {{ ctx.programas.value.length }} CURS.
                </span>
            </div>

            <div class="flex flex-col gap-1">
                <h2
                    class="ed-font-headline text-base"
                    style="color: var(--ed-on-surface)"
                >
                    Minhas Atividades
                </h2>
                <p
                    class="text-xs leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Entre em um curso para acompanhar o progresso das suas
                    aulas, prazos, atividades e avaliações.
                </p>
            </div>

            <div class="ed-mini-2grid">
                <div class="ed-mini-2cell">
                    <span class="ed-mini-num tabular-nums">
                        {{ ctx.programas.value.length }}
                    </span>
                    <span class="ed-label-sm uppercase ed-mini-lbl">
                        CURSOS
                    </span>
                </div>
                <div class="ed-mini-2cell">
                    <span class="ed-mini-num tabular-nums">
                        {{ totalCiclos }}
                    </span>
                    <span class="ed-label-sm uppercase ed-mini-lbl">
                        CICLOS
                    </span>
                </div>
            </div>
        </section>

        <section
            aria-label="Como usar o ambiente de aprendizagem"
            class="ed-aside-box p-5 sm:p-6 flex flex-col gap-3"
        >
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-secondary)"
            >
                GUIA RÁPIDO
            </span>
            <ol class="flex flex-col gap-2">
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

    <!-- Contexto do curso selecionado -->
    <template v-else>
        <!-- Bloco 1: Painel & Exportação PDF -->
        <div class="ed-aside-box p-5 sm:p-6 flex flex-col gap-4">
            <div
                class="flex flex-wrap items-center justify-between gap-2 pb-2 border-b"
                style="border-color: var(--ed-outline-variant)"
            >
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-secondary)"
                >
                    PAINEL • PROGRESSO
                </span>
                <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                    {{ pctConcluido }}% CONCL.
                </span>
            </div>

            <button
                type="button"
                class="ed-btn-primary w-full inline-flex items-center justify-center gap-2 px-4 py-2.5"
                :disabled="ctx.loadingEstrutura.value"
                @click="exportarPdf()"
            >
                <Icon name="ph:file-pdf-bold" class="w-4 h-4" />
                <span>Exportar Progresso PDF</span>
            </button>
        </div>

        <!-- Bloco 2: Indicadores + Progresso + Gráficos -->
        <section
            aria-label="Indicadores de progresso do curso"
            class="ed-aside-box flex flex-col"
        >
            <!-- KPI 1: Status (grid 3x1) + Barra de Progresso -->
            <div class="ed-kpi-cell p-5 flex flex-col gap-3">
                <div class="flex items-baseline justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        ANDAMENTO DO CURSO
                    </span>
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-secondary)"
                    >
                        {{ totalConteudos }} ITENS
                    </span>
                </div>

                <div class="ed-mini-3grid">
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ ctx.resumo.value.por_status.concluidos }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            CONCL.
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ ctx.resumo.value.por_status.pendentes }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            PEND.
                        </span>
                    </div>
                    <div class="ed-mini-3cell">
                        <span class="ed-mini-3num tabular-nums">
                            {{ ctx.resumo.value.por_status.prazos }}
                        </span>
                        <span class="ed-label-sm uppercase ed-mini-3lbl">
                            ≤ 7D
                        </span>
                    </div>
                </div>

                <!-- Barra de progresso -->
                <div class="flex flex-col gap-1.5">
                    <div class="ed-progress-track">
                        <div
                            class="ed-progress-fill"
                            :style="{ width: `${pctConcluido}%` }"
                        />
                    </div>
                    <div
                        class="flex flex-wrap items-center justify-between gap-2 text-xs tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        <span>{{ pctConcluido }}% concluído</span>
                        <span v-if="ctx.resumo.value.por_status.rascunhos > 0">
                            {{ ctx.resumo.value.por_status.rascunhos }}
                            rascunho(s)
                        </span>
                    </div>
                </div>

                <div
                    v-if="
                        ctx.resumo.value.por_status.agendados ||
                        ctx.resumo.value.por_status.encerrados
                    "
                    class="flex flex-wrap items-center gap-x-3 gap-y-1 text-xs pt-2 border-t tabular-nums"
                    style="
                        border-color: var(--ed-outline-variant);
                        color: var(--ed-on-surface-variant);
                    "
                >
                    <span v-if="ctx.resumo.value.por_status.agendados">
                        {{ ctx.resumo.value.por_status.agendados }} agendado(s)
                    </span>
                    <span v-if="ctx.resumo.value.por_status.encerrados">
                        {{ ctx.resumo.value.por_status.encerrados }} encerrado(s)
                    </span>
                </div>
            </div>

            <!-- Gráfico: Conteúdos por Tipo -->
            <div class="ed-kpi-cell p-5">
                <EdBarChart
                    title="CONTEÚDOS POR TIPO"
                    :subtitle="`${totalConteudos} TOTAL`"
                    :items="barTipoItems"
                    emptyText="Sem conteúdos carregados"
                />
            </div>

            <!-- Índice Analítico por Escopo -->
            <div
                v-if="ctx.resumo.value.por_escopo.length > 0"
                class="ed-kpi-cell p-5 flex flex-col gap-2.5"
            >
                <div class="flex items-baseline justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        POR ESCOPO
                    </span>
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ ctx.resumo.value.por_escopo.length }}
                    </span>
                </div>
                <div class="flex flex-col gap-1">
                    <button
                        v-for="e in ctx.resumo.value.por_escopo"
                        :key="e.chave"
                        type="button"
                        class="ed-escopo-row"
                        @click="selecionarEscopoSidebar(e.chave)"
                    >
                        <span class="truncate text-xs font-medium">
                            {{ e.nome }}
                        </span>
                        <span class="ed-escopo-count ed-label-sm tabular-nums">
                            {{ e.total }}
                        </span>
                    </button>
                </div>
            </div>
        </section>

        <!-- Bloco 3: Guia Editorial — Como funciona -->
        <section
            aria-label="Como funcionam as atividades"
            class="ed-aside-box p-5 sm:p-6 flex flex-col gap-3"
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

            <ol class="flex flex-col gap-2">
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

.ed-mini-2grid,
.ed-mini-3grid {
    display: grid;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    overflow: hidden;
    background-color: var(--ed-surface-low);
}

.ed-mini-2grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
}

.ed-mini-3grid {
    grid-template-columns: repeat(3, minmax(0, 1fr));
}

.ed-mini-2cell,
.ed-mini-3cell {
    padding: 10px 6px;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 2px;
    border-right: 1px solid var(--ed-outline-variant);
}

.ed-mini-2cell:last-child,
.ed-mini-3cell:last-child {
    border-right: none;
}

.ed-mini-num,
.ed-mini-3num {
    font-family: var(--ed-font-display);
    font-size: 20px;
    line-height: 24px;
    font-weight: 700;
    color: var(--ed-on-surface);
}

.ed-mini-lbl,
.ed-mini-3lbl {
    font-size: 9px;
    line-height: 12px;
    color: var(--ed-on-surface-variant);
}

.ed-progress-track {
    height: 6px;
    border-radius: 2px;
    background-color: var(--ed-surface-container);
    overflow: hidden;
}

.ed-progress-fill {
    height: 100%;
    border-radius: 2px;
    background-color: var(--ed-secondary);
    transition: width 260ms ease-out;
}

.ed-escopo-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    width: 100%;
    padding: 6px 8px;
    border-radius: 4px;
    border: 1px solid transparent;
    background: transparent;
    color: var(--ed-on-surface);
    cursor: pointer;
    text-align: left;
    transition:
        background-color 120ms ease-out,
        border-color 120ms ease-out;
}

.ed-escopo-row:hover {
    background-color: var(--ed-surface-low);
    border-color: var(--ed-outline-variant);
}

.ed-escopo-count {
    padding: 1px 6px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
    flex-shrink: 0;
}

.ed-guide-step {
    padding: 9px 11px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    display: flex;
    flex-direction: column;
    gap: 3px;
}
</style>
