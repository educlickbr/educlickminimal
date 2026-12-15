<script setup lang="ts">
import { computed, onBeforeUnmount, ref } from "vue";

// 01. Blueprint Atômico — alternar conexão do módulo compartilhado entre programas
const blueprintModules = ref([
    { id: "ext", label: "1º Ciclo · Extensão", alunos: 12, conectado: true },
    { id: "form", label: "3º Ciclo · Formação", alunos: 9, conectado: true },
    { id: "ofic", label: "Oficina de Férias", alunos: 7, conectado: false },
]);

const totalSalaCompartilhada = computed(() =>
    blueprintModules.value
        .filter((m) => m.conectado)
        .reduce((acc, m) => acc + m.alunos, 0),
);

function toggleBlueprintProgram(id: string) {
    const item = blueprintModules.value.find((m) => m.id === id);
    if (!item) return;
    item.conectado = !item.conectado;
}

// 02. Sala & PBL — chamada rápida com GPS + abono automático
const pblGroup = ref<"gt04" | "gt07">("gt04");
const attendanceList = ref([
    { id: "a1", nome: "Clara M.", status: "presente" as "presente" | "atestado" },
    { id: "a2", nome: "João P.", status: "presente" as "presente" | "atestado" },
    { id: "a3", nome: "Lia R.", status: "atestado" as "presente" | "atestado" },
]);

const attendancePercent = computed(() => {
    const valid = attendanceList.value.length;
    return valid > 0 ? "100%" : "0%";
});

function toggleStudentStatus(id: string) {
    const student = attendanceList.value.find((s) => s.id === id);
    if (!student) return;
    student.status = student.status === "presente" ? "atestado" : "presente";
}

// 03. Palco & Evento Ao Vivo — cronômetro regressivo real + disparo de cue/fade
const stageSeconds = ref(258); // 04:18
const stageRunning = ref(false);
const delayMinutes = ref(0);
const cueActive = ref(false);
let stageInterval: ReturnType<typeof setInterval> | null = null;

const formattedStageTimer = computed(() => {
    const mins = Math.floor(stageSeconds.value / 60);
    const secs = stageSeconds.value % 60;
    return `${String(mins).padStart(2, "0")}:${String(secs).padStart(2, "0")}`;
});

function toggleStageTimer() {
    if (stageRunning.value) {
        stageRunning.value = false;
        if (stageInterval) {
            clearInterval(stageInterval);
            stageInterval = null;
        }
        return;
    }
    stageRunning.value = true;
    stageInterval = setInterval(() => {
        if (stageSeconds.value > 0) {
            stageSeconds.value -= 1;
        } else {
            stageSeconds.value = 258;
        }
    }, 1000);
}

function addStageDelay() {
    delayMinutes.value = delayMinutes.value >= 5 ? 0 : delayMinutes.value + 1;
}

function triggerAudioCue() {
    cueActive.value = !cueActive.value;
}

onBeforeUnmount(() => {
    if (stageInterval) {
        clearInterval(stageInterval);
        stageInterval = null;
    }
});

// 04. Estoque & Cultura — controle de brindes e escala por turno
const stockCount = ref(48);
const activeShift = ref<"tarde" | "noite">("noite");

const shiftStaff = computed(() =>
    activeShift.value === "noite"
        ? { label: "Turno Noite", count: 6, frentes: "Bilheteria · Palco · Café" }
        : { label: "Turno Tarde", count: 4, frentes: "Montagem · Som · Apoio" },
);

function adjustStock(delta: number) {
    stockCount.value = Math.max(0, Math.min(99, stockCount.value + delta));
}
</script>

