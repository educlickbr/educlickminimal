<script setup lang="ts">
import { computed, ref, watch } from "vue";
import "~/assets/css/educlick-landing.css";
import {
    EDUCLICK_PORTALS_LIST,
    type EduclickPortalPage,
    type EduclickPortalSlug,
} from "~/composables/public/useEduclickLandingData";

const props = withDefaults(
    defineProps<{
        page: EduclickPortalPage;
        asOverlay?: boolean;
    }>(),
    {
        asOverlay: false,
    },
);

const emit = defineEmits<{
    (e: "close"): void;
    (e: "select-portal", slug: EduclickPortalSlug): void;
    (e: "open-contato"): void;
}>();

if (!props.asOverlay) {
    useHead({
        link: [
            { rel: "preconnect", href: "https://fonts.googleapis.com" },
            {
                rel: "preconnect",
                href: "https://fonts.gstatic.com",
                crossorigin: "",
            },
            {
                rel: "stylesheet",
                href: "https://fonts.googleapis.com/css2?family=Geist+Mono:wght@400;500;600&family=Geist:wght@400;500;600;700&family=Newsreader:ital,opsz,wght@0,6..72,400;0,6..72,500;1,6..72,400&display=swap",
            },
        ],
    });
}

const selectedLetter = ref<"A" | "B" | "C" | "D">(
    props.page.items[0]?.letter ?? "A",
);

watch(
    () => props.page.slug,
    () => {
        selectedLetter.value = props.page.items[0]?.letter ?? "A";
    },
);

const activeItem = computed(
    () =>
        props.page.items.find((i) => i.letter === selectedLetter.value) ??
        props.page.items[0]!,
);

function itemAccent(accent?: "lilac" | "lime" | "yellow") {
    switch (accent) {
        case "lime":
            return "var(--ec-sage)";
        case "yellow":
            return "var(--ec-yellow)";
        default:
            return "var(--ec-lilac)";
    }
}

const accentBg = computed(() => itemAccent(activeItem.value.accent));

function handleClose() {
    if (props.asOverlay) {
        emit("close");
    } else {
        navigateTo("/");
    }
}

function handlePortalClick(slug: EduclickPortalSlug) {
    if (props.asOverlay) {
        emit("select-portal", slug);
    } else {
        navigateTo(`/${slug}`);
    }
}

function handleContatoClick() {
    if (props.asOverlay) {
        emit("open-contato");
    } else {
        navigateTo("/contato");
    }
}
</script>

