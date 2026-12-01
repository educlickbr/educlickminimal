<script setup lang="ts">
defineProps<{
    state: "loading" | "error" | "empty";
    message?: string | null;
}>();
</script>

<template>
    <div v-if="state === 'loading'" class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8" data-testid="catalog-loading">
        <div v-for="index in 6" :key="index" class="bg-div-15 border border-divider rounded-xl h-[380px] animate-pulse" />
    </div>

    <div v-else-if="state === 'error'" class="text-center py-20" data-testid="catalog-error" role="alert">
        <Icon name="ph:warning-circle-light" class="w-16 h-16 text-secondary/20 mx-auto mb-4" />
        <p class="text-secondary font-bold">{{ message }}</p>
    </div>

    <div v-else class="text-center py-20" data-testid="catalog-empty">
        <Icon name="ph:folder-open-light" class="w-16 h-16 text-secondary/20 mx-auto mb-4" />
        <p class="text-secondary font-bold">Nenhum programa disponível no momento</p>
    </div>
</template>
