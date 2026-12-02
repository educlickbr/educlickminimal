<script setup lang="ts">
import { onMounted } from "vue";
import { useProcessosPage } from "~/composables/processos/useProcessosPage";

definePageMeta({ layout: "base" });

const ctx = useProcessosPage();

onMounted(ctx.init);
</script>

<template>
    <div class="page-wrap flex flex-col">
        <div class="page-top-row shrink-0" />

        <!-- Loading áreas -->
        <div
            v-if="ctx.core.loadingAreas.value"
            class="py-16 flex flex-col items-center justify-center gap-4"
        >
            <div
                class="w-8 h-8 border-2 border-secondary/10 border-t-primary rounded-full animate-spin"
            />
            <span
                class="text-[10px] font-black text-secondary/50 uppercase tracking-widest"
            >
                Carregando áreas...
            </span>
        </div>

        <!-- Vazio -->
        <div v-else-if="ctx.core.areas.value.length === 0" class="empty-state">
            <Icon
                name="ph:buildings-light"
                class="w-16 h-16 text-secondary/40 mb-4"
            />
            <p class="text-sm font-bold text-secondary/60 mb-2">
                Nenhuma área cadastrada
            </p>
            <p class="text-xs text-secondary/50">
                Cadastre áreas acadêmicas para configurar processos seletivos.
            </p>
        </div>

        <!-- Conteúdo -->
        <ProcessosTabInscritos
            v-else
            :ctx="ctx"
            @verDetalhes="ctx.abrirDetalhes"
            @avaliar="ctx.abrirAvaliacao"
        />
    </div>

    <ProcessosModalDetalhes
        :ctx="ctx.detalhes"
    />

    <ProcessosModalAvaliar
        :ctx="ctx.avaliacao"
    />
</template>

<style scoped>
.page-wrap {
    padding: 0.25rem 1.5rem 1rem;
    height: 100%;
}

.page-top-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    margin-bottom: 1.5rem;
    flex-wrap: wrap;
    gap: 1rem;
}


.empty-state {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 5rem 2rem;
    background: var(--color-secondary-surface);
    border: 2px dashed var(--color-divider);
    border-radius: 1rem;
}

select {
    background-image: url("data:image/svg+xml,%3csvg xmlns='http://www.w3.org/2000/svg' fill='none' viewBox='0 0 20 20'%3e%3cpath stroke='%238b5cf6' stroke-linecap='round' stroke-linejoin='round' stroke-width='2' d='M6 8l4 4 4-4'/%3e%3c/svg%3e");
    background-position: right 0.5rem center;
    background-repeat: no-repeat;
    background-size: 1em 1em;
    padding-right: 2rem;
}

.custom-scrollbar::-webkit-scrollbar {
    width: 4px;
}
.custom-scrollbar::-webkit-scrollbar-thumb {
    background: var(--color-divider);
    border-radius: 10px;
}
.custom-scrollbar::-webkit-scrollbar-track {
    background: transparent;
}
</style>
