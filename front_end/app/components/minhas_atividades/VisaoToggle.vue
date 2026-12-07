<script setup lang="ts">
import { useMinhasAtividades } from "~/composables/programacao_atividades/useMinhasAtividades";

defineProps<{
    ctx: ReturnType<typeof useMinhasAtividades>;
}>();
</script>

<template>
    <div class="ed-visao-group" role="group" aria-label="Modo de visualização">
        <button
            type="button"
            class="ed-visao-btn ed-label-sm uppercase"
            :class="{ 'ed-visao-btn--on': ctx.visaoCentral.value === 'menu' }"
            title="Ver como árvore por escopo"
            @click="ctx.visaoCentral.value = 'menu'"
        >
            <Icon name="ph:tree-structure-bold" class="w-3.5 h-3.5" />
            <span>Menu</span>
        </button>
        <button
            type="button"
            class="ed-visao-btn ed-label-sm uppercase"
            :class="{ 'ed-visao-btn--on': ctx.visaoCentral.value === 'resumo' }"
            title="Ver como lista de conteúdos"
            @click="ctx.visaoCentral.value = 'resumo'"
        >
            <Icon name="ph:squares-four-bold" class="w-3.5 h-3.5" />
            <span>Resumo</span>
        </button>
    </div>
</template>

<style scoped>
.ed-visao-group {
    display: inline-flex;
    align-items: center;
    padding: 2px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    gap: 2px;
}

.ed-visao-btn {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    padding: 4px 10px;
    border-radius: 2px;
    border: 1px solid transparent;
    background: transparent;
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition:
        color 120ms ease-out,
        background-color 120ms ease-out,
        border-color 120ms ease-out;
    white-space: nowrap;
}

.ed-visao-btn:hover {
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-visao-btn--on {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-color: var(--ed-secondary);
}
</style>
