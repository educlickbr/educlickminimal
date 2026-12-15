<script setup lang="ts">
import { computed, ref } from "vue";

type PreviewKey = "blocos" | "evento" | "diario" | "estoque";

const activePreview = ref<PreviewKey>("blocos");

const previewTabs: { key: PreviewKey; code: string; label: string }[] = [
    { key: "blocos", code: "01", label: "Blocos" },
    { key: "evento", code: "02", label: "Ao Vivo" },
    { key: "diario", code: "03", label: "Diário" },
    { key: "estoque", code: "04", label: "Estoque" },
];

const previewData = computed(() => {
    switch (activePreview.value) {
        case "evento":
            return {
                eyebrow: "MOSTRA CULTURAL · PALCO PRINCIPAL",
                title: "Bloco 03 em andamento · Mesa Ao Vivo",
                metricLabel: "Restante",
                metricValue: "04:18",
                statusNote: "Recálculo automático de atraso ativo",
                rows: [
                    {
                        code: "03",
                        name: "Abertura cênica & fala curatorial",
                        detail: "Palco Principal · Telão + Teleprompter",
                        badge: "NO AR",
                    },
                    {
                        code: "CUE",
                        name: "Trilha_Abertura.wav",
                        detail: "Fade-in 2.4s · Próximo disparo armado",
                        badge: "PRONTO",
                    },
                    {
                        code: "04",
                        name: "Mesa: Cinema & Território",
                        detail: "Previsão recalculada: 19h42 (+02 min)",
                        badge: "NA FILA",
                    },
                ],
            };
        case "diario":
            return {
                eyebrow: "DIÁRIO INTELIGENTE & PBL",
                title: "Grupo de Trabalho #04 · Avaliação Formativa",
                metricLabel: "Frequência",
                metricValue: "100%",
                statusNote: "1 atestado abonado automaticamente",
                rows: [
                    {
                        code: "GPS",
                        name: "Chamada validada em sala",
                        detail: "18 presentes · Geolocalização confirmada",
                        badge: "VALIDADA",
                    },
                    {
                        code: "DOC",
                        name: "Atestado enviado pelo estudante",
                        detail: "Abono aplicado no diário sem retrabalho",
                        badge: "AUTO",
                    },
                    {
                        code: "PBL",
                        name: "Rubrica de projeto coletivo",
                        detail: "Avaliação formativa sem nota seriada rígida",
                        badge: "FORMATIVA",
                    },
                ],
            };
        case "estoque":
            return {
                eyebrow: "FESTIVAL DE INVERNO · PRODUÇÃO",
                title: "Brindes, insumos e escala por turno",
                metricLabel: "Em estoque",
                metricValue: "48",
                statusNote: "6 colaboradores escalados no turno atual",
                rows: [
                    {
                        code: "KIT",
                        name: "Catálogo impresso + ecobag",
                        detail: "48 unidades disponíveis · Bilheteria B",
                        badge: "CONTROLE",
                    },
                    {
                        code: "T02",
                        name: "Escala turno noite (18h–22h)",
                        detail: "6 colaboradores confirmados · 3 frentes",
                        badge: "ESCALADO",
                    },
                    {
                        code: "OP",
                        name: "Checklist de camarim & som",
                        detail: "4 de 4 tarefas concluídas pela equipe",
                        badge: "OK",
                    },
                ],
            };
        default:
            return {
                eyebrow: "TURMA COMPARTILHADA · BLUEPRINT",
                title: 'Módulo "Roteiro & Narrativa" em execução',
                metricLabel: "Programas",
                metricValue: "2",
                statusNote: "Mesma sala, trilhas e ciclos diferentes",
                rows: [
                    {
                        code: "C1",
                        name: "1º Ciclo · Extensão Audiovisual",
                        detail: "12 estudantes · Trilha livre de prática",
                        badge: "EXTENSÃO",
                    },
                    {
                        code: "C3",
                        name: "3º Ciclo · Formação em Cinema",
                        detail: "9 estudantes · Projeto integrador PBL",
                        badge: "FORMAÇÃO",
                    },
                    {
                        code: "ESP",
                        name: "Sala 04 · Estúdio de Montagem",
                        detail: "Docente titular atribuído · Zero conflito",
                        badge: "ALOCADA",
                    },
                ],
            };
    }
});

