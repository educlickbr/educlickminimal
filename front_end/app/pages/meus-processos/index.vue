<script setup lang="ts">
import { onMounted } from "vue";
import { useMeusProcessos } from "~/composables/meus-processos/useMeusProcessos";
import { useProcessosDetalhes } from "~/composables/processos/useProcessosDetalhes";
import MeusProcessosPage from "~/components/meus_processos/MeusProcessosPage.vue";
import MeusProcessosDashboardSidebar from "~/components/meus_processos/MeusProcessosDashboardSidebar.vue";

definePageMeta({ layout: false });

const ctx = useMeusProcessos();
const detalhesCtx = useProcessosDetalhes();

onMounted(() => {
    void ctx.fetchInscricoes();
});
</script>

<template>
    <NuxtLayout name="base-02">
        <template #default>
            <div class="ed-processos-workspace ed-scrollbar">
                <MeusProcessosPage :ctx="ctx" :detalhes-ctx="detalhesCtx" />
            </div>
        </template>

        <template #sidebar>
            <MeusProcessosDashboardSidebar :ctx="ctx" />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-processos-workspace {
    display: flex;
    flex-direction: column;
    flex: 1 1 0%;
    min-width: 0;
    min-height: 0;
    overflow-y: auto;
    padding-right: 2px;
}
</style>
