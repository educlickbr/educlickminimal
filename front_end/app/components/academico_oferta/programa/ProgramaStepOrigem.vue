<script setup lang="ts">
defineProps<{ origem: string | null }>();
defineEmits<{ selectOrigem: [val: "curso" | "ciclo"] }>();
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <div class="flex flex-col gap-1">
            <h4 class="ed-label-md uppercase" style="color: var(--ed-on-surface)">
                QUAL A BASE DESTA OFERTA?
            </h4>
            <p class="text-xs" style="color: var(--ed-on-surface-variant)">
                Escolha se deseja ofertar um Curso completo ou apenas um
                Módulo/Ciclo avulso.
            </p>
        </div>

        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
            <button
                type="button"
                class="ed-origem-card"
                :class="{ 'ed-origem-card--curso-active': origem === 'curso' }"
                @click="$emit('selectOrigem', 'curso')"
            >
                <div
                    class="ed-origem-icon"
                    :class="{
                        'ed-origem-icon--curso-active': origem === 'curso',
                    }"
                >
                    <Icon name="ph:graduation-cap-bold" class="w-5 h-5" />
                </div>

                <h5
                    class="ed-label-md uppercase mb-1"
                    style="color: var(--ed-on-surface)"
                >
                    A PARTIR DE UM CURSO
                </h5>
                <p
                    class="text-xs leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Analisa a matriz do curso e agrupa múltiplos ciclos numa
                    trilha completa de formação.
                </p>

                <div
                    v-if="origem === 'curso'"
                    class="absolute top-4 right-4"
                    style="color: var(--ed-secondary)"
                >
                    <Icon name="ph:check-circle-fill" class="w-5 h-5" />
                </div>
            </button>

            <button
                type="button"
                class="ed-origem-card"
                :class="{ 'ed-origem-card--ciclo-active': origem === 'ciclo' }"
                @click="$emit('selectOrigem', 'ciclo')"
            >
                <div
                    class="ed-origem-icon"
                    :class="{
                        'ed-origem-icon--ciclo-active': origem === 'ciclo',
                    }"
                >
                    <Icon name="ph:books-bold" class="w-5 h-5" />
                </div>

                <h5
                    class="ed-label-md uppercase mb-1"
                    style="color: var(--ed-on-surface)"
                >
                    A PARTIR DE CICLOS
                </h5>
                <p
                    class="text-xs leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Ideal para ofertas avulsas, cursos rápidos ou extensões.
                </p>

                <div
                    v-if="origem === 'ciclo'"
                    class="absolute top-4 right-4"
                    style="color: var(--ed-warning)"
                >
                    <Icon name="ph:check-circle-fill" class="w-5 h-5" />
                </div>
            </button>
        </div>
    </div>
</template>

<style scoped>
.ed-origem-card {
    position: relative;
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    text-align: left;
    padding: 20px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    cursor: pointer;
    transition: border-color 120ms ease-out, background-color 120ms ease-out;
}

.ed-origem-card:hover {
    border-color: var(--ed-on-surface);
    background-color: var(--ed-card-bg);
}

.ed-origem-card--curso-active {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ed-origem-card--ciclo-active {
    border-color: var(--ed-warning);
    background-color: var(--ed-warning-container);
}

.ed-origem-icon {
    width: 40px;
    height: 40px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface-variant);
    display: flex;
    align-items: center;
    justify-content: center;
    margin-bottom: 14px;
}

.ed-origem-icon--curso-active {
    background-color: var(--ed-primary);
    border-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ed-origem-icon--ciclo-active {
    background-color: var(--ed-warning);
    border-color: var(--ed-warning);
    color: var(--ed-surface-lowest);
}
</style>
