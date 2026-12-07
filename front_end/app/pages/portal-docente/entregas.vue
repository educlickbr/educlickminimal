<script setup lang="ts">
import { onMounted } from "vue";
import { useProgAtividadesCore } from "~/composables/programacao_atividades/useProgAtividadesCore";
import { useDocenteEntregas } from "~/composables/programacao_atividades/useDocenteEntregas";
import { useToast } from "~/composables/useToast";
import DocenteEntregasPage from "~/components/programacao_atividades/DocenteEntregasPage.vue";
import DocenteEntregasSidebar from "~/components/programacao_atividades/DocenteEntregasSidebar.vue";

definePageMeta({ layout: false });

const core = useProgAtividadesCore();
const toast = useToast();

const ctx = useDocenteEntregas({
    getEntidadeAtivaId: () => core.getEntidadeAtivaId(),
    garantirEntidade: () => core.garantirEntidade(),
    toast,
});

onMounted(() => {
    void ctx.fetchConteudos();
});
</script>

<template>
    <NuxtLayout name="base-02">
        <template #default>
            <div class="ed-entregas-workspace">
                <DocenteEntregasPage :ctx="ctx" />
            </div>
        </template>

        <template #sidebar>
            <DocenteEntregasSidebar :ctx="ctx" />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-entregas-workspace {
    display: flex;
    flex-direction: column;
    flex: 1 1 0%;
    min-width: 0;
    min-height: 420px;
    height: calc(100vh - 204px);
    height: calc(100dvh - 204px);
    overflow: hidden;
}

@media (min-width: 1024px) {
    .ed-entregas-workspace {
        height: 100%;
        min-height: 0;
    }
}
</style>
