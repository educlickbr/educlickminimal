<script setup lang="ts">
import { onMounted, ref, watch } from "vue";
import { useProgAtividadesCore } from "~/composables/programacao_atividades/useProgAtividadesCore";
import { useProgAtividadesCurriculo } from "~/composables/programacao_atividades/useProgAtividadesCurriculo";
import { useProgAtividadesRepositorio } from "~/composables/programacao_atividades/useProgAtividadesRepositorio";
import { useProgAtividadesDistribuicao } from "~/composables/programacao_atividades/useProgAtividadesDistribuicao";
import { useProgramacaoDashboard } from "~/composables/programacao_atividades/useProgramacaoDashboard";
import { useToast } from "~/composables/useToast";
import ProgAtividadesTabRepositorio from "~/components/programacao_atividades/ProgAtividadesTabRepositorio.vue";
import ProgAtividadesTabDistribuicao from "~/components/programacao_atividades/ProgAtividadesTabDistribuicao.vue";
import ProgAtividadesTabCurriculo from "~/components/programacao_atividades/ProgAtividadesTabCurriculo.vue";
import ProgAtividadesDashboardSidebar from "~/components/programacao_atividades/ProgAtividadesDashboardSidebar.vue";

definePageMeta({ layout: false });

const tabs = [
    { key: "repositorio", label: "Repositório" },
    { key: "distribuicao", label: "Distribuição" },
    { key: "curriculo", label: "Currículo" },
];

const route = useRoute();
const router = useRouter();
const initialTab =
    typeof route.query.tab === "string" &&
    tabs.some((t) => t.key === route.query.tab)
        ? route.query.tab
        : "repositorio";
const activeTab = ref(initialTab);

function setActiveTab(k: string) {
    activeTab.value = k;
    router.replace({ query: { ...route.query, tab: k } });
}

const core = useProgAtividadesCore();
const toast = useToast();

const deps = {
    getEntidadeAtivaId: () => core.getEntidadeAtivaId(),
    garantirEntidade: () => core.garantirEntidade(),
    toast,
};

const ctxRepositorio = useProgAtividadesRepositorio(deps);
const ctxDistribuicao = useProgAtividadesDistribuicao(deps);
const ctxCurriculo = useProgAtividadesCurriculo(deps);
const dashboard = useProgramacaoDashboard(() => core.getEntidadeAtivaId());

function refreshDashboard() {
    void dashboard.fetchDashboard({
        idPrograma:
            activeTab.value === "curriculo"
                ? ctxCurriculo.programaSelecionado.value?.id || null
                : null,
    });
}

onMounted(async () => {
    const q = typeof route.query.tab === "string" ? route.query.tab : null;
    if (q && tabs.some((t) => t.key === q)) {
        activeTab.value = q;
    }
    try {
        await core.garantirEntidade();
    } catch {
        // Fallback: sessão inicializada pelo composable do dashboard
    }
    refreshDashboard();
});

watch(
    () => route.query.tab,
    (q) => {
        if (typeof q === "string" && tabs.some((t) => t.key === q)) {
            activeTab.value = q;
        }
    },
);

watch(
    () => [activeTab.value, ctxCurriculo.programaSelecionado.value?.id],
    () => {
        refreshDashboard();
    },
);
</script>

<template>
    <NuxtLayout name="base-02">
        <template #header-tabs>
            <EdTabs
                :modelValue="activeTab"
                :options="tabs"
                ariaLabel="Seções de programação de atividades"
                @update:modelValue="setActiveTab"
            />
        </template>

        <template #default>
            <div class="ed-prog-workspace ed-scrollbar">
                <ProgAtividadesTabRepositorio
                    v-if="activeTab === 'repositorio'"
                    :ctx="ctxRepositorio"
                    @mutated="refreshDashboard"
                />
                <ProgAtividadesTabDistribuicao
                    v-if="activeTab === 'distribuicao'"
                    :ctx="ctxDistribuicao"
                    @mutated="refreshDashboard"
                />
                <ProgAtividadesTabCurriculo
                    v-if="activeTab === 'curriculo'"
                    :ctx="ctxCurriculo"
                    @mutated="refreshDashboard"
                />
            </div>
        </template>

        <template #sidebar>
            <ProgAtividadesDashboardSidebar
                :dashboard="dashboard"
                :activeTab="activeTab"
                :ctxCurriculo="ctxCurriculo"
            />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-prog-workspace {
    display: flex;
    flex-direction: column;
    flex: 1 1 0%;
    min-width: 0;
    min-height: 0;
}

@media (min-width: 1024px) {
    .ed-prog-workspace {
        overflow-y: auto;
        padding-right: 2px;
    }
}
</style>