<template>
    <section
        id="vitrine"
        class="px-4 sm:px-8 py-14 sm:py-20 border-b"
        style="border-color: var(--ed-outline-variant)"
    >
        <div class="max-w-7xl mx-auto flex flex-col gap-8">
            <!-- Cabeçalho da Vitrine -->
            <div
                class="flex flex-col md:flex-row md:items-end justify-between gap-4"
            >
                <div class="max-w-2xl">
                    <span
                        class="ed-label-sm uppercase inline-block mb-2"
                        style="color: var(--ed-secondary)"
                    >
                        / QUATRO MUNDOS INTERATIVOS
                    </span>
                    <h2
                        class="ed-font-headline text-2xl sm:text-3xl leading-[1.14]"
                        style="color: var(--ed-on-surface)"
                    >
                        Da sala de ensaio ao palco principal — clique e teste os
                        blocos.
                    </h2>
                </div>
                <span
                    class="ed-label-sm uppercase shrink-0"
                    style="color: var(--ed-outline)"
                >
                    MICRO-TELAS VIVAS · 01 — 04
                </span>
            </div>

            <!-- Grid Editorial 4 Colunas com borda fina contínua (inspiração Pond) -->
            <div
                class="ed-vitrine-grid grid grid-cols-1 md:grid-cols-2 xl:grid-cols-4"
            >
                <!-- 01. Blueprint Atômico -->
                <article class="ed-vitrine-col">
                    <div class="flex items-center justify-between gap-2">
                        <h3
                            class="ed-label-md uppercase font-semibold"
                            style="color: var(--ed-on-surface)"
                        >
                            <span
                                class="tabular-nums"
                                style="color: var(--ed-secondary)"
                                >01.</span
                            >
                            Blueprint Atômico
                        </h3>
                        <span
                            class="ed-label-sm tabular-nums"
                            style="color: var(--ed-outline)"
                        >
                            {{ totalSalaCompartilhada }} ALUNOS
                        </span>
                    </div>

                    <div class="ed-micro-window">
                        <div class="ed-micro-bar">
                            <span class="ed-label-sm uppercase">
                                Módulo: Roteiro
                            </span>
                            <span class="ed-micro-dot" aria-hidden="true" />
                        </div>

                        <div class="p-3 flex flex-col gap-2 flex-1">
                            <button
                                v-for="prog in blueprintModules"
                                :key="prog.id"
                                type="button"
                                class="ed-micro-toggle"
                                :class="{
                                    'ed-micro-toggle--on': prog.conectado,
                                }"
                                :aria-pressed="prog.conectado"
                                @click="toggleBlueprintProgram(prog.id)"
                            >
                                <span class="text-xs font-medium truncate">
                                    {{ prog.label }}
                                </span>
                                <span
                                    class="ed-label-sm tabular-nums shrink-0"
                                >
                                    {{ prog.conectado ? `+${prog.alunos}` : "OFF" }}
                                </span>
                            </button>
                        </div>
                    </div>

                    <p
                        class="text-xs leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Conecte o mesmo módulo a programas e ciclos distintos na
                        mesma sala sem duplicar cadastros.
                    </p>
                </article>

                <!-- 02. Sala & PBL -->
                <article class="ed-vitrine-col">
                    <div class="flex items-center justify-between gap-2">
                        <h3
                            class="ed-label-md uppercase font-semibold"
                            style="color: var(--ed-on-surface)"
                        >
                            <span
                                class="tabular-nums"
                                style="color: var(--ed-secondary)"
                                >02.</span
                            >
                            Sala &amp; PBL
                        </h3>
                        <span
                            class="ed-label-sm tabular-nums"
                            style="color: var(--ed-success)"
                        >
                            GPS · {{ attendancePercent }}
                        </span>
                    </div>

                    <div class="ed-micro-window">
                        <div class="ed-micro-bar">
                            <div class="flex items-center gap-1">
                                <button
                                    type="button"
                                    class="ed-micro-chip"
                                    :class="{
                                        'ed-micro-chip--on': pblGroup === 'gt04',
                                    }"
                                    @click="pblGroup = 'gt04'"
                                >
                                    GT #04
                                </button>
                                <button
                                    type="button"
                                    class="ed-micro-chip"
                                    :class="{
                                        'ed-micro-chip--on': pblGroup === 'gt07',
                                    }"
                                    @click="pblGroup = 'gt07'"
                                >
                                    GT #07
                                </button>
                            </div>
                            <span
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-outline)"
                            >
                                {{ pblGroup === "gt04" ? "LAB" : "MOSTRA" }}
                            </span>
                        </div>

                        <div class="p-3 flex flex-col gap-2 flex-1">
                            <button
                                v-for="st in attendanceList"
                                :key="st.id"
                                type="button"
                                class="ed-micro-row-btn"
                                @click="toggleStudentStatus(st.id)"
                            >
                                <span
                                    class="text-xs font-medium"
                                    style="color: var(--ed-on-surface)"
                                >
                                    {{ st.nome }}
                                </span>
                                <EdStatusPill
                                    :label="
                                        st.status === 'presente'
                                            ? 'GPS OK'
                                            : 'ABONO AUTO'
                                    "
                                    :variant="
                                        st.status === 'presente'
                                            ? 'success'
                                            : 'warning'
                                    "
                                />
                            </button>
                        </div>
                    </div>

                    <p
                        class="text-xs leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Chamada com geolocalização, abono automático de
                        atestados e grupos de trabalho não-hierárquicos.
                    </p>
                </article>

                <!-- 03. Palco & Evento Ao Vivo -->
                <article class="ed-vitrine-col">
                    <div class="flex items-center justify-between gap-2">
                        <h3
                            class="ed-label-md uppercase font-semibold"
                            style="color: var(--ed-on-surface)"
                        >
                            <span
                                class="tabular-nums"
                                style="color: var(--ed-secondary)"
                                >03.</span
                            >
                            Palco &amp; Ao Vivo
                        </h3>
                        <span
                            class="ed-label-sm uppercase tabular-nums"
                            style="color: var(--ed-secondary)"
                        >
                            {{ delayMinutes > 0 ? `+0${delayMinutes}m` : "NO HORÁRIO" }}
                        </span>
                    </div>

                    <div class="ed-micro-window">
                        <div class="ed-micro-bar">
                            <span class="ed-label-sm uppercase">
                                Mesa · Bloco 03
                            </span>
                            <button
                                type="button"
                                class="ed-micro-chip"
                                @click="addStageDelay"
                            >
                                +1m atraso
                            </button>
                        </div>

                        <div
                            class="p-3 flex flex-col justify-between gap-2.5 flex-1"
                        >
                            <div class="flex items-center justify-between gap-2">
                                <span
                                    class="ed-font-headline text-2xl leading-none tabular-nums"
                                    style="color: var(--ed-on-surface)"
                                >
                                    {{ formattedStageTimer }}
                                </span>
                                <button
                                    type="button"
                                    class="ed-micro-action"
                                    :aria-label="
                                        stageRunning
                                            ? 'Pausar cronômetro'
                                            : 'Iniciar cronômetro'
                                    "
                                    @click="toggleStageTimer"
                                >
                                    <Icon
                                        :name="
                                            stageRunning
                                                ? 'ph:pause-bold'
                                                : 'ph:play-bold'
                                        "
                                        class="w-3.5 h-3.5"
                                    />
                                    <span class="ed-label-sm uppercase">
                                        {{ stageRunning ? "Pausar" : "Rodar" }}
                                    </span>
                                </button>
                            </div>

                            <button
                                type="button"
                                class="ed-cue-btn"
                                :class="{ 'ed-cue-btn--active': cueActive }"
                                :aria-pressed="cueActive"
                                @click="triggerAudioCue"
                            >
                                <span class="inline-flex items-center gap-1.5 min-w-0">
                                    <Icon
                                        :name="
                                            cueActive
                                                ? 'ph:waveform-bold'
                                                : 'ph:speaker-high-bold'
                                        "
                                        class="w-3.5 h-3.5 shrink-0"
                                    />
                                    <span class="text-xs font-medium truncate">
                                        Trilha_Abertura.wav
                                    </span>
                                </span>
                                <span class="ed-label-sm uppercase shrink-0">
                                    {{ cueActive ? "FADE ON" : "DISPARAR" }}
                                </span>
                            </button>
                        </div>
                    </div>

                    <p
                        class="text-xs leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Mesa de operação real com cronômetro regressivo,
                        recálculo de atraso e disparo de áudio com fade.
                    </p>
                </article>

                <!-- 04. Estoque & Cultura -->
                <article class="ed-vitrine-col">
                    <div class="flex items-center justify-between gap-2">
                        <h3
                            class="ed-label-md uppercase font-semibold"
                            style="color: var(--ed-on-surface)"
                        >
                            <span
                                class="tabular-nums"
                                style="color: var(--ed-secondary)"
                                >04.</span
                            >
                            Estoque &amp; Cultura
                        </h3>
                        <span
                            class="ed-label-sm tabular-nums"
                            style="color: var(--ed-outline)"
                        >
                            {{ shiftStaff.count }} EQUIPE
                        </span>
                    </div>

                    <div class="ed-micro-window">
                        <div class="ed-micro-bar">
                            <span class="ed-label-sm uppercase">
                                Festival de Inverno
                            </span>
                            <button
                                type="button"
                                class="ed-micro-chip ed-micro-chip--on"
                                @click="
                                    activeShift =
                                        activeShift === 'noite'
                                            ? 'tarde'
                                            : 'noite'
                                "
                            >
                                {{ activeShift === "noite" ? "Noite" : "Tarde" }}
                            </button>
                        </div>

                        <div
                            class="p-3 flex flex-col justify-between gap-2.5 flex-1"
                        >
                            <div
                                class="flex items-center justify-between gap-2 pb-2 border-b"
                                style="border-color: var(--ed-outline-variant)"
                            >
                                <div class="min-w-0">
                                    <span
                                        class="ed-label-sm uppercase block"
                                        style="color: var(--ed-outline)"
                                    >
                                        BRINDES · KITS
                                    </span>
                                    <span
                                        class="ed-font-headline text-xl leading-tight tabular-nums"
                                        style="color: var(--ed-on-surface)"
                                    >
                                        {{ stockCount }} un.
                                    </span>
                                </div>
                                <div class="flex items-center gap-1">
                                    <button
                                        type="button"
                                        class="ed-stock-btn"
                                        aria-label="Baixar uma unidade"
                                        @click="adjustStock(-1)"
                                    >
                                        −
                                    </button>
                                    <button
                                        type="button"
                                        class="ed-stock-btn"
                                        aria-label="Repor uma unidade"
                                        @click="adjustStock(1)"
                                    >
                                        +
                                    </button>
                                </div>
                            </div>

                            <div class="flex flex-col gap-0.5">
                                <span
                                    class="text-xs font-semibold"
                                    style="color: var(--ed-on-surface)"
                                >
                                    {{ shiftStaff.label }} ·
                                    {{ shiftStaff.count }} escalados
                                </span>
                                <span
                                    class="text-[11px] truncate"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    {{ shiftStaff.frentes }}
                                </span>
                            </div>
                        </div>
                    </div>

                    <p
                        class="text-xs leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Controle de brindes, insumos, vendas e escala de
                        colaboradores por turno integrados ao evento.
                    </p>
                </article>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ed-vitrine-grid {
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
}

