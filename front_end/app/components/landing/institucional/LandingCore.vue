<script setup lang="ts">
const blueprintLevels = [
    {
        code: "01",
        name: "Área",
        example: "Artes Cênicas, Dança, Música, Audiovisual",
        icon: "ph:compass-bold",
    },
    {
        code: "02",
        name: "Componente",
        example: "A unidade de estudo ou prática (ex: Iluminação, Roteiro)",
        icon: "ph:cube-bold",
    },
    {
        code: "03",
        name: "Módulo",
        example: "Agrupamento reutilizável com carga horária",
        icon: "ph:stack-bold",
    },
    {
        code: "04",
        name: "Curso",
        example: "Trilha livre ou encadeada de módulos",
        icon: "ph:git-branch-bold",
    },
];

const liveLevels = [
    {
        code: "05",
        name: "Ciclo (Turma)",
        example: "A sala acontecendo no tempo, com horários, espaços e docentes",
        icon: "ph:calendar-check-bold",
    },
    {
        code: "06",
        name: "Programa",
        example: "O pacote comercial, edital ou matrícula do estudante",
        icon: "ph:ticket-bold",
    },
];
</script>

<template>
    <section
        id="arquitetura"
        class="px-4 sm:px-8 py-16 sm:py-24 border-b"
        style="border-color: var(--ed-outline-variant)"
    >
        <div class="max-w-7xl mx-auto flex flex-col gap-10 sm:gap-12">
            <!-- Header -->
            <div
                class="flex flex-col md:flex-row md:items-end justify-between gap-4"
            >
                <div class="max-w-3xl">
                    <span
                        class="ed-label-sm uppercase inline-block mb-3"
                        style="color: var(--ed-secondary)"
                    >
                        02 / ARQUITETURA ATÔMICA
                    </span>
                    <h2
                        class="ed-font-headline text-2xl sm:text-4xl leading-[1.12] mb-3"
                        style="color: var(--ed-on-surface)"
                    >
                        Crie um módulo uma vez. Combine em programas livres ou
                        seriados.
                    </h2>
                    <p
                        class="text-sm sm:text-base leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        O EduClick separa o
                        <strong
                            class="font-semibold"
                            style="color: var(--ed-on-surface)"
                        >
                            Blueprint
                        </strong>
                        (o gabarito pedagógico da instituição) da
                        <strong
                            class="font-semibold"
                            style="color: var(--ed-on-surface)"
                        >
                            Oferta Viva
                        </strong>
                        (as turmas acontecendo no tempo).
                    </p>
                </div>
                <span
                    class="ed-label-sm uppercase shrink-0"
                    style="color: var(--ed-outline)"
                >
                    6 NÍVEIS MODULARES
                </span>
            </div>

            <!-- Diagrama Visual em 6 Níveis: Blueprint (01–04) + Oferta Viva (05–06) -->
            <div class="grid grid-cols-1 lg:grid-cols-12 gap-5">
                <!-- Banda 1: Blueprint (01–04) -->
                <div class="lg:col-span-8 ed-layer-frame">
                    <div class="ed-layer-head">
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface)"
                        >
                            / CAMADA 01 · BLUEPRINT (GABARITO PEDAGÓGICO)
                        </span>
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-outline)"
                        >
                            REUTILIZÁVEL
                        </span>
                    </div>

                    <div
                        class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 ed-layer-grid"
                    >
                        <article
                            v-for="lvl in blueprintLevels"
                            :key="lvl.code"
                            class="ed-level-cell"
                        >
                            <div class="flex items-center justify-between gap-2">
                                <span
                                    class="ed-level-num ed-label-sm tabular-nums"
                                >
                                    {{ lvl.code }}
                                </span>
                                <Icon
                                    :name="lvl.icon"
                                    class="w-4 h-4"
                                    style="color: var(--ed-secondary)"
                                />
                            </div>
                            <h3
                                class="ed-font-headline text-base leading-snug"
                                style="color: var(--ed-on-surface)"
                            >
                                {{ lvl.name }}
                            </h3>
                            <p
                                class="text-xs leading-relaxed"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ lvl.example }}
                            </p>
                        </article>
                    </div>
                </div>

                <!-- Banda 2: Oferta Viva (05–06) -->
                <div class="lg:col-span-4 ed-layer-frame ed-layer-frame--live">
                    <div class="ed-layer-head ed-layer-head--live">
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-secondary)"
                        >
                            / CAMADA 02 · OFERTA VIVA
                        </span>
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-secondary)"
                        >
                            NO TEMPO
                        </span>
                    </div>

                    <div class="grid grid-cols-1 sm:grid-cols-2 ed-layer-grid">
                        <article
                            v-for="lvl in liveLevels"
                            :key="lvl.code"
                            class="ed-level-cell"
                        >
                            <div class="flex items-center justify-between gap-2">
                                <span
                                    class="ed-level-num ed-level-num--live ed-label-sm tabular-nums"
                                >
                                    {{ lvl.code }}
                                </span>
                                <Icon
                                    :name="lvl.icon"
                                    class="w-4 h-4"
                                    style="color: var(--ed-secondary)"
                                />
                            </div>
                            <h3
                                class="ed-font-headline text-base leading-snug"
                                style="color: var(--ed-on-surface)"
                            >
                                {{ lvl.name }}
                            </h3>
                            <p
                                class="text-xs leading-relaxed"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ lvl.example }}
                            </p>
                        </article>
                    </div>
                </div>
            </div>

            <!-- Caixa de Destaque: O Pulo do Gato Pedagógico -->
            <div class="ed-pedagogic-callout">
                <div class="ed-pedagogic-icon shrink-0">
                    <Icon
                        name="ph:users-three-bold"
                        class="w-5 h-5"
                        style="color: var(--ed-secondary)"
                    />
                </div>
                <div class="flex flex-col gap-1.5">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-secondary)"
                    >
                        MESMA SALA, JORNADAS DIFERENTES
                    </span>
                    <p
                        class="text-sm sm:text-base leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Em escolas livres e centros culturais, alunos
                        matriculados em programas e ciclos distintos (quem está
                        no
                        <strong
                            class="font-semibold"
                            style="color: var(--ed-on-surface)"
                        >
                            1º ciclo
                        </strong>
                        e quem já está no
                        <strong
                            class="font-semibold"
                            style="color: var(--ed-on-surface)"
                        >
                            3º
                        </strong>
                        ) podem cursar juntos o mesmo módulo compartilhado —
                        cada um com sua trilha, grupos de trabalho e avaliação
                        formativa. Prefere o modelo tradicional seriado? Basta
                        empilhar os blocos em sequência.
                    </p>
                </div>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ed-layer-frame {
    display: flex;
    flex-direction: column;
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
}

