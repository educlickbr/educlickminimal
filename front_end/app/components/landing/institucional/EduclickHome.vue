<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from "vue";
import {
    EDUCLICK_PORTAL_PAGES,
    EDUCLICK_PORTALS_LIST,
    type EduclickPortalSlug,
} from "~/composables/public/useEduclickLandingData";

type OverlayView = EduclickPortalSlug | "contato" | "sp-escola-de-danca" | null;

// Overlay instantâneo sobre a capa já montada (zero reload ao abrir/fechar)
const activeOverlay = ref<OverlayView>(null);

const activePortalPage = computed(() => {
    if (
        !activeOverlay.value ||
        activeOverlay.value === "contato" ||
        activeOverlay.value === "sp-escola-de-danca"
    ) {
        return null;
    }
    return EDUCLICK_PORTAL_PAGES[activeOverlay.value];
});

function syncHistory(path: string, replace = false) {
    if (!import.meta.client) return;
    if (window.location.pathname === path) return;
    if (replace) {
        window.history.replaceState({ educlickOverlay: activeOverlay.value }, "", path);
    } else {
        window.history.pushState({ educlickOverlay: activeOverlay.value }, "", path);
    }
}

function openPortal(slug: EduclickPortalSlug) {
    activeOverlay.value = slug;
    syncHistory(`/${slug}`);
}

function openContato() {
    activeOverlay.value = "contato";
    syncHistory("/contato");
}

function openCaseSped() {
    activeOverlay.value = "sp-escola-de-danca";
    syncHistory("/sp-escola-de-danca");
}

function closeOverlay() {
    if (!activeOverlay.value) return;
    activeOverlay.value = null;
    syncHistory("/", true);
}

function onPopstate() {
    if (!import.meta.client) return;
    const p = window.location.pathname.replace(/^\/+/, "");
    if (
        p === "para-quem" ||
        p === "nosso-jeito" ||
        p === "so-no-educlick" ||
        p === "sob-medida"
    ) {
        activeOverlay.value = p;
    } else if (p === "contato") {
        activeOverlay.value = "contato";
    } else if (p === "sp-escola-de-danca") {
        activeOverlay.value = "sp-escola-de-danca";
    } else {
        activeOverlay.value = null;
    }
}

function onKeydown(event: KeyboardEvent) {
    if (event.key === "Escape" && activeOverlay.value) {
        closeOverlay();
    }
}

// Rotação suave da linha de nicho no mobile (a cada 3s, sempre 1 linha para não deslocar o layout)
const mobileNicheIndex = ref(0);
const mobileNiches = [
    "escolas livres",
    "institutos culturais",
    "ensino ativo · PBL",
    "escolas técnicas",
];
const currentMobileNiche = computed(
    () => mobileNiches[mobileNicheIndex.value % mobileNiches.length] ?? mobileNiches[0]!,
);

// Quadradinhos animados atrás das letras (estética editorial EduClick + casa/0)
const blinkStep = ref(0);
const hoveredLetter = ref<number | null>(null);
const letterBoost = ref<Record<number, number>>({});
let blinkTimer: ReturnType<typeof setInterval> | null = null;
let nicheTimer: ReturnType<typeof setInterval> | null = null;

const highlightPalettes = [
    ["var(--ec-sage)", "var(--ec-lilac)", "var(--ec-yellow)", "var(--ec-sage-mid)"],
    ["var(--ec-lilac)", "var(--ec-yellow)", "var(--ec-sage)", "var(--ec-lilac-soft)"],
    ["var(--ec-yellow)", "var(--ec-sage)", "var(--ec-lilac)", "var(--ec-apricot)"],
    ["var(--ec-sage-mid)", "var(--ec-lilac)", "var(--ec-apricot)", "var(--ec-sage)"],
];

function squareColor(slot: number): string {
    const offset = letterBoost.value[slot] ?? 0;
    const palette =
        highlightPalettes[(blinkStep.value + offset) % highlightPalettes.length] ??
        highlightPalettes[0]!;
    return palette[slot % palette.length] ?? "var(--ec-yellow)";
}

function nudgeLetter(slot: number) {
    hoveredLetter.value = slot;
    letterBoost.value[slot] = ((letterBoost.value[slot] ?? 0) + 1) % 4;
}

function splitChars(text: string): string[] {
    return Array.from(text);
}

onMounted(() => {
    blinkTimer = setInterval(() => {
        blinkStep.value = (blinkStep.value + 1) % highlightPalettes.length;
    }, 1400);
    nicheTimer = setInterval(() => {
        mobileNicheIndex.value =
            (mobileNicheIndex.value + 1) % mobileNiches.length;
    }, 3000);
    window.addEventListener("popstate", onPopstate);
    window.addEventListener("keydown", onKeydown);
});

onBeforeUnmount(() => {
    if (blinkTimer) {
        clearInterval(blinkTimer);
        blinkTimer = null;
    }
    if (nicheTimer) {
        clearInterval(nicheTimer);
        nicheTimer = null;
    }
    window.removeEventListener("popstate", onPopstate);
    window.removeEventListener("keydown", onKeydown);
});
</script>

