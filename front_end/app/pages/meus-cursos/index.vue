<script setup lang="ts">
import { onMounted } from "vue";
import { useMeusCursos } from "~/composables/meus-cursos/useMeusCursos";
import MeusCursosPage from "~/components/meus_cursos/MeusCursosPage.vue";
import MeusCursosDashboardSidebar from "~/components/meus_cursos/MeusCursosDashboardSidebar.vue";

definePageMeta({ layout: false });

const ctx = useMeusCursos();

onMounted(() => {
    void ctx.carregar();
});
</script>

<template>
    <NuxtLayout name="base-02">
        <template #default>
            <div class="ed-cursos-workspace ed-scrollbar">
                <MeusCursosPage :ctx="ctx" />
            </div>
        </template>

        <template #sidebar>
            <MeusCursosDashboardSidebar
                :pedidos="ctx.pedidos.value"
                :loading="ctx.loading.value"
                :formatar-data="ctx.formatarData"
            />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-cursos-workspace {
    display: flex;
    flex-direction: column;
    flex: 1 1 0%;
    min-width: 0;
    min-height: 0;
    overflow-y: auto;
    padding-right: 2px;
}
</style>