const niches = [
    "Escolas Livres",
    "Dança & Ballet",
    "Música & Artes",
    "Cinema & Teatro",
    "Centros Culturais",
    "Ensino PBL",
];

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
    <section
        class="ed-hero-section relative px-4 sm:px-8 py-12 sm:py-18 lg:py-22 overflow-hidden"
    >
        <!-- Grade arquitetônica fina (planta baixa editorial) -->
        <div class="ed-hero-grid-bg" aria-hidden="true" />

        <div
            class="max-w-7xl mx-auto grid grid-cols-1 lg:grid-cols-12 gap-10 lg:gap-12 items-center relative z-10"
        >
            <!-- Coluna Editorial Esquerda -->
            <div class="lg:col-span-7 flex flex-col items-start gap-6">
                <!-- Etiquetas editoriais com prefixo / -->
                <div class="flex flex-wrap items-center gap-2">
                    <span
                        class="ed-label-sm font-semibold"
                        style="color: var(--ed-secondary)"
                        aria-hidden="true"
                    >
                        /
                    </span>
                    <span class="ed-hero-tag ed-hero-tag--accent ed-label-sm uppercase">
                        Arquitetura Modular
                    </span>
                    <span class="ed-hero-tag ed-label-sm uppercase">
                        Escolas Livres
                    </span>
                    <span class="ed-hero-tag ed-label-sm uppercase">
                        Cultura &amp; PBL
                    </span>
                </div>

                <h1
                    class="ed-font-headline text-3xl sm:text-5xl lg:text-[52px] leading-[1.06] tracking-tight"
                    style="color: var(--ed-on-surface)"
                >
                    O sistema vivo para
                    <span style="color: var(--ed-secondary)">
                        escolas livres, centros culturais
                    </span>
                    e ensino ativo.
                </h1>

                <div class="ed-hero-callout">
                    <p
                        class="text-sm sm:text-base leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Separe o seu projeto pedagógico da rigidez de um ERP.
                        Combine blocos atômicos para operar do
                        <strong
                            class="font-semibold"
                            style="color: var(--ed-on-surface)"
                        >
                            ensino não-hierárquico e baseado em problemas (PBL)
                        </strong>
                        ao modelo seriado — com diário inteligente, mesa de
                        operação de eventos ao vivo, disparo de áudio e controle
                        de estoque em um único núcleo.
                    </p>
                </div>

                <!-- Faixa de nichos assumidos -->
                <div class="flex flex-wrap items-center gap-1.5">
                    <span
                        v-for="niche in niches"
                        :key="niche"
                        class="ed-niche-chip ed-label-sm"
                    >
                        {{ niche }}
                    </span>
                </div>

                <!-- CTAs -->
                <div
                    class="flex flex-wrap items-center gap-3 pt-1 w-full sm:w-auto"
                >
                    <button
                        type="button"
                        class="ed-btn-primary inline-flex items-center justify-center gap-2 px-6 py-3 text-xs sm:text-sm uppercase ed-label-md w-full sm:w-auto"
                        @click="scrollTo('contato', true)"
                    >
                        <span>Agendar demonstração guiada</span>
                        <Icon name="ph:arrow-right-bold" class="w-4 h-4" />
                    </button>

                    <button
                        type="button"
                        class="ed-btn-secondary inline-flex items-center justify-center gap-2 px-5 py-3 text-xs sm:text-sm uppercase ed-label-md w-full sm:w-auto"
                        @click="scrollTo('vitrine')"
                    >
                        <span>Explorar os blocos</span>
                    </button>
                </div>

                <!-- Micro-prova -->
                <div
                    class="flex flex-wrap items-center gap-x-5 gap-y-2 pt-1 text-xs"
                    style="color: var(--ed-on-surface-variant)"
                >
                    <span class="inline-flex items-center gap-1.5">
                        <Icon
                            name="ph:check-bold"
                            class="w-3.5 h-3.5"
                            style="color: var(--ed-secondary)"
                        />
                        Ensino livre, PBL ou seriado
                    </span>
                    <span class="inline-flex items-center gap-1.5">
                        <Icon
                            name="ph:check-bold"
                            class="w-3.5 h-3.5"
                            style="color: var(--ed-secondary)"
                        />
                        Gestão de eventos e cues ao vivo
                    </span>
                    <span class="inline-flex items-center gap-1.5">
                        <Icon
                            name="ph:check-bold"
                            class="w-3.5 h-3.5"
                            style="color: var(--ed-secondary)"
                        />
                        Evolução contínua pela casa/0
                    </span>
                </div>
            </div>

            <!-- Coluna Direita: Painel Interativo de 4 Abas -->
            <div class="lg:col-span-5">
                <div class="ed-preview-frame">
                    <div class="ed-preview-head">
                        <div class="flex items-center gap-2 min-w-0">
                            <span class="ed-preview-mark">E</span>
                            <span
                                class="ed-label-sm uppercase truncate"
                                style="color: var(--ed-on-surface)"
                            >
                                EDUCLICK · NÚCLEO VIVO
                            </span>
                        </div>
                        <span
                            class="ed-label-sm uppercase tabular-nums inline-flex items-center gap-1.5"
                            style="color: var(--ed-secondary)"
                        >
                            <span class="ed-live-dot" aria-hidden="true" />
                            <span>MODULAR</span>
                        </span>
                    </div>

                    <!-- 4 Abas Clicáveis -->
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
                            <span class="tabular-nums">{{ tab.code }}</span>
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
                                    class="ed-font-headline text-base mt-0.5 leading-snug"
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
                                <span
                                    class="ed-row-code ed-label-sm tabular-nums"
                                >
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
                                <span
                                    class="ed-row-pill ed-label-sm uppercase shrink-0"
                                >
                                    {{ row.badge }}
                                </span>
                            </div>
                        </div>

                        <div class="ed-preview-foot">
                            <Icon
                                name="ph:sparkle-bold"
                                class="w-3.5 h-3.5 shrink-0"
                                style="color: var(--ed-secondary)"
                            />
                            <span
                                class="text-xs truncate"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ previewData.statusNote }}
                            </span>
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
    background-image:
        linear-gradient(
            to right,
            color-mix(in srgb, var(--ed-outline-variant) 42%, transparent) 1px,
            transparent 1px
        ),
        linear-gradient(
            to bottom,
            color-mix(in srgb, var(--ed-outline-variant) 42%, transparent) 1px,
            transparent 1px
        );
    background-size: 48px 48px;
    opacity: 0.5;
    pointer-events: none;
}

