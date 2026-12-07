<script setup lang="ts">
import { onMounted } from "vue";
import { useProgAtividadesCore } from "~/composables/programacao_atividades/useProgAtividadesCore";
import { useMinhasAtividades } from "~/composables/programacao_atividades/useMinhasAtividades";
import { useToast } from "~/composables/useToast";
import MinhasAtividadesPage from "~/components/minhas_atividades/MinhasAtividadesPage.vue";
import MinhasAtividadesSidebar from "~/components/minhas_atividades/MinhasAtividadesSidebar.vue";

definePageMeta({ layout: false });

const core = useProgAtividadesCore();
const toast = useToast();

const ctx = useMinhasAtividades({
    garantirEntidade: () => core.garantirEntidade(),
    toast,
});

onMounted(() => {
    void ctx.fetchProgramas();
});
</script>

<template>
    <NuxtLayout name="base-02">
        <template #default>
            <div class="ed-lms-workspace">
                <MinhasAtividadesPage :ctx="ctx" />
            </div>
        </template>

        <template #sidebar>
            <MinhasAtividadesSidebar :ctx="ctx" />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-lms-workspace {
    display: flex;
    flex-direction: column;
    flex: 1 1 0%;
    min-width: 0;
    min-height: 0;
}

@media (min-width: 1024px) {
    .ed-lms-workspace {
        height: 100%;
        overflow: hidden;
    }
}
</style>