<template>
    <div class="ed-home ed-home-cover">
        <!-- Fundo 3D pontilhado (sala de aula / estúdio cultural) + linhas-guia + grão -->
        <LandingInstitucionalEduclickBgClassroom />

        <div
            class="ed-home-canvas"
            :aria-hidden="Boolean(activeOverlay)"
        >
            <!-- Faixa Superior (4 colunas alinhadas aos 4 portais + barra vertical de ícones) -->
            <header class="ed-home-top">
                <!-- Coluna 1: Bloco Retangular com Logo EduClick -->
                <div class="ed-top-col1">
                    <button
                        type="button"
                        class="ed-logo-rect"
                        aria-label="EduClick — Início"
                        @click="closeOverlay"
                    >
                        <img
                            src="/educlick_logo.png"
                            alt="EduClick"
                            class="ed-logo-rect-img"
                        />
                    </button>
                    <span class="ed-logo-caption ed-home-mono hidden lg:inline">
                        por casa/0
                    </span>
                </div>

                <!-- Coluna 2: Explicação curtíssima em blocos de cor -->
                <div class="ed-top-col2">
                    <span class="ed-mini-slash" aria-hidden="true">/</span>

                    <!-- Mobile (< lg): 2 linhas compactas rotacionando a cada 3s sem quebrar altura -->
                    <div class="flex flex-col items-start gap-[3px] lg:hidden">
                        <div class="flex items-stretch">
                            <span class="ed-tag-block ed-tag-block--lilac">
                                Gestão escolar
                            </span>
                            <span class="ed-tag-block ed-tag-block--sage">
                                viva
                            </span>
                        </div>
                        <div class="flex items-stretch">
                            <span class="ed-tag-block ed-tag-block--lilac">
                                /
                            </span>
                            <span class="ed-tag-block ed-tag-block--sage whitespace-nowrap">
                                {{ currentMobileNiche }}
                            </span>
                        </div>
                    </div>

                    <!-- Desktop (lg+): lista completa -->
                    <div class="hidden lg:flex flex-col items-start gap-[3px]">
                        <div class="flex items-stretch">
                            <span class="ed-tag-block ed-tag-block--lilac">
                                Gestão escolar
                            </span>
                            <span class="ed-tag-block ed-tag-block--sage">
                                viva
                            </span>
                        </div>
                        <div class="flex items-stretch">
                            <span class="ed-tag-block ed-tag-block--lilac">
                                /
                            </span>
                            <span class="ed-tag-block ed-tag-block--sage">
                                escolas livres
                            </span>
                        </div>
                        <div class="flex items-stretch">
                            <span class="ed-tag-block ed-tag-block--lilac">
                                /
                            </span>
                            <span class="ed-tag-block ed-tag-block--sage">
                                institutos culturais
                            </span>
                        </div>
                        <div class="flex items-stretch">
                            <span class="ed-tag-block ed-tag-block--lilac">
                                /
                            </span>
                            <span class="ed-tag-block ed-tag-block--sage">
                                ensino baseado em problema (PBL)
                            </span>
                        </div>
                        <div class="flex items-stretch">
                            <span class="ed-tag-block ed-tag-block--lilac">
                                /
                            </span>
                            <span class="ed-tag-block ed-tag-block--sage">
                                escolas técnicas
                            </span>
                        </div>
                    </div>
                </div>

                <!-- Colunas 3 e 4: Título "Do seu jeito" com quadradinhos piscando + Contato & casa/0 -->
                <div class="ed-top-col34">
                    <h1
                        class="ed-collage-title ed-home-serif"
                        aria-label="Do seu jeito"
                    >
                        <span class="ed-collage-line">
                            <span
                                class="ed-letter-box ed-letter-box--slate ed-letter-interactive"
                                @mouseenter="nudgeLetter(10)"
                            >
                                D
                            </span>
                            <span
                                class="ed-letter-box ed-letter-box--blink ed-letter-interactive"
                                :style="{ backgroundColor: squareColor(0) }"
                                @mouseenter="nudgeLetter(0)"
                            >
                                o
                            </span>
                            <span class="ed-letter-space" />
                            <span
                                class="ed-letter-box ed-letter-box--slate ed-letter-interactive"
                                @mouseenter="nudgeLetter(11)"
                            >
                                s
                            </span>
                            <span
                                class="ed-letter-box ed-letter-box--blink ed-letter-interactive"
                                :style="{ backgroundColor: squareColor(1) }"
                                @mouseenter="nudgeLetter(1)"
                            >
                                e
                            </span>
                            <span
                                class="ed-letter-box ed-letter-box--slate ed-letter-interactive"
                                @mouseenter="nudgeLetter(12)"
                            >
                                u
                            </span>
                        </span>
                        <span class="ed-collage-line">
                            <span
                                class="ed-letter-box ed-letter-box--outline ed-letter-interactive"
                                @mouseenter="nudgeLetter(13)"
                            >
                                j
                            </span>
                            <span
                                class="ed-letter-box ed-letter-box--blink ed-letter-interactive"
                                :style="{ backgroundColor: squareColor(2) }"
                                @mouseenter="nudgeLetter(2)"
                            >
                                e
                            </span>
                            <span
                                class="ed-letter-box ed-letter-box--slate ed-letter-interactive"
                                @mouseenter="nudgeLetter(14)"
                            >
                                i
                            </span>
                            <span
                                class="ed-letter-box ed-letter-box--blink ed-letter-interactive"
                                :style="{ backgroundColor: squareColor(3) }"
                                @mouseenter="nudgeLetter(3)"
                            >
                                t
                            </span>
                            <span
                                class="ed-letter-box ed-letter-box--slate ed-letter-interactive"
                                @mouseenter="nudgeLetter(15)"
                            >
                                o
                            </span>
                        </span>
                    </h1>

                    <!-- Links enxutos abaixo do título (Contato + casa/0; Blog preservado em /blog) -->
                    <nav aria-label="Atalhos principais" class="ed-top-links">
                        <button
                            type="button"
                            class="ed-home-slash-btn"
                            @click="openContato"
                        >
                            <span
                                class="ed-home-slash-prefix"
                                aria-hidden="true"
                                >/</span
                            >
                            <span class="ed-home-slash-label">Contato</span>
                        </button>

                        <a
                            href="https://casazero.studio"
                            target="_blank"
                            rel="noopener noreferrer"
                            class="ed-home-slash-btn ed-slash-desktop-only"
                        >
                            <span
                                class="ed-home-slash-prefix"
                                aria-hidden="true"
                                >/</span
                            >
                            <span class="ed-home-slash-label">casa/0</span>
                        </a>
                    </nav>
                </div>

                <!-- Pilha de ícones (mobile: compacto à esquerda; desktop: barra vertical à direita) -->
                <aside class="ed-rail-icons" aria-label="Acesso rápido">
                    <NuxtLink
                        to="/auth/login"
                        class="ed-rail-btn"
                        title="Entrar no sistema"
                        aria-label="Entrar no sistema"
                    >
                        <Icon name="ph:sign-in-bold" class="w-3.5 h-3.5 lg:w-4 lg:h-4" />
                    </NuxtLink>
                    <button
                        type="button"
                        class="ed-rail-btn"
                        title="Contato"
                        aria-label="Contato"
                        @click="openContato"
                    >
                        <Icon name="ph:chat-circle-text-bold" class="w-3.5 h-3.5 lg:w-4 lg:h-4" />
                    </button>
                    <a
                        href="https://casazero.studio"
                        target="_blank"
                        rel="noopener noreferrer"
                        class="ed-rail-btn"
                        title="casa/0"
                        aria-label="casa/0"
                    >
                        <Icon name="ph:squares-four-bold" class="w-3.5 h-3.5 lg:w-4 lg:h-4" />
                    </a>
                </aside>
            </header>

            <!-- Metade Inferior: Os 4 Quadrados Clicáveis (abrem overlay instantâneo sobre a capa) -->
            <main class="ed-home-portals" aria-label="Navegação principal">
                <button
                    v-for="(portal, pIdx) in EDUCLICK_PORTALS_LIST"
                    :key="portal.slug"
                    type="button"
                    class="ed-portal-card group"
                    :style="{ '--card-idx': pIdx }"
                    @click="openPortal(portal.slug)"
                >
                    <div class="ed-portal-heading ed-home-serif">
                        <span class="ed-portal-num">{{ portal.num }}</span>
                        <span class="ed-roll-word" :aria-label="portal.title">
                            <span
                                v-for="(ch, cIdx) in splitChars(portal.title)"
                                :key="cIdx"
                                class="ed-roll-char"
                                :style="{ '--ci': cIdx }"
                            >
                                {{ ch === " " ? "\u00A0" : ch }}
                            </span>
                        </span>
                    </div>

                    <div class="ed-portal-frame-wrap">
                        <!-- 4 micro-alças vetoriais de prancheta nos cantos -->
                        <span class="ed-handle ed-handle--tl" aria-hidden="true" />
                        <span class="ed-handle ed-handle--tr" aria-hidden="true" />
                        <span class="ed-handle ed-handle--bl" aria-hidden="true" />
                        <span class="ed-handle ed-handle--br" aria-hidden="true" />

                        <div class="ed-portal-frame">
                        <!-- 1. Para quem: Multidão geométrica quadradinha com 4 avatares em destaque -->
                        <svg
                            v-if="portal.slug === 'para-quem'"
                            viewBox="0 0 280 240"
                            class="ed-portal-svg"
                            fill="none"
                            aria-hidden="true"
                        >
                            <line
                                x1="24"
                                y1="88"
                                x2="256"
                                y2="88"
                                stroke="var(--ec-line-soft)"
                                stroke-width="0.9"
                                stroke-dasharray="3 4"
                            />
                            <line
                                x1="24"
                                y1="146"
                                x2="256"
                                y2="146"
                                stroke="var(--ec-line-soft)"
                                stroke-width="0.9"
                                stroke-dasharray="3 4"
                            />
                            <line
                                x1="24"
                                y1="204"
                                x2="256"
                                y2="204"
                                stroke="var(--ec-line-soft)"
                                stroke-width="0.9"
                                stroke-dasharray="3 4"
                            />

                            <!-- Fileira de fundo -->
                            <g stroke="var(--ec-line)" stroke-width="1.05" fill="var(--ec-surface)">
                                <rect x="40" y="38" width="16" height="16" rx="1.5" />
                                <rect x="33" y="58" width="30" height="30" rx="2" />
                                <rect x="86" y="36" width="16" height="16" rx="1.5" />
                                <rect x="79" y="56" width="30" height="32" rx="2" />
                                <rect x="132" y="38" width="16" height="16" rx="1.5" />
                                <rect x="125" y="58" width="30" height="30" rx="2" />
                                <rect x="224" y="38" width="16" height="16" rx="1.5" />
                                <rect x="217" y="58" width="30" height="30" rx="2" />
                            </g>

                            <!-- Destaque 1: Verde Sálvia -->
                            <g class="ed-svg-float" stroke="var(--ec-line)" stroke-width="1.15">
                                <rect x="178" y="34" width="17" height="17" rx="1.5" fill="var(--ec-sage)" />
                                <rect x="170" y="55" width="33" height="33" rx="2" fill="var(--ec-sage)" />
                                <rect x="183" y="68" width="7" height="7" fill="var(--ec-sage-deep)" stroke="none" />
                            </g>

                            <!-- Fileira do meio -->
                            <g stroke="var(--ec-line)" stroke-width="1.05" fill="var(--ec-bg)">
                                <rect x="61" y="94" width="17" height="17" rx="1.5" />
                                <rect x="53" y="115" width="33" height="31" rx="2" />
                                <rect x="155" y="94" width="17" height="17" rx="1.5" />
                                <rect x="147" y="115" width="33" height="31" rx="2" />
                                <rect x="203" y="92" width="17" height="17" rx="1.5" />
                                <rect x="195" y="113" width="33" height="33" rx="2" />
                            </g>

                            <!-- Destaque 2: Lilás / Roxo -->
                            <g class="ed-svg-float" stroke="var(--ec-line)" stroke-width="1.2">
                                <rect x="108" y="90" width="18" height="18" rx="1.5" fill="var(--ec-lilac)" />
                                <rect x="100" y="112" width="34" height="34" rx="2" fill="var(--ec-lilac)" />
                                <rect x="113" y="125" width="8" height="8" fill="var(--ec-purple)" stroke="none" />
                            </g>

                            <!-- Fileira da frente -->
                            <g stroke="var(--ec-line)" stroke-width="1.05" fill="var(--ec-card)">
                                <rect x="37" y="150" width="18" height="18" rx="1.5" />
                                <rect x="29" y="172" width="34" height="32" rx="2" />
                                <rect x="131" y="150" width="18" height="18" rx="1.5" />
                                <rect x="123" y="172" width="34" height="32" rx="2" />
                                <rect x="225" y="150" width="18" height="18" rx="1.5" />
                                <rect x="217" y="172" width="34" height="32" rx="2" />
                            </g>

                            <!-- Destaque 3: Terracota -->
                            <g class="ed-svg-float" stroke="var(--ec-line)" stroke-width="1.2">
                                <rect x="84" y="148" width="19" height="19" rx="1.5" fill="var(--ec-yellow)" />
                                <rect x="75" y="171" width="37" height="33" rx="2" fill="var(--ec-yellow)" />
                            </g>

                            <!-- Destaque 4: Roxo EduClick + Sálvia -->
                            <g class="ed-svg-float" stroke="var(--ec-line)" stroke-width="1.2">
                                <rect x="178" y="148" width="19" height="19" rx="1.5" fill="var(--ec-purple)" />
                                <rect x="169" y="171" width="37" height="33" rx="2" fill="var(--ec-sage)" />
                            </g>
                        </svg>

                        <!-- 2. O nosso jeito: Estrada de quadradinhos com 2 casas brancas e 1 bloco bicolor desviando -->
                        <svg
                            v-else-if="portal.slug === 'nosso-jeito'"
                            viewBox="0 0 280 240"
                            class="ed-portal-svg"
                            fill="none"
                            aria-hidden="true"
                        >
                            <line
                                x1="20"
                                y1="156"
                                x2="260"
                                y2="156"
                                stroke="var(--ec-line-soft)"
                                stroke-width="1"
                                stroke-dasharray="3 4"
                            />
                            <path
                                d="M254 152 L260 156 L254 160"
                                stroke="var(--ec-line-soft)"
                                stroke-width="1"
                                stroke-linecap="round"
                                stroke-linejoin="round"
                            />
                            <path
                                d="M125 147 C142 124 164 98 202 72"
                                stroke="var(--ec-purple)"
                                stroke-width="1.2"
                                stroke-dasharray="4 4"
                            />

                            <!-- Estrada contínua (cinza = outros sistemas; branco = casas da estrada) -->
                            <g stroke="var(--ec-line)" stroke-width="1.05">
                                <rect x="20" y="147" width="18" height="18" rx="1.5" fill="var(--ec-slate)" />
                                <rect x="44" y="147" width="18" height="18" rx="1.5" fill="var(--ec-card)" />
                                <rect x="68" y="147" width="18" height="18" rx="1.5" fill="var(--ec-slate)" />
                                <rect x="92" y="147" width="18" height="18" rx="1.5" fill="var(--ec-slate)" />
                                <rect
                                    x="116"
                                    y="147"
                                    width="18"
                                    height="18"
                                    rx="1.5"
                                    fill="var(--ec-bg)"
                                    stroke="var(--ec-line-soft)"
                                    stroke-dasharray="2.5 2.5"
                                />
                                <rect x="140" y="147" width="18" height="18" rx="1.5" fill="var(--ec-slate)" />
                                <rect x="164" y="147" width="18" height="18" rx="1.5" fill="var(--ec-slate)" />
                                <rect x="188" y="147" width="18" height="18" rx="1.5" fill="var(--ec-card)" />
                                <rect x="212" y="147" width="18" height="18" rx="1.5" fill="var(--ec-slate)" />
                                <rect x="236" y="147" width="18" height="18" rx="1.5" fill="var(--ec-slate)" />
                            </g>

                            <!-- Bloco bicolor (Roxo + Sálvia) desviando -->
                            <g class="ed-svg-float">
                                <rect
                                    x="196"
                                    y="52"
                                    width="28"
                                    height="28"
                                    rx="2"
                                    fill="var(--ec-sage)"
                                    stroke="var(--ec-line)"
                                    stroke-width="1.25"
                                />
                                <path
                                    d="M196 54 C196 52.9 196.9 52 198 52 H222 C223.1 52 224 52.9 224 54 V80 L196 52 Z"
                                    fill="var(--ec-purple)"
                                    stroke="var(--ec-line)"
                                    stroke-width="1.2"
                                    stroke-linejoin="round"
                                />
                                <path
                                    d="M229 47 L237 47 L237 55"
                                    stroke="var(--ec-line)"
                                    stroke-width="1.2"
                                    stroke-linecap="square"
                                />
                            </g>
                        </svg>

                        <!-- 3. Só no EduClick: Duas janelinhas sobrepostas (Controle de Evento + Disparo de Faixa) -->
                        <div
                            v-else-if="portal.slug === 'so-no-educlick'"
                            class="ed-portal-dual-wrap"
                            aria-hidden="true"
                        >
                            <div class="ed-mini-stage-win">
                                <div class="ed-mini-stage-head">
                                    <span
                                        class="ed-home-mono text-[8.5px] uppercase font-semibold truncate"
                                        style="color: var(--ec-purple)"
                                    >
                                        ETAPA 02 / 04 · AUDITÓRIO
                                    </span>
                                    <span class="ed-mini-live-pill ed-home-mono">
                                        NO AR
                                    </span>
                                </div>

                                <div class="ed-mini-stage-body">
                                    <div class="flex items-baseline justify-between gap-2">
                                        <span
                                            class="ed-home-mono text-[8px] uppercase"
                                            style="color: var(--ec-ink-muted)"
                                        >
                                            CRONÔMETRO
                                        </span>
                                        <span
                                            class="ed-home-mono text-[18px] font-bold leading-none tabular-nums"
                                            style="color: var(--ec-ink)"
                                        >
                                            18:45
                                        </span>
                                    </div>
                                    <div class="grid grid-cols-2 gap-1.5 mt-1.5">
                                        <span class="ed-mini-btn ed-mini-btn--dark ed-home-mono">
                                            PAUSAR
                                        </span>
                                        <span class="ed-mini-btn ed-home-mono">
                                            +5 MIN
                                        </span>
                                    </div>
                                    <div class="ed-mini-next ed-home-mono">
                                        PRÓXIMA ETAPA ›
                                    </div>
                                </div>
                            </div>

                            <div class="ed-mini-audio-win">
                                <div class="flex items-center justify-between gap-2">
                                    <span
                                        class="ed-home-mono text-[9px] uppercase"
                                        style="color: var(--ec-ink-soft)"
                                    >
                                        FAIXA #03
                                    </span>
                                    <span class="ed-mini-time-tag ed-home-mono tabular-nums">
                                        04:18
                                    </span>
                                </div>

                                <div class="ed-mini-wave">
                                    <span class="ed-wave-bars">
                                        <i style="height: 8px" />
                                        <i style="height: 14px" />
                                        <i style="height: 6px" />
                                        <i class="ed-wave-bar--accent" style="height: 17px" />
                                        <i style="height: 12px" />
                                        <i style="height: 9px" />
                                    </span>
                                    <span
                                        class="ed-home-mono text-[9px]"
                                        style="color: var(--ec-ink-soft)"
                                    >
                                        .wav
                                    </span>
                                </div>

                                <div class="ed-mini-trigger ed-home-mono">
                                    <span>▶</span>
                                    <span>Disparar faixa</span>
                                </div>
                            </div>
                        </div>

                        <!-- 4. Sob medida: Contorno assimétrico com cotas e peças encaixando -->
                        <svg
                            v-else
                            viewBox="0 0 280 240"
                            class="ed-portal-svg"
                            fill="none"
                            aria-hidden="true"
                        >
                            <g stroke="var(--ec-line-soft)" stroke-width="0.9">
                                <line x1="42" y1="68" x2="42" y2="190" />
                                <line x1="38" y1="68" x2="46" y2="68" />
                                <line x1="38" y1="190" x2="46" y2="190" />
                                <line x1="58" y1="206" x2="222" y2="206" />
                                <line x1="58" y1="202" x2="58" y2="210" />
                                <line x1="222" y1="202" x2="222" y2="210" />
                            </g>

                            <path
                                d="M58 68 H138 V108 H180 V148 H222 V190 H58 Z"
                                fill="var(--ec-bg)"
                                stroke="var(--ec-line)"
                                stroke-width="1"
                                stroke-dasharray="3 3"
                            />

                            <g stroke="var(--ec-line)" stroke-width="1.15">
                                <rect x="62" y="152" width="74" height="34" rx="2" fill="var(--ec-sage)" />
                                <rect x="140" y="152" width="38" height="34" rx="2" fill="var(--ec-sage-mid)" />
                                <rect x="182" y="152" width="36" height="34" rx="2" fill="var(--ec-card)" />
                                <rect x="62" y="112" width="36" height="36" rx="2" fill="var(--ec-lilac)" />
                                <rect x="102" y="112" width="74" height="36" rx="2" fill="var(--ec-lilac-soft)" />
                                <rect x="62" y="72" width="36" height="36" rx="2" fill="var(--ec-purple)" />
                                <rect x="75" y="85" width="10" height="10" fill="var(--ec-sage)" stroke="none" />
                            </g>

                            <rect
                                x="102"
                                y="72"
                                width="34"
                                height="36"
                                rx="2"
                                fill="none"
                                stroke="var(--ec-purple)"
                                stroke-width="1.1"
                                stroke-dasharray="3 3"
                            />

                            <line
                                x1="119"
                                y1="54"
                                x2="119"
                                y2="70"
                                stroke="var(--ec-purple)"
                                stroke-width="1.1"
                                stroke-dasharray="2.5 2.5"
                            />

                            <g class="ed-svg-float">
                                <rect
                                    x="102"
                                    y="20"
                                    width="34"
                                    height="34"
                                    rx="2"
                                    fill="var(--ec-yellow)"
                                    stroke="var(--ec-line)"
                                    stroke-width="1.2"
                                />
                                <path
                                    d="M119 32 V42 M114 37 H124"
                                    stroke="var(--ec-line)"
                                    stroke-width="1.2"
                                    stroke-linecap="square"
                                />
                            </g>

                            <text
                                x="140"
                                y="220"
                                text-anchor="middle"
                                fill="var(--ec-ink-muted)"
                                font-size="9"
                                font-family="Geist Mono, monospace"
                            >
                                casa/0 · sob medida
                            </text>
                        </svg>
                        </div>
                    </div>
                </button>
            </main>
        </div>

        <!-- Camada sobreposta instantânea (modal full-viewport sobre a capa viva) -->
        <Transition name="ec-sheet">
            <div
                v-if="activeOverlay"
                class="ed-overlay-layer"
                role="dialog"
                aria-modal="true"
                :aria-label="
                    activePortalPage
                        ? activePortalPage.title
                        : activeOverlay === 'sp-escola-de-danca'
                          ? 'SP Escola de Dança'
                          : 'Contato'
                "
            >
                <LandingInstitucionalEduclickSubpageShell
                    v-if="activePortalPage"
                    :page="activePortalPage"
                    as-overlay
                    @close="closeOverlay"
                    @select-portal="openPortal"
                    @open-contato="openContato"
                >
                    <template #extra="{ activeItem }">
                        <div
                            v-if="
                                activePortalPage.slug === 'sob-medida' &&
                                activeItem.letter === 'C'
                            "
                            class="pt-1"
                        >
                            <button
                                type="button"
                                class="ed-home-slash-btn"
                                @click="openCaseSped"
                            >
                                <span
                                    class="ed-home-slash-prefix"
                                    aria-hidden="true"
                                    >/</span
                                >
                                <span class="ed-home-slash-label">
                                    Ler o relato completo da SP Escola de Dança
                                </span>
                            </button>
                        </div>
                    </template>
                </LandingInstitucionalEduclickSubpageShell>
                <LandingInstitucionalEduclickCaseSpedSheet
                    v-else-if="activeOverlay === 'sp-escola-de-danca'"
                    as-overlay
                    @back="openPortal('sob-medida')"
                    @close="closeOverlay"
                    @open-contato="openContato"
                />
                <LandingInstitucionalEduclickContatoSheet
                    v-else-if="activeOverlay === 'contato'"
                    as-overlay
                    @close="closeOverlay"
                />
            </div>
        </Transition>
    </div>
