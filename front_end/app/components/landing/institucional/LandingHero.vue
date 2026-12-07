<script setup lang="ts">
import { computed, ref } from "vue";

const activePreview = ref<"nucleo" | "jornada" | "operacao">("nucleo");

const previewTabs = [
    { key: "nucleo" as const, code: "01", label: "Núcleo" },
    { key: "jornada" as const, code: "02", label: "Jornada" },
    { key: "operacao" as const, code: "03", label: "Operação" },
];

const previewData = computed(() => {
    switch (activePreview.value) {
        case "jornada":
            return {
                eyebrow: "FLUXO PONTA A PONTA",
                title: "Da inscrição à aula sem retrabalho",
                metricLabel: "Etapas integradas",
                metricValue: "4/4",
                rows: [
                    {
                        code: "01",
                        name: "Processo Seletivo Digital",
                        detail: "Documentos e avaliação centralizados",
                        badge: "ATIVO",
                    },
                    {
                        code: "02",
                        name: "Matrícula & Cobrança",
                        detail: "Contratos, turmas e pagamentos",
                        badge: "CONECTADO",
                    },
                    {
                        code: "03",
                        name: "LMS do Aluno",
                        detail: "Materiais, entregas e provas",
                        badge: "EM USO",
                    },
                ],
            };
        case "operacao":
            return {
                eyebrow: "ROTINA ACADÊMICA",
                title: "Calendário, salas e diário em sincronia",
                metricLabel: "Conflitos de sala",
                metricValue: "0",
                rows: [
                    {
                        code: "A",
                        name: "Diário de Classe",
                        detail: "Atestados processam abonos direto",
                        badge: "AUTO",
                    },
                    {
                        code: "B",
                        name: "Grade de Salas",
                        detail: "Reservas sem choque de horários",
                        badge: "TEMPO REAL",
                    },
                    {
                        code: "C",
                        name: "Escala Docente",
                        detail: "Atribuição por componente e ciclo",
                        badge: "ORGANIZADO",
                    },
                ],
            };
        default:
            return {
                eyebrow: "ARQUITETURA MODULAR",
                title: "Planejamento único, múltiplas turmas",
                metricLabel: "Duplicação manual",
                metricValue: "0%",
                rows: [
                    {
                        code: "01",
                        name: "Repositório Central",
                        detail: "Componentes, módulos e matrizes",
                        badge: "ÚNICO",
                    },
                    {
                        code: "02",
                        name: "Distribuição por Turma",
                        detail: "Reflexo automático sem copiar conteúdo",
                        badge: "SINCRONIZADO",
                    },
                    {
                        code: "03",
                        name: "Personalização da Escola",
                        detail: "Regras próprias sem planilhas paralelas",
                        badge: "ADAPTÁVEL",
                    },
                ],
            };
    }
});

function scrollTo(id: string, focusInput = false) {
    const el = document.getElementById(id);
    if (!el) return;
    el.scrollIntoView({ behavior: "smooth" });
    if (focusInput) {
        setTimeout(() => {
            document.getElementById("personName")?.focus();
        }, 450);
    }
}
</script>