.ed-vitrine-col {
    display: flex;
    flex-direction: column;
    gap: 14px;
    padding: 20px;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-vitrine-col:last-child {
    border-bottom: none;
}

@media (min-width: 768px) {
    .ed-vitrine-col {
        border-right: 1px solid var(--ed-outline-variant);
    }

    .ed-vitrine-col:nth-child(2n) {
        border-right: none;
    }

    .ed-vitrine-col:nth-last-child(-n + 2) {
        border-bottom: none;
    }
}

@media (min-width: 1280px) {
    .ed-vitrine-col {
        border-bottom: none;
        border-right: 1px solid var(--ed-outline-variant);
    }

    .ed-vitrine-col:nth-child(2n) {
        border-right: 1px solid var(--ed-outline-variant);
    }

    .ed-vitrine-col:last-child {
        border-right: none;
    }
}

.ed-micro-window {
    display: flex;
    flex-direction: column;
    min-height: 162px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-lowest);
    overflow: hidden;
}

.ed-micro-bar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    padding: 7px 10px;
    background-color: var(--ed-surface-low);
    border-bottom: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-micro-dot {
    width: 7px;
    height: 7px;
    border-radius: 9999px;
    background-color: var(--ed-secondary);
}

.ed-micro-toggle {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    width: 100%;
    padding: 6px 9px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition:
        border-color 120ms ease-out,
        background-color 120ms ease-out,
        color 120ms ease-out;
}