</template>

<style scoped>
.ed-home-cover {
    position: relative;
    width: 100%;
    min-height: 100dvh;
    display: flex;
    flex-direction: column;
}

.ed-home-canvas {
    position: relative;
    z-index: 1;
    width: 100%;
    max-width: 1480px;
    margin: 0 auto;
    padding: 16px 18px 22px;
    flex: 1;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
    gap: 18px;
}

@media (min-width: 1024px) {
    .ed-home-cover {
        height: 100dvh;
        overflow: hidden;
    }

    .ed-home-canvas {
        padding: 26px 36px 32px;
        gap: 20px;
    }
}

/* Camada modal sobreposta sobre a capa */
.ed-overlay-layer {
    position: fixed;
    inset: 0;
    z-index: 50;
    overflow-y: auto;
    background-color: var(--ec-bg);
}

.ec-sheet-enter-active,
.ec-sheet-leave-active {
    transition:
        opacity 180ms ease-out,
        transform 200ms cubic-bezier(0.22, 1, 0.36, 1);
}

.ec-sheet-enter-from,
.ec-sheet-leave-to {
    opacity: 0;
    transform: translateY(14px);
}

/* Faixa Superior: 2 colunas compactas no mobile (estilo editorial) e 4 no desktop */
.ed-home-top {
    position: relative;
    display: grid;
    grid-template-columns: minmax(0, 1fr) minmax(0, 1.35fr);
    gap: 14px 14px;
    align-items: start;
    animation: edRiseIn 0.55s cubic-bezier(0.16, 1, 0.3, 1) both;
}