<template>
    <section class="ed-hero-section relative px-4 sm:px-8 py-14 sm:py-20 lg:py-24 overflow-hidden">
        <!-- Grade arquitetônica sutil -->
        <div class="ed-hero-grid-bg" aria-hidden="true" />

        <div
            class="max-w-7xl mx-auto grid grid-cols-1 lg:grid-cols-12 gap-10 lg:gap-12 items-center relative z-10"
        >
            <!-- Coluna Editorial Esquerda -->
            <div class="lg:col-span-7 flex flex-col items-start gap-6">
                <div class="ed-hero-eyebrow">
                    <span class="ed-hero-dot" aria-hidden="true" />
                    <span class="ed-label-sm uppercase">
                        GESTÃO EDUCACIONAL · ARQUITETURA MODULAR
                    </span>
                </div>

                <h1
                    class="ed-font-headline text-3xl sm:text-5xl lg:text-[54px] leading-[1.06] tracking-tight"
                    style="color: var(--ed-on-surface)"
                >
                    O sistema de gestão educacional que se
                    <span style="color: var(--ed-secondary)">
                        adapta à sua escola
                    </span>
                    . Não o contrário.
                </h1>

                <div class="ed-hero-callout">
                    <p
                        class="text-sm sm:text-base leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Chega de pagar por softwares engessados e ainda depender
                        de planilhas. O Educlick entrega um núcleo acadêmico
                        completo com a flexibilidade de um sistema feito para a
                        realidade da sua instituição — e não para uma média do
                        mercado.
                    </p>
                </div>

                <div class="flex flex-wrap items-center gap-3 pt-1 w-full sm:w-auto">
                    <button
                        type="button"
                        class="ed-btn-primary inline-flex items-center justify-center gap-2 px-6 py-3 text-xs sm:text-sm uppercase ed-label-md w-full sm:w-auto"
                        @click="scrollTo('contato', true)"
                    >
                        <span>Agende uma demonstração</span>
                        <Icon name="ph:arrow-right-bold" class="w-4 h-4" />
                    </button>

                    <button
                        type="button"
                        class="ed-btn-secondary inline-flex items-center justify-center gap-2 px-5 py-3 text-xs sm:text-sm uppercase ed-label-md w-full sm:w-auto"
                        @click="scrollTo('core')"
                    >
                        <span>Como funciona</span>
                    </button>
                </div>

                <div
                    class="flex flex-wrap items-center gap-x-6 gap-y-2 pt-2 text-xs"
                    style="color: var(--ed-on-surface-variant)"
                >
                    <span class="inline-flex items-center gap-1.5">
                        <Icon
                            name="ph:check-bold"
                            class="w-3.5 h-3.5"
                            style="color: var(--ed-secondary)"
                        />
                        Base acadêmica pronta
                    </span>
                    <span class="inline-flex items-center gap-1.5">
                        <Icon
                            name="ph:check-bold"
                            class="w-3.5 h-3.5"
                            style="color: var(--ed-secondary)"
                        />
                        Adaptado à sua operação
                    </span>
                    <span class="inline-flex items-center gap-1.5">
                        <Icon
                            name="ph:check-bold"
                            class="w-3.5 h-3.5"
                            style="color: var(--ed-secondary)"
                        />
                        Sem contrato de longo prazo
                    </span>
                </div>
            </div>

            <!-- Coluna Direita: Preview Interativo do Sistema -->
            <div class="lg:col-span-5">
                <div class="ed-preview-frame">
                    <div class="ed-preview-head">
                        <div class="flex items-center gap-2 min-w-0">
                            <span class="ed-preview-mark">E</span>
                            <span
                                class="ed-label-sm uppercase truncate"
                                style="color: var(--ed-on-surface)"
                            >
                                EDUCLICK · PAINEL
                            </span>
                        </div>
                        <span
                            class="ed-label-sm uppercase tabular-nums"
                            style="color: var(--ed-secondary)"
                        >
                            MODULAR
                        </span>
                    </div>

                    <!-- Abas interativas do preview -->
                    <div
                        class="ed-preview-tabs"
                        role="tablist"
                        aria-label="Visualização da plataforma"
                    >
                        <button
                            v-for="tab in previewTabs"
                            :key="tab.key"
                            type="button"
                            role="tab"
                            :aria-selected="activePreview === tab.key"
                            class="ed-preview-tab ed-label-sm uppercase"
                            :class="{
                                'ed-preview-tab--on': activePreview === tab.key,
                            }"
                            @click="activePreview = tab.key"
                        >
                            <span>{{ tab.code }}</span>
                            <span>{{ tab.label }}</span>
                        </button>
                    </div>

                    <!-- Conteúdo do preview -->
                    <div class="p-4 sm:p-5 flex flex-col gap-4">
                        <div
                            class="flex items-start justify-between gap-3 pb-3 border-b"
                            style="border-color: var(--ed-outline-variant)"
                        >
                            <div class="min-w-0">
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-secondary)"
                                >
                                    {{ previewData.eyebrow }}
                                </span>
                                <h2
                                    class="ed-font-headline text-base mt-0.5"
                                    style="color: var(--ed-on-surface)"
                                >
                                    {{ previewData.title }}
                                </h2>
                            </div>
                            <div class="ed-metric-box shrink-0">
                                <span
                                    class="ed-font-headline text-lg leading-none tabular-nums"
                                    style="color: var(--ed-on-surface)"
                                >
                                    {{ previewData.metricValue }}
                                </span>
                                <span
                                    class="ed-label-sm uppercase mt-0.5"
                                    style="
                                        font-size: 9px;
                                        color: var(--ed-on-surface-variant);
                                    "
                                >
                                    {{ previewData.metricLabel }}
                                </span>
                            </div>
                        </div>

                        <div class="flex flex-col gap-2">
                            <div
                                v-for="row in previewData.rows"
                                :key="row.name"
                                class="ed-preview-row"
                            >
                                <span class="ed-row-code ed-label-sm tabular-nums">
                                    {{ row.code }}
                                </span>
                                <div class="min-w-0 flex-1">
                                    <p
                                        class="text-xs sm:text-sm font-semibold truncate"
                                        style="color: var(--ed-on-surface)"
                                    >
                                        {{ row.name }}
                                    </p>
                                    <p
                                        class="text-xs truncate"
                                        style="
                                            color: var(--ed-on-surface-variant);
                                        "
                                    >
                                        {{ row.detail }}
                                    </p>
                                </div>
                                <span class="ed-row-pill ed-label-sm uppercase shrink-0">
                                    {{ row.badge }}
                                </span>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ed-hero-section {
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-hero-grid-bg {
    position: absolute;
    inset: 0;
    background-image: radial-gradient(
        var(--ed-outline-variant) 1px,
        transparent 1px
    );
    background-size: 24px 24px;
    opacity: 0.45;
    pointer-events: none;
}

.ed-hero-eyebrow {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    padding: 4px 10px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
}

.ed-hero-dot {
    width: 6px;
    height: 6px;
    border-radius: 9999px;
    background-color: var(--ed-secondary);
}

.ed-hero-callout {
    padding: 16px 18px;
    border: 1px solid var(--ed-outline-variant);
    border-left: 3px solid var(--ed-secondary);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    max-width: 620px;
}

/* ── Preview Interativo Editorial ─────────────── */
.ed-preview-frame {
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
}

.ed-preview-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 10px;
    padding: 12px 16px;
    background-color: var(--ed-surface-low);
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-preview-mark {
    width: 24px;
    height: 24px;
    border-radius: 2px;
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
    font-family: var(--ed-font-display);
    font-weight: 800;
    font-size: 13px;
    display: inline-flex;
    align-items: center;
    justify-content: center;
}

.ed-preview-tabs {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    border-bottom: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-preview-tab {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 6px;
    padding: 9px 8px;
    border: none;
    border-right: 1px solid var(--ed-outline-variant);
    background: transparent;
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition:
        background-color 140ms ease-out,
        color 140ms ease-out;
}

.ed-preview-tab:last-child {
    border-right: none;
}

.ed-preview-tab:hover {
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-preview-tab--on {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-metric-box {
    display: flex;
    flex-direction: column;
    align-items: flex-end;
    padding: 6px 10px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-preview-row {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 10px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-row-code {
    width: 24px;
    height: 24px;
    border-radius: 2px;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-secondary);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-row-pill {
    padding: 2px 6px;
    border-radius: 2px;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    font-size: 9px;
}
</style>