.ed-layer-frame--live {
    border-color: var(--ed-secondary);
}

.ed-layer-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding: 10px 16px;
    background-color: var(--ed-surface-low);
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-layer-head--live {
    background-color: var(--ed-secondary-container);
}

.ed-layer-grid {
    flex: 1;
}

.ed-level-cell {
    display: flex;
    flex-direction: column;
    gap: 10px;
    padding: 18px 16px;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-level-cell:last-child {
    border-bottom: none;
}

@media (min-width: 640px) {
    .ed-level-cell {
        border-right: 1px solid var(--ed-outline-variant);
    }

    .ed-level-cell:last-child {
        border-right: none;
    }
}

@media (min-width: 1024px) {
    .ed-level-cell {
        border-bottom: none;
    }
}

.ed-level-num {
    width: 26px;
    height: 26px;
    border-radius: 2px;
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    font-weight: 600;
}

.ed-level-num--live {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-pedagogic-callout {
    display: flex;
    flex-direction: column;
    gap: 14px;
    padding: 20px 24px;
    border-radius: 4px;
    border: 1px solid var(--ed-aside-border);
    border-left: 3px solid var(--ed-secondary);
    background-color: var(--ed-surface-low);
}

@media (min-width: 640px) {
    .ed-pedagogic-callout {
        flex-direction: row;
        align-items: flex-start;
        gap: 18px;
    }
}

.ed-pedagogic-icon {
    width: 40px;
    height: 40px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    display: flex;
    align-items: center;
    justify-content: center;
}
</style>