@media (min-width: 1024px) {
    .ed-home-top {
        grid-template-columns: repeat(4, minmax(0, 1fr));
        gap: 22px;
        padding-right: 52px;
        align-items: start;
    }
}

/* Coluna 1: Bloco Retangular com Logo */
.ed-top-col1 {
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    gap: 6px;
}

.ed-logo-rect {
    width: auto;
    height: auto;
    padding: 12px 14px;
    background-color: var(--ec-sage);
    border: 1px solid var(--ec-line);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    transition: transform 150ms ease-out;
}

@media (min-width: 1024px) {
    .ed-logo-rect {
        min-width: 184px;
        height: 76px;
        padding: 16px 24px;
    }
}

.ed-logo-rect:hover {
    transform: translateY(-2px);
}

.ed-logo-rect-img {
    width: 96px;
    height: auto;
    max-width: 100%;
    object-fit: contain;
    display: block;
    filter: brightness(0.14);
}

@media (min-width: 1024px) {
    .ed-logo-rect-img {
        width: auto;
        height: 30px;
    }
}

.ed-logo-caption {
    font-size: 10px;
    letter-spacing: 0.03em;
    color: var(--ec-ink-soft);
}

@media (min-width: 1024px) {
    .ed-logo-caption {
        font-size: 11px;
        letter-spacing: 0.04em;
    }
}

