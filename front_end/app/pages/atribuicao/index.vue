<script setup lang="ts">
import { onMounted, ref, watch } from "vue";
import { useAtribuicaoCore } from "~/composables/atribuicao/useAtribuicaoCore";
import { useAtribuicao } from "~/composables/atribuicao/useAtribuicao";
import { useAtribuicaoDashboard } from "~/composables/atribuicao/useAtribuicaoDashboard";
import AtribuicaoPage from "~/components/atribuicao/AtribuicaoPage.vue";
import AtribuicaoDashboardSidebar from "~/components/atribuicao/AtribuicaoDashboardSidebar.vue";

definePageMeta({ layout: false });

const route = useRoute();
const core = useAtribuicaoCore();
const idEntidade = ref("");
const isEntityReady = ref(false);
const loadError = ref("");

const ctx = useAtribuicao(() => idEntidade.value);
const dashboard = useAtribuicaoDashboard(() => idEntidade.value);
let initialized = false;

async function recarregarDashboard() {
    await dashboard.fetchDashboard({
        anoSemestre: ctx.anoSemestreSelecionado.value || undefined,
        idPrograma: ctx.programaSelecionado.value || undefined,
    });
}

onMounted(async () => {
    try {
        const resolvedId = await core.garantirEntidade();
        const requestedId =
            typeof route.query.id_entidade === "string"
                ? route.query.id_entidade
                : null;
        if (requestedId && requestedId !== resolvedId) {
            throw new Error(
                "A entidade solicitada não corresponde à sessão ativa",
            );
        }
        idEntidade.value = resolvedId;
        isEntityReady.value = true;
        await ctx.fetchDadosIniciais();
        initialized = true;
        void recarregarDashboard();
    } catch (error: any) {
        loadError.value =
            error?.message || "Não foi possível carregar a entidade ativa.";
    }
});

watch(
    [ctx.anoSemestreSelecionado, ctx.programaSelecionado],
    () => {
        if (!initialized) return;
        void recarregarDashboard();
    },
);
</script>

<template>
    <NuxtLayout name="base-02">
        <template #default>
            <div
                v-if="!isEntityReady"
                class="flex-1 flex items-center justify-center py-16 px-6"
            >
                <div v-if="loadError" class="ed-entity-error">
                    <Icon
                        name="ph:warning-circle-bold"
                        class="w-6 h-6 mx-auto mb-2"
                    />
                    <p class="text-sm font-semibold">{{ loadError }}</p>
                </div>
                <div v-else class="flex flex-col items-center gap-3">
                    <div class="ed-spinner" />
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Carregando entidade...
                    </span>
                </div>
            </div>

            <AtribuicaoPage
                v-else
                :ctx="ctx"
                @changed="recarregarDashboard"
            />
        </template>

        <template #sidebar>
            <AtribuicaoDashboardSidebar :dashboard="dashboard" />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-entity-error {
    max-width: 420px;
    padding: 20px 24px;
    border-radius: 4px;
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    text-align: center;
}
</style>