.ed-hero-tag {
    display: inline-flex;
    align-items: center;
    padding: 3px 9px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface-variant);
}

.ed-hero-tag--accent {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-hero-callout {
    padding-left: 16px;
    border-left: 2px solid var(--ed-secondary);
    max-width: 620px;
}

.ed-niche-chip {
    padding: 3px 8px;
    border-radius: 2px;
    border: 1px dashed var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    font-size: 11px;
}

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
    gap: 12px;
    padding: 12px 16px;
    background-color: var(--ed-surface-low);
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-preview-mark {
    width: 22px;
    height: 22px;
    border-radius: 2px;
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
    font-family: var(--ed-font-display);
    font-weight: 800;
    font-size: 12px;
    display: inline-flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-live-dot {
    width: 6px;
    height: 6px;
    border-radius: 9999px;
    background-color: var(--ed-secondary);
}

.ed-preview-tabs {
    display: grid;
    grid-template-columns: repeat(4, minmax(0, 1fr));
    border-bottom: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
}

.ed-preview-tab {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 5px;
    padding: 10px 6px;
    font-size: 10px;
    border: none;
    border-right: 1px solid var(--ed-outline-variant);
    background: transparent;
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition:
        background-color 120ms ease-out,
        color 120ms ease-out;
}

.ed-preview-tab:last-child {
    border-right: none;
}

.ed-preview-tab:hover {
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
}

.ed-preview-tab--on {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    box-shadow: inset 0 -2px 0 var(--ed-secondary);
}

.ed-metric-box {
    display: flex;
    flex-direction: column;
    align-items: flex-end;
    padding: 6px 10px;
    border-radius: 2px;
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
    background-color: var(--ed-surface-lowest);
}

.ed-row-code {
    width: 30px;
    height: 26px;
    border-radius: 2px;
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
    font-size: 10px;
}

.ed-row-pill {
    padding: 2px 7px;
    border-radius: 2px;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    font-size: 10px;
}

.ed-preview-foot {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 8px 12px;
    border-radius: 2px;
    border: 1px dashed var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}
</style>