.ed-micro-toggle--on {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-micro-chip {
    padding: 2px 7px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface-variant);
    font-family: var(--ed-font-mono);
    font-size: 10px;
    text-transform: uppercase;
    cursor: pointer;
    transition:
        border-color 120ms ease-out,
        background-color 120ms ease-out,
        color 120ms ease-out;
}

.ed-micro-chip--on {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-micro-row-btn {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    width: 100%;
    padding: 5px 8px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    cursor: pointer;
    transition: border-color 120ms ease-out;
}

.ed-micro-row-btn:hover {
    border-color: var(--ed-secondary);
}

.ed-micro-action {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    padding: 6px 10px;
    border-radius: 4px;
    border: 1px solid var(--ed-border-strong);
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
    cursor: pointer;
    transition: background-color 120ms ease-out;
}

.ed-micro-action:hover {
    background-color: var(--ed-secondary);
    border-color: var(--ed-secondary);
    color: var(--ed-on-secondary);
}

.ed-cue-btn {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    width: 100%;
    padding: 8px 10px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition:
        border-color 120ms ease-out,
        background-color 120ms ease-out,
        color 120ms ease-out;
}

.ed-cue-btn--active {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-stock-btn {
    width: 28px;
    height: 28px;
    border-radius: 2px;
    border: 1px solid var(--ed-border-strong);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface);
    font-family: var(--ed-font-mono);
    font-size: 14px;
    font-weight: 600;
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    transition:
        border-color 120ms ease-out,
        background-color 120ms ease-out;
}

.ed-stock-btn:hover {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}
</style>