/* Coluna 2: Tag stack */
.ed-top-col2 {
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    gap: 12px;
}

@media (min-width: 1024px) {
    .ed-top-col2 {
        gap: 24px;
    }
}

.ed-mini-slash {
    width: 24px;
    height: 24px;
    border: 1px solid var(--ec-line-violet);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    font-family: var(--ec-font-mono);
    font-size: 12px;
    color: var(--ec-purple);
}

@media (min-width: 1024px) {
    .ed-mini-slash {
        width: 28px;
        height: 28px;
        font-size: 13px;
    }
}

.ed-tag-stack {
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    gap: 3px;
}

.ed-tag-block {
    display: inline-flex;
    align-items: center;
    padding: 3px 7px;
    font-size: 11px;
    font-weight: 500;
    line-height: 1.2;
    color: var(--ec-ink);
}

@media (min-width: 1024px) {
    .ed-tag-block {
        padding: 4px 9px;
        font-size: 13px;
    }
}

.ed-tag-block--lilac {
    background-color: var(--ec-lilac);
}

.ed-tag-block--sage {
    background-color: var(--ec-sage);
}

/* Colunas 3 e 4: Título Colagem + Atalhos (no mobile fica na col 2 abaixo das tags) */
.ed-top-col34 {
    grid-column: 2;
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    gap: 12px;
}

