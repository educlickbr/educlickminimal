<script setup lang="ts">
import { onMounted, ref, watch } from "vue";
import { useOfertaDashboard } from "~/composables/academico_oferta/useOfertaDashboard";
import OfertaTabAreas from "~/components/academico_oferta/OfertaTabAreas.vue";
import OfertaTabComponentes from "~/components/academico_oferta/OfertaTabComponentes.vue";
import OfertaTabModulos from "~/components/academico_oferta/OfertaTabModulos.vue";
import OfertaTabCursos from "~/components/academico_oferta/OfertaTabCursos.vue";
import OfertaTabCiclos from "~/components/academico_oferta/OfertaTabCiclos.vue";
import OfertaTabProgramas from "~/components/academico_oferta/OfertaTabProgramas.vue";
import OfertaDashboardSidebar from "~/components/academico_oferta/OfertaDashboardSidebar.vue";

definePageMeta({ layout: false });

const tabs = [
    { key: "areas", label: "Áreas" },
    { key: "componentes", label: "Componentes" },
    { key: "modulos", label: "Módulos" },
    { key: "cursos", label: "Cursos" },
    { key: "ciclos", label: "Ciclos" },
    { key: "programas", label: "Programas" },
];

const route = useRoute();
const router = useRouter();
const initialTab =
    typeof route.query.tab === "string" &&
    tabs.some((t) => t.key === route.query.tab)
        ? route.query.tab
        : "areas";

const activeTab = ref(initialTab);
const dashboard = useOfertaDashboard();

function setActiveTab(k: string) {
    activeTab.value = k;
    router.replace({ query: { ...route.query, tab: k } });
}

onMounted(() => {
    const q = typeof route.query.tab === "string" ? route.query.tab : null;
    if (q && tabs.some((t) => t.key === q)) {
        activeTab.value = q;
    }
    void dashboard.fetchDashboard();
});

watch(
    () => route.query.tab,
    (q) => {
        if (typeof q === "string" && tabs.some((t) => t.key === q)) {
            activeTab.value = q;
        }
    },
);
</script>

<template>
    <NuxtLayout name="base-02">
        <template #header-tabs>
            <EdTabs
                :modelValue="activeTab"
                :options="tabs"
                ariaLabel="Seções de oferta acadêmica"
                @update:modelValue="setActiveTab"
            />
        </template>

        <template #default>
            <div class="ed-oferta-workspace ed-scrollbar">
                <OfertaTabAreas v-if="activeTab === 'areas'" />
                <OfertaTabComponentes v-if="activeTab === 'componentes'" />
                <OfertaTabModulos v-if="activeTab === 'modulos'" />
                <OfertaTabCursos v-if="activeTab === 'cursos'" />
                <OfertaTabCiclos v-if="activeTab === 'ciclos'" />
                <OfertaTabProgramas v-if="activeTab === 'programas'" />
            </div>
        </template>

        <template #sidebar>
            <OfertaDashboardSidebar
                :dashboard="dashboard"
                :activeTab="activeTab"
                @select-tab="setActiveTab"
            />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-oferta-workspace {
    display: flex;
    flex-direction: column;
    flex: 1 1 0%;
    min-width: 0;
    min-height: 0;
    overflow-y: auto;
    padding-right: 2px;
}
</style>