<template>
    <div class="ed-home ed-subpage">
        <!-- Barra superior limpa com botão X terracota no canto esquerdo -->
        <header class="ed-sub-topbar">
            <div class="flex items-center gap-4">
                <button
                    type="button"
                    class="ed-home-close-btn"
                    aria-label="Fechar e voltar para a capa"
                    title="Fechar (Esc)"
                    @click="handleClose"
                >
                    <Icon name="ph:x-bold" class="w-5 h-5" />
                </button>
                <span
                    class="ed-home-mono text-xs uppercase tracking-wider"
                    style="color: var(--ec-ink-soft)"
                >
                    {{ page.numberLabel }} · educlick
                </span>
            </div>

            <nav
                aria-label="Outras páginas"
                class="hidden lg:flex items-center gap-2"
            >
                <button
                    v-for="nav in EDUCLICK_PORTALS_LIST"
                    :key="nav.slug"
                    type="button"
                    class="ed-sub-nav-link ed-home-serif"
                    :class="{ 'ed-sub-nav-link--on': nav.slug === page.slug }"
                    @click="handlePortalClick(nav.slug)"
                >
                    {{ nav.num }} {{ nav.title }}
                </button>
                <button
                    type="button"
                    class="ed-home-slash-btn ml-2"
                    @click="handleContatoClick"
                >
                    <span class="ed-home-slash-prefix" aria-hidden="true">/</span>
                    <span class="ed-home-slash-label">Contato</span>
                </button>
            </nav>
        </header>

        <!-- Miolo split -->
        <main class="ed-sub-main">
            <!-- Coluna Esquerda: Título, intro e seletor circular A / B / C / D -->
            <section class="ed-sub-left">
                <div class="flex flex-col gap-3">
                    <h1 class="ed-sub-title ed-home-serif">
                        {{ page.title }}
                    </h1>
                    <p class="ed-sub-intro">
                        {{ page.intro }}
                    </p>
                </div>

                <hr class="ed-sub-divider" />

                <div class="flex flex-col gap-5">
                    <h2 class="ed-sub-overview ed-home-serif">Visão Geral</h2>

                    <div
                        class="flex flex-col gap-3"
                        role="tablist"
                        :aria-label="`Tópicos de ${page.title}`"
                    >
                        <div
                            v-for="item in page.items"
                            :key="item.letter"
                            class="flex flex-col"
                        >
                            <button
                                type="button"
                                role="tab"
                                :aria-selected="selectedLetter === item.letter"
                                :aria-expanded="selectedLetter === item.letter"
                                class="ed-circle-row"
                                :class="{
                                    'ed-circle-row--on':
                                        selectedLetter === item.letter,
                                }"
                                @click="selectedLetter = item.letter"
                            >
                                <span
                                    class="ed-letter-circle ed-home-mono"
                                    :class="{
                                        'ed-letter-circle--on':
                                            selectedLetter === item.letter,
                                    }"
                                >
                                    {{ item.letter }}
                                </span>
                                <div class="flex flex-col gap-1 text-left flex-1 min-w-0">
                                    <span class="ed-row-title">
                                        {{ item.title }}
                                    </span>
                                    <span class="ed-row-summary">
                                        {{ item.summary }}
                                    </span>
                                </div>
                                <Icon
                                    :name="
                                        selectedLetter === item.letter
                                            ? 'ph:caret-up-bold'
                                            : 'ph:caret-down-bold'
                                    "
                                    class="w-4 h-4 shrink-0 mt-1 lg:hidden"
                                    style="color: var(--ec-ink-muted)"
                                />
                            </button>

                            <!-- Acordeão inline no Mobile (< lg): abre imediatamente abaixo do item tocado -->
                            <div
                                v-if="selectedLetter === item.letter"
                                class="block lg:hidden mt-2 mb-1"
                            >
                                <div class="ed-context-card ed-context-card--mobile">
                                    <div class="ed-context-card-head">
                                        <span
                                            class="ed-context-badge ed-home-mono"
                                            :style="{
                                                backgroundColor: itemAccent(
                                                    item.accent,
                                                ),
                                            }"
                                        >
                                            {{ item.badge }}
                                        </span>
                                        <div
                                            v-if="item.metricValue"
                                            class="text-right"
                                        >
                                            <span
                                                class="ed-home-serif text-lg leading-none block"
                                            >
                                                {{ item.metricValue }}
                                            </span>
                                            <span
                                                class="ed-home-mono text-[10px] uppercase"
                                                style="
                                                    color: var(--ec-ink-muted);
                                                "
                                            >
                                                {{ item.metricLabel }}
                                            </span>
                                        </div>
                                    </div>

                                    <p
                                        class="text-sm leading-relaxed"
                                        style="color: var(--ec-ink-soft)"
                                    >
                                        {{ item.detail }}
                                    </p>

                                    <ul class="ed-highlight-list">
                                        <li
                                            v-for="point in item.highlights"
                                            :key="point"
                                            class="ed-highlight-item"
                                        >
                                            <span
                                                class="ed-highlight-dot"
                                                :style="{
                                                    backgroundColor: itemAccent(
                                                        item.accent,
                                                    ),
                                                }"
                                                aria-hidden="true"
                                            />
                                            <span>{{ point }}</span>
                                        </li>
                                    </ul>

                                    <slot name="extra" :active-item="item" />

                                    <div class="ed-context-foot">
                                        <button
                                            type="button"
                                            class="ed-home-slash-btn"
                                            @click="handleContatoClick"
                                        >
                                            <span
                                                class="ed-home-slash-prefix"
                                                aria-hidden="true"
                                                >/</span
                                            >
                                            <span class="ed-home-slash-label">
                                                Conversar sobre a minha instituição
                                            </span>
                                        </button>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </section>

            <!-- Coluna Direita (Desktop lg+): Painel contextual do item selecionado -->
            <section class="hidden lg:flex flex-col ed-sub-right" aria-live="polite">
                <div class="ed-context-stage">
                    <div class="ed-callout-bar">
                        <span class="ed-callout-pill">
                            <span class="ed-callout-letter ed-home-mono">
                                {{ activeItem.letter }}
                            </span>
                            <span>{{ activeItem.title }}</span>
                        </span>
                        <span class="ed-callout-line" aria-hidden="true" />
                    </div>

                    <div class="ed-context-card">
                        <div class="ed-context-card-head">
                            <span
                                class="ed-context-badge ed-home-mono"
                                :style="{ backgroundColor: accentBg }"
                            >
                                {{ activeItem.badge }}
                            </span>
                            <div
                                v-if="activeItem.metricValue"
                                class="text-right"
                            >
                                <span
                                    class="ed-home-serif text-xl leading-none block"
                                >
                                    {{ activeItem.metricValue }}
                                </span>
                                <span
                                    class="ed-home-mono text-[10px] uppercase"
                                    style="color: var(--ec-ink-muted)"
                                >
                                    {{ activeItem.metricLabel }}
                                </span>
                            </div>
                        </div>

                        <h3
                            class="ed-home-serif text-2xl sm:text-3xl leading-snug"
                            style="color: var(--ec-ink)"
                        >
                            {{ activeItem.title }}
                        </h3>

                        <p
                            class="text-sm sm:text-base leading-relaxed"
                            style="color: var(--ec-ink-soft)"
                        >
                            {{ activeItem.detail }}
                        </p>

                        <ul class="ed-highlight-list">
                            <li
                                v-for="point in activeItem.highlights"
                                :key="point"
                                class="ed-highlight-item"
                            >
                                <span
                                    class="ed-highlight-dot"
                                    :style="{ backgroundColor: accentBg }"
                                    aria-hidden="true"
                                />
                                <span>{{ point }}</span>
                            </li>
                        </ul>

                        <slot name="extra" :active-item="activeItem" />

                        <div class="ed-context-foot">
                            <button
                                type="button"
                                class="ed-home-slash-btn"
                                @click="handleContatoClick"
                            >
                                <span
                                    class="ed-home-slash-prefix"
                                    aria-hidden="true"
                                    >/</span
                                >
                                <span class="ed-home-slash-label">
                                    Conversar sobre a minha instituição
                                </span>
                            </button>
                        </div>
                    </div>
                </div>
            </section>
        </main>
    </div>