@media (min-width: 1024px) {
    .ed-top-col34 {
        grid-column: span 2 / span 2;
        gap: 38px;
    }
}

.ed-collage-title {
    margin: 0;
    display: flex;
    flex-direction: column;
    gap: 4px;
    font-size: clamp(28px, 8vw, 72px);
    line-height: 0.96;
    color: var(--ec-ink);
}

.ed-collage-line {
    display: inline-flex;
    align-items: baseline;
    flex-wrap: nowrap;
}

.ed-letter-box {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    padding: 0 3px;
    min-width: 0.48em;
    transition:
        background-color 360ms ease-in-out,
        transform 180ms cubic-bezier(0.16, 1, 0.3, 1);
}

.ed-letter-interactive {
    cursor: default;
}

.ed-letter-interactive:hover {
    transform: translateY(-4px) rotate(-1.5deg);
}

.ed-letter-box--slate {
    background-color: var(--ec-slate);
}

.ed-letter-box--outline {
    background-color: rgba(159, 169, 185, 0.35);
    border: 1px solid rgba(20, 23, 31, 0.35);
}

.ed-letter-box--blink {
    box-shadow: inset 0 0 0 1px rgba(20, 23, 31, 0.12);
}

.ed-letter-space {
    display: inline-block;
    width: 0.24em;
}

