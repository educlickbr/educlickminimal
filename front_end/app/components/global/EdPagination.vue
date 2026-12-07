<script setup lang="ts">
withDefaults(
    defineProps<{
        pagina: number;
        totalPaginas: number;
        ariaLabel?: string;
    }>(),
    {
        ariaLabel: "Paginação",
    },
);

const emit = defineEmits<{
    (e: "change", pagina: number): void;
}>();
</script>

<template>
    <nav
        :aria-label="ariaLabel"
        class="ed-pagination shrink-0 mt-auto pt-4 border-t flex items-center justify-center gap-1"
    >
        <button
            type="button"
            :disabled="pagina <= 1"
            class="ed-pag-nav ed-label-sm uppercase"
            @click="emit('change', pagina - 1)"
        >
            <span class="sm:hidden">‹ ANT</span>
            <span class="hidden sm:inline">‹ ANTERIOR</span>
        </button>

        <template v-for="p in totalPaginas" :key="p">
            <button
                v-if="
                    p <= 5 ||
                    p > totalPaginas - 2 ||
                    Math.abs(p - pagina) <= 1
                "
                type="button"
                :aria-current="p === pagina ? 'page' : undefined"
                class="ed-pag-num ed-label-md tabular-nums"
                :class="{ 'ed-pag-num--active': p === pagina }"
                @click="emit('change', p)"
            >
                {{ p }}
            </button>
            <span
                v-else-if="p === 6 || p === totalPaginas - 1"
                class="ed-label-sm px-1"
                style="color: var(--ed-outline)"
            >
                …
            </span>
        </template>

        <button
            type="button"
            :disabled="pagina >= totalPaginas"
            class="ed-pag-nav ed-label-sm uppercase"
            @click="emit('change', pagina + 1)"
        >
            <span class="sm:hidden">PRÓX ›</span>
            <span class="hidden sm:inline">PRÓXIMO ›</span>
        </button>
    </nav>
</template>

<style scoped>
.ed-pagination {
    border-color: var(--ed-outline-variant);
}

.ed-pag-nav {
    padding: 8px 14px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 2px;
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-pag-nav:hover:not(:disabled) {
    border-color: var(--ed-on-surface);
}

.ed-pag-nav:disabled {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
    opacity: 0.65;
    cursor: not-allowed;
}

.ed-pag-num {
    width: 36px;
    height: 36px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 2px;
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-pag-num:hover:not(.ed-pag-num--active) {
    border-color: var(--ed-on-surface);
}

.ed-pag-num--active {
    border-color: var(--ed-primary);
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
}
</style>
