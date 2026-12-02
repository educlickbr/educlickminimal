<script setup lang="ts">
import { onMounted } from "vue";
import { useMatriculasPage } from "~/composables/matriculas/useMatriculasPage";

definePageMeta({ layout: "base" });

const ctx = useMatriculasPage();

onMounted(ctx.init);
</script>

<template>
    <div class="page-wrap flex flex-col">
        <div class="page-top-row shrink-0" />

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

        <div v-else-if="ctx.core.areas.value.length === 0" class="empty-state">
            <Icon
                name="ph:book-open-light"
                class="w-16 h-16 text-secondary/40 mb-4"
            />
            <p class="text-sm font-bold text-secondary/60 mb-2">
                Nenhuma área cadastrada
            </p>
            <p class="text-xs text-secondary/50">
                Cadastre áreas acadêmicas para gerenciar matrículas.
            </p>
        </div>

        <MatriculasList
            v-else
            :areas="ctx.core.areas.value"
            :activeTab="ctx.core.activeTab.value"
            :setActiveTab="ctx.core.setActiveTab"
            :ctx="ctx.lista"
            @verDetalhes="ctx.abrirDetalhes"
            @inativar="ctx.abrirInativacao"
        />
    </div>

    <MatriculasModalDetalhes :ctx="ctx.detalhes" />
    <MatriculasModalInativar :ctx="ctx.acoes" />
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
    margin-bottom: 0.75rem;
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
</style>