.ed-top-links {
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    gap: 5px;
}

@media (max-width: 1023px) {
    .ed-slash-desktop-only {
        display: none;
    }
}

@media (min-width: 1024px) {
    .ed-top-links {
        width: 100%;
        display: grid;
        grid-template-columns: repeat(2, minmax(0, 1fr));
        gap: 22px;
    }

    .ed-top-links > * {
        justify-self: start;
    }
}

/* Barra de ícones: no mobile compacta embaixo do logo na col 1; no desktop barra vertical à direita */
.ed-rail-icons {
    grid-column: 1;
    grid-row: 2;
    align-self: end;
    justify-self: start;
    display: flex;
    flex-direction: row;
    border: 1px solid var(--ec-line-soft);
    background-color: rgba(255, 255, 255, 0.45);
}

@media (min-width: 1024px) {
    .ed-rail-icons {
        position: absolute;
        top: 0;
        right: 0;
        flex-direction: column;
    }
}

.ed-rail-btn {
    width: 28px;
    height: 28px;
    display: inline-flex;
    align-items: center;
    justify-content: center;
    color: var(--ec-ink-soft);
    background: transparent;
    border: none;
    border-right: 1px solid var(--ec-line-soft);
    text-decoration: none;
    cursor: pointer;
    transition:
        background-color 130ms ease-out,
        color 130ms ease-out;
}

@media (min-width: 1024px) {
    .ed-rail-btn {
        width: 34px;
        height: 34px;
    }
}

.ed-rail-btn:last-child {
    border-right: none;
}

@media (min-width: 1024px) {
    .ed-rail-btn {
        border-right: none;
        border-bottom: 1px solid var(--ec-line-soft);
    }

    .ed-rail-btn:last-child {
        border-bottom: none;
    }
}

.ed-rail-btn:hover {
    background-color: var(--ec-sage);
    color: var(--ec-ink);
}

/* Os 4 Portais Inferiores: grade 2x2 no mobile (todos visíveis) e 4 colunas no desktop */
.ed-home-portals {
    display: grid;
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: 12px;
}

@media (min-width: 1024px) {
    .ed-home-portals {
        grid-template-columns: repeat(4, minmax(0, 1fr));
        gap: 22px;
    }
}

.ed-portal-card {
    display: flex;
    flex-direction: column;
    gap: 6px;
    text-align: left;
    padding: 0;
    background: transparent;
    border: none;
    color: var(--ec-ink);
    cursor: pointer;
    animation: edRiseIn 0.58s cubic-bezier(0.16, 1, 0.3, 1) both;
    animation-delay: calc(90ms + var(--card-idx, 0) * 55ms);
}

@media (min-width: 1024px) {
    .ed-portal-card {
        gap: 10px;
    }
}

.ed-portal-heading {
    display: flex;
    align-items: baseline;
    gap: 5px;
    font-size: 16px;
    line-height: 1.25;
    color: var(--ec-ink);
    transition: color 140ms ease-out;
}

@media (min-width: 1024px) {
    .ed-portal-heading {
        gap: 8px;
        font-size: 21px;
    }
}

.ed-portal-num {
    font-variant-numeric: tabular-nums;
}

/* Efeito letter-roll em cascata no hover do título */
.ed-roll-word {
    display: inline-flex;
    overflow: hidden;
    line-height: 1.22;
}

.ed-roll-char {
    display: inline-block;
    text-shadow: 0 1.22em 0 var(--ec-purple);
    transition: transform 320ms cubic-bezier(0.16, 1, 0.3, 1);
    transition-delay: calc(var(--ci, 0) * 18ms);
}

.ed-portal-card:hover .ed-roll-char {
    transform: translateY(-1.22em);
}

/* Wrapper + 4 micro-alças vetoriais de prancheta nos cantos */
.ed-portal-frame-wrap {
    position: relative;
    width: 100%;
}

.ed-handle {
    position: absolute;
    width: 6px;
    height: 6px;
    background-color: var(--ec-card);
    border: 1px solid var(--ec-line);
    z-index: 3;
    pointer-events: none;
    transition:
        transform 200ms cubic-bezier(0.16, 1, 0.3, 1),
        background-color 180ms ease-out,
        border-color 180ms ease-out;
}

.ed-handle--tl {
    top: -3px;
    left: -3px;
}

.ed-handle--tr {
    top: -3px;
    right: -3px;
}

.ed-handle--bl {
    bottom: -3px;
    left: -3px;
}

.ed-handle--br {
    bottom: -3px;
    right: -3px;
}

.ed-portal-card:hover .ed-handle {
    background-color: var(--ec-purple);
    border-color: var(--ec-purple);
}

.ed-portal-card:hover .ed-handle--tl {
    transform: translate(-3px, -5px);
}

.ed-portal-card:hover .ed-handle--tr {
    transform: translate(3px, -5px);
}

.ed-portal-card:hover .ed-handle--bl {
    transform: translate(-3px, 1px);
}

.ed-portal-card:hover .ed-handle--br {
    transform: translate(3px, 1px);
}