</template>

<style scoped>
.ed-subpage {
    display: flex;
    flex-direction: column;
    min-height: 100dvh;
}

.ed-sub-topbar {
    width: 100%;
    max-width: 1440px;
    margin: 0 auto;
    padding: 20px 24px 0;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
}

@media (min-width: 1024px) {
    .ed-sub-topbar {
        padding: 24px 36px 0;
    }
}

.ed-sub-nav-link {
    padding: 6px 12px;
    font-size: 16px;
    color: var(--ec-ink-soft);
    background: transparent;
    border: none;
    border-bottom: 1px solid transparent;
    cursor: pointer;
    transition:
        color 130ms ease-out,
        border-color 130ms ease-out;
}

.ed-sub-nav-link:hover {
    color: var(--ec-ink);
}

.ed-sub-nav-link--on {
    color: var(--ec-ink);
    border-bottom-color: var(--ec-ink);
}

.ed-sub-main {
    width: 100%;
    max-width: 1440px;
    margin: 0 auto;
    padding: 32px 24px 64px;
    display: grid;
    grid-template-columns: 1fr;
    gap: 40px;
    flex: 1;
}

@media (min-width: 1024px) {
    .ed-sub-main {
        padding: 40px 36px 72px;
        grid-template-columns: minmax(320px, 460px) minmax(0, 1fr);
        gap: 64px;
        align-items: start;
    }
}

.ed-sub-left {
    display: flex;
    flex-direction: column;
    gap: 24px;
}

