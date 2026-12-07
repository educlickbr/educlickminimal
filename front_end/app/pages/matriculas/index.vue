<script setup lang="ts">
import { computed, onMounted } from "vue";
import { useMatriculasPage } from "~/composables/matriculas/useMatriculasPage";

definePageMeta({ layout: false });

const ctx = useMatriculasPage();

const tabs = computed(() => [
    { key: "todas", label: "TODAS" },
    ...ctx.core.areas.value.map((a: any) => ({
        key: a.id,
        label: String(a.nome_area || "").toUpperCase(),
    })),
]);

onMounted(ctx.init);
</script>

<template>
    <NuxtLayout name="base-02">
        <template #header-tabs>
            <EdTabs
                v-if="
                    !ctx.core.loadingAreas.value &&
                    ctx.core.areas.value.length > 0
                "
                :modelValue="ctx.core.activeTab.value"
                :options="tabs"
                ariaLabel="Categorias de matrícula"
                @update:modelValue="ctx.core.setActiveTab"
            />
        </template>

        <template #default>
            <div
                v-if="ctx.core.loadingAreas.value"
                class="py-16 flex flex-col items-center justify-center gap-3"
            >
                <div class="ed-spinner" />
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Carregando áreas...
                </span>
            </div>

            <div
                v-else-if="ctx.core.areas.value.length === 0"
                class="ed-empty-areas"
            >
                <Icon
                    name="ph:book-open-light"
                    class="w-12 h-12 mb-3"
                    style="color: var(--ed-outline)"
                />
                <p class="text-base font-semibold">Nenhuma área cadastrada</p>
                <p
                    class="ed-label-sm uppercase mt-1"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Cadastre áreas acadêmicas para gerenciar matrículas.
                </p>
            </div>

            <MatriculasList
                v-else
                :ctx="ctx.lista"
                :semestreReferencia="ctx.dashboard.semestreReferencia.value"
                @verDetalhes="ctx.abrirDetalhes"
                @inativar="ctx.abrirInativacao"
            />

            <!-- Modais dentro do layout para herdar os tokens Light/Dark do base-02 -->
            <MatriculasModalDetalhes :ctx="ctx.detalhes" />
            <MatriculasModalInativar :ctx="ctx.acoes" />
        </template>

        <template #sidebar>
            <MatriculasDashboardSidebar
                :dashboard="ctx.dashboard"
                :totalResultados="ctx.lista.total.value"
                :podeExportar="ctx.lista.matriculasVisiveis.value.length > 0"
                @exportar="ctx.exportarCsv"
            />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-empty-areas {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 64px 24px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    text-align: center;
}
</style>
