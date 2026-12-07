<script setup lang="ts">
import { onMounted } from "vue";
import { useProdutosCore } from "~/composables/produtos/useProdutosCore";
import { useProdutosActions } from "~/composables/produtos/useProdutosActions";
import { useProdutosDashboard } from "~/composables/produtos/useProdutosDashboard";
import { useToast } from "~/composables/useToast";
import ProdutosTabLista from "~/components/produtos/ProdutosTabLista.vue";
import ProdutosDashboardSidebar from "~/components/produtos/ProdutosDashboardSidebar.vue";
import ModalProduto from "~/components/produtos/ModalProduto.vue";
import ModalOferta from "~/components/produtos/ModalOferta.vue";

definePageMeta({ layout: false });

const toast = useToast();

const core = useProdutosCore({ toast });
const dashboard = useProdutosDashboard();

async function refreshAll() {
    await core.fetchProgramas();
    void dashboard.fetchDashboard();
}

const actions = useProdutosActions({
    toast,
    refresh: refreshAll,
    upsertOfertaLocal: core.upsertOfertaLocal,
});

async function handleSaveOferta(data: any): Promise<boolean> {
    const ok = await actions.handleSaveOferta(data);
    if (ok) {
        void dashboard.fetchDashboard();
    }
    return ok;
}

onMounted(async () => {
    void dashboard.fetchDashboard();
    await core.fetchProgramas();
});
</script>

<template>
    <NuxtLayout name="base-02">
        <template #default>
            <!-- Barra superior com contador + ação primária sempre visível (desktop e mobile) -->
            <div class="flex flex-wrap items-center justify-between gap-3 shrink-0">
                <span
                    class="ed-label-sm tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{
                        core.isLoadingProgramas.value
                            ? "Carregando..."
                            : `${core.programas.value.length} programa(s) comercial(ais)`
                    }}
                </span>

                <button
                    type="button"
                    class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm shrink-0"
                    @click="actions.handleNew()"
                >
                    <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                    <span>Novo Produto</span>
                </button>
            </div>

            <!-- Estado de carregamento -->
            <div
                v-if="core.isLoadingProgramas.value"
                class="py-16 flex flex-col items-center justify-center gap-3"
            >
                <div class="ed-spinner" />
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Carregando programas...
                </span>
            </div>

            <!-- Estado vazio -->
            <div
                v-else-if="core.programas.value.length === 0"
                class="ed-empty-box"
            >
                <Icon
                    name="ph:package-bold"
                    class="w-10 h-10 mb-3"
                    style="color: var(--ed-outline)"
                />
                <p class="text-base font-semibold">Nenhum programa cadastrado</p>
                <p
                    class="ed-label-sm uppercase mt-1"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Crie programas no módulo acadêmico primeiro
                </p>
            </div>

            <!-- Árvore hierárquica Programa -> Produto -> Ofertas com scroll interno -->
            <div v-else class="ed-produtos-workspace ed-scrollbar">
                <ProdutosTabLista
                    :programas="core.programasComProdutos.value"
                    :ofertas-por-produto="core.ofertasPorProduto.value"
                    :carregando-ofertas="core.carregandoOfertas.value"
                    @expandir="core.fetchProdutosPorPrograma($event)"
                    @expandir-oferta="core.fetchOfertasPorProduto($event)"
                    @editar-produto="actions.handleEdit($event)"
                    @novo-produto="actions.handleNewForPrograma($event)"
                    @nova-oferta="actions.abrirNovaOferta($event)"
                    @editar-oferta="actions.abrirEditarOferta"
                />
            </div>

            <!-- Modais dentro do layout para herdar os tokens Light/Dark do base-02 -->
            <ModalProduto
                v-if="actions.isModalOpen.value"
                :produto="actions.selectedItem.value"
                :programas="core.programas.value"
                :programa-filtro="actions.filtroPrograma.value"
                :on-save="actions.handleSave"
                @close="actions.closeModal()"
            />

            <ModalOferta
                v-if="actions.ofertaModalProdutoId.value"
                :produto-id="actions.ofertaModalProdutoId.value"
                :oferta="actions.ofertaEditData.value"
                :on-save="handleSaveOferta"
                @close="actions.fecharModalOferta"
            />
        </template>

        <template #sidebar>
            <ProdutosDashboardSidebar :dashboard="dashboard" />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-produtos-workspace {
    display: flex;
    flex-direction: column;
    flex: 1 1 0%;
    min-width: 0;
    min-height: 0;
    overflow-y: auto;
    padding-right: 2px;
}

.ed-empty-box {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 56px 24px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    text-align: center;
}
</style>