@keyframes edRiseIn {
    from {
        opacity: 0;
        transform: translateY(10px);
    }
    to {
        opacity: 1;
        transform: translateY(0);
    }
}

@media (prefers-reduced-motion: reduce) {
    .ed-home-top,
    .ed-portal-card {
        animation: none;
    }

    .ed-roll-char {
        transition: none;
    }
}

.ed-portal-frame {
    position: relative;
    aspect-ratio: 1 / 1;
    width: 100%;
    border: 1px solid var(--ec-line);
    background-color: var(--ec-bg-deep);
    overflow: hidden;
    display: flex;
    align-items: center;
    justify-content: center;
    transition:
        background-color 180ms ease-out,
        transform 180ms ease-out,
        box-shadow 180ms ease-out;
}

@media (min-width: 1024px) {
    .ed-portal-frame {
        aspect-ratio: 1.12 / 1;
    }
}

.ed-portal-card:hover .ed-portal-frame {
    background-color: var(--ec-card);
    transform: translateY(-3px);
    box-shadow: 4px 4px 0 var(--ec-ink);
}

.ed-portal-card:hover .ed-portal-heading {
    color: var(--ec-purple);
}

.ed-portal-svg {
    width: 100%;
    height: 100%;
    display: block;
}

.ed-svg-float {
    transition: transform 260ms ease-out;
}

.ed-portal-card:hover .ed-svg-float {
    transform: translateY(-4px);
}

/* Duas janelinhas sobrepostas no card 3 */
.ed-portal-dual-wrap {
    position: relative;
    width: 100%;
    height: 100%;
    padding: 8px;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
}

@media (min-width: 640px) {
    .ed-portal-dual-wrap {
        padding: 16px;
    }
}

.ed-mini-stage-win {
    width: 92%;
    border: 1px solid var(--ec-line);
    border-radius: 3px;
    background-color: #ffffff;
    overflow: hidden;
    box-shadow: 2px 2px 0 rgba(27, 28, 26, 0.08);
    transition: transform 220ms ease-out;
}

@media (min-width: 640px) {
    .ed-mini-stage-win {
        width: 86%;
        box-shadow: 3px 3px 0 rgba(27, 28, 26, 0.08);
    }
}

.ed-mini-stage-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 4px;
    padding: 4px 6px;
    border-bottom: 1px solid var(--ec-line-soft);
    background-color: var(--ec-surface);
}

@media (min-width: 640px) {
    .ed-mini-stage-head {
        gap: 6px;
        padding: 6px 8px;
    }
}

.ed-mini-live-pill {
    padding: 1px 4px;
    font-size: 7px;
    background-color: var(--ec-sage);
    color: var(--ec-sage-deep);
    border: 1px solid var(--ec-sage-deep);
    flex-shrink: 0;
}

@media (min-width: 640px) {
    .ed-mini-live-pill {
        padding: 1px 5px;
        font-size: 8px;
    }
}

.ed-mini-stage-body {
    padding: 5px 6px;
    display: flex;
    flex-direction: column;
    gap: 3px;
}

@media (min-width: 640px) {
    .ed-mini-stage-body {
        padding: 8px;
        gap: 5px;
    }
}

.ed-mini-btn {
    padding: 2px 3px;
    font-size: 7px;
    text-align: center;
    border: 1px solid var(--ec-line);
    background-color: #ffffff;
    color: var(--ec-ink);
}

@media (min-width: 640px) {
    .ed-mini-btn {
        padding: 3px 4px;
        font-size: 8px;
    }
}

.ed-mini-btn--dark {
    background-color: var(--ec-ink);
    color: #ffffff;
}

.ed-mini-next {
    padding: 2px 4px;
    font-size: 7px;
    text-align: center;
    border: 1px dashed var(--ec-line-soft);
    color: var(--ec-ink-soft);
    background-color: var(--ec-bg);
}

@media (min-width: 640px) {
    .ed-mini-next {
        padding: 3px 6px;
        font-size: 8px;
    }
}

.ed-mini-audio-win {
    align-self: flex-end;
    width: 86%;
    margin-top: -12px;
    position: relative;
    z-index: 2;
    border: 1px solid var(--ec-line);
    border-radius: 3px;
    background-color: #ffffff;
    padding: 6px 7px;
    display: flex;
    flex-direction: column;
    gap: 4px;
    box-shadow: 3px 3px 0 rgba(27, 28, 26, 0.14);
    transition: transform 220ms ease-out;
}

@media (min-width: 640px) {
    .ed-mini-audio-win {
        width: 78%;
        margin-top: -18px;
        padding: 9px 10px;
        gap: 7px;
        box-shadow: 4px 4px 0 rgba(27, 28, 26, 0.14);
    }
}

.ed-portal-card:hover .ed-mini-stage-win {
    transform: translateY(-2px);
}

.ed-portal-card:hover .ed-mini-audio-win {
    transform: translate(-2px, -4px);
}

.ed-mini-time-tag {
    padding: 1px 6px;
    font-size: 9px;
    background-color: var(--ec-yellow);
    color: var(--ec-ink);
    border: 1px solid var(--ec-line);
}

.ed-mini-wave {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 4px 8px;
    border: 1px solid var(--ec-line-soft);
    background-color: var(--ec-bg);
}

.ed-wave-bars {
    display: inline-flex;
    align-items: center;
    gap: 3px;
    height: 18px;
}

.ed-wave-bars i {
    display: block;
    width: 3px;
    background-color: var(--ec-ink);
    font-style: normal;
}

.ed-wave-bars i.ed-wave-bar--accent {
    background-color: var(--ec-purple);
}

.ed-mini-trigger {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 5px;
    padding: 5px 8px;
    font-size: 9.5px;
    font-weight: 600;
    background-color: var(--ec-sage);
    color: var(--ec-ink);
    border: 1px solid var(--ec-line);
}
</style>