.ed-sub-title {
    margin: 0;
    font-size: clamp(40px, 4.6vw, 60px);
    line-height: 1.02;
    color: var(--ec-ink);
}

.ed-sub-intro {
    margin: 0;
    font-size: 15px;
    line-height: 1.6;
    color: var(--ec-ink-soft);
}

.ed-sub-divider {
    border: none;
    border-top: 1px dashed var(--ec-line-soft);
    margin: 0;
}

.ed-sub-overview {
    margin: 0;
    font-size: 28px;
    line-height: 1.15;
    color: var(--ec-ink);
}

.ed-circle-row {
    display: flex;
    align-items: flex-start;
    gap: 16px;
    padding: 12px 14px;
    border: 1px solid transparent;
    background: transparent;
    cursor: pointer;
    border-radius: 6px;
    transition:
        background-color 140ms ease-out,
        border-color 140ms ease-out;
}

.ed-circle-row:hover {
    background-color: rgba(255, 255, 255, 0.52);
}

.ed-circle-row--on {
    background-color: rgba(255, 255, 255, 0.78);
    border-color: var(--ec-line-soft);
}

.ed-letter-circle {
    width: 38px;
    height: 38px;
    border-radius: 9999px;
    border: 1px solid var(--ec-line);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    font-size: 13px;
    font-weight: 500;
    color: var(--ec-ink);
    background-color: transparent;
    flex-shrink: 0;
    transition: background-color 150ms ease-out;
}

.ed-letter-circle--on {
    background-color: var(--ec-lilac);
    font-weight: 600;
}

.ed-row-title {
    font-size: 15px;
    font-weight: 600;
    color: var(--ec-ink);
}

.ed-row-summary {
    font-size: 13px;
    line-height: 1.48;
    color: var(--ec-ink-soft);
}

@media (min-width: 1024px) {
    .ed-sub-right {
        position: sticky;
        top: 32px;
    }
}

.ed-context-card--mobile {
    padding: 18px;
    gap: 14px;
    box-shadow: 4px 4px 0 rgba(27, 28, 26, 0.08);
}

.ed-context-stage {
    display: flex;
    flex-direction: column;
    gap: 18px;
}

.ed-callout-bar {
    display: flex;
    align-items: center;
    gap: 12px;
}

.ed-callout-pill {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    padding: 6px 14px 6px 8px;
    border-radius: 9999px;
    background-color: var(--ec-ink);
    color: #ffffff;
    font-size: 13px;
    font-weight: 500;
    white-space: nowrap;
}

.ed-callout-letter {
    width: 20px;
    height: 20px;
    border-radius: 9999px;
    background-color: rgba(255, 255, 255, 0.16);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    font-size: 11px;
}

.ed-callout-line {
    flex: 1;
    height: 1px;
    border-top: 1px dashed var(--ec-line);
}

.ed-context-card {
    border: 1px solid var(--ec-line);
    background-color: var(--ec-card);
    padding: 28px;
    display: flex;
    flex-direction: column;
    gap: 18px;
    box-shadow: 6px 6px 0 rgba(27, 28, 26, 0.08);
}

.ed-context-card-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding-bottom: 14px;
    border-bottom: 1px dashed var(--ec-line-soft);
}

.ed-context-badge {
    padding: 4px 10px;
    font-size: 11px;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    color: var(--ec-ink);
    border: 1px solid var(--ec-line);
}

.ed-highlight-list {
    list-style: none;
    padding: 0;
    margin: 4px 0 0;
    display: flex;
    flex-direction: column;
    gap: 10px;
}

.ed-highlight-item {
    display: flex;
    align-items: flex-start;
    gap: 10px;
    font-size: 14px;
    line-height: 1.5;
    color: var(--ec-ink);
}

.ed-highlight-dot {
    width: 10px;
    height: 10px;
    border: 1px solid var(--ec-line);
    margin-top: 5px;
    flex-shrink: 0;
}

.ed-context-foot {
    padding-top: 14px;
    border-top: 1px dashed var(--ec-line-soft);
    display: flex;
    justify-content: flex-start;
}
</style>
