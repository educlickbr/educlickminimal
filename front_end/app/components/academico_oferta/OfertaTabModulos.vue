<script setup lang="ts">
import { onMounted } from "vue";
import { useOfertaCore } from "~/composables/academico_oferta/useOfertaCore";
import { useOfertaModulos } from "~/composables/academico_oferta/useOfertaModulos";
import { useToast } from "~/composables/useToast";
import ModalModulo from "./ModalModulo.vue";
import OfertaModalConfirmacao from "./OfertaModalConfirmacao.vue";

const { getEntidadeAtivaId, garantirEntidade } = useOfertaCore();
const toast = useToast();

const {
    modulos,
    componentesDisponiveis,
    loading,
    showModal,
    isEdit,
    editData,
    showConfirmDelete,
    isDeleting,
    fetchModulos,
    openNovo,
    openEditar,
    handleSaved,
    confirmDelete,
    handleDelete,
    handleSaveModulo,
    componentesDoModulo,
    loadingComponentesModulo,
    loadingAddComponente,
    fetchComponentesDoModulo,
    handleAddComponente,
    handleRemoveComponente,
    planos,
    loadingPlanos,
    loadingPlano,
    fetchPlanos,
    handleSavePlano,
    handleDeletePlano,
} = useOfertaModulos({ getEntidadeAtivaId, garantirEntidade, toast });

onMounted(() => fetchModulos());
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Toolbar -->
        <div class="flex flex-wrap items-center justify-between gap-3">
            <span
                class="ed-label-sm uppercase tabular-nums"
                style="color: var(--ed-on-surface-variant)"
            >
                {{ loading ? "CARREGANDO..." : `${modulos.length} MÓDULO(S)` }}
            </span>
            <button
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="openNovo"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Novo Módulo</span>
            </button>
        </div>

        <!-- Loading -->
        <div
            v-if="loading"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando módulos...
            </span>
        </div>

        <!-- Empty -->
        <div v-else-if="modulos.length === 0" class="ed-empty-box">
            <Icon
                name="ph:stack-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhum módulo cadastrado</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Agrupe componentes curriculares e planos de aula em módulos
            </p>
            <button
                type="button"
                class="ed-btn-primary mt-5 inline-flex items-center gap-2 px-5 py-2.5"
                @click="openNovo"
            >
                <Icon name="ph:plus-bold" class="w-4 h-4" />
                <span>Criar Primeiro Módulo</span>
            </button>
        </div>

        <!-- Grid -->
        <div v-else class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
            <article
                v-for="m in modulos"
                :key="m.id"
                class="ed-oferta-card"
                @click="openEditar(m)"
            >
                <header
                    class="flex items-center justify-between gap-3 pb-3 border-b"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex items-center gap-2.5 min-w-0">
                        <div class="ed-oferta-avatar">
                            {{ (m.nome_modulo || "?").charAt(0).toUpperCase() }}
                        </div>
                        <span class="ed-badge ed-badge--accent ed-label-sm uppercase">
                            MÓDULO
                        </span>
                    </div>

                    <div class="flex items-center gap-1 shrink-0" @click.stop>
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Editar"
                            aria-label="Editar módulo"
                            @click="openEditar(m)"
                        >
                            <Icon name="ph:pencil-simple-bold" class="w-3.5 h-3.5" />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn ed-mini-btn--danger"
                            title="Excluir"
                            aria-label="Excluir módulo"
                            @click="confirmDelete(m.id)"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </header>

                <div class="flex flex-col gap-2 min-w-0">
                    <h3 class="text-base font-semibold leading-snug truncate">
                        {{ m.nome_modulo || "—" }}
                    </h3>

                    <div class="flex flex-wrap items-center gap-1.5">
                        <span
                            class="ed-badge ed-badge--accent ed-label-sm uppercase tabular-nums inline-flex items-center gap-1.5"
                        >
                            <Icon name="ph:squares-four-bold" class="w-3 h-3" />
                            {{ m.qtd_componentes || 0 }} COMPONENTE{{
                                m.qtd_componentes !== 1 ? "S" : ""
                            }}
                        </span>
                        <span
                            class="ed-badge ed-badge--neutral ed-label-sm uppercase tabular-nums inline-flex items-center gap-1.5"
                        >
                            <Icon name="ph:books-bold" class="w-3 h-3" />
                            {{ m.qtd_planos || 0 }} PLANO{{
                                m.qtd_planos !== 1 ? "S" : ""
                            }}
                        </span>
                    </div>
                </div>
            </article>
        </div>

        <ModalModulo
            v-model="showModal"
            :isEdit="isEdit"
            :moduloId="editData?.id"
            :initialData="editData"
            :componentes="componentesDisponiveis"
            :moduloCtx="{
                saveModulo: handleSaveModulo,
                componentesDoModulo,
                loadingComponentesModulo,
                loadingAddComponente,
                fetchComponentesDoModulo,
                addComponente: handleAddComponente,
                removeComponente: handleRemoveComponente,
                planos,
                loadingPlanos,
                loadingPlano,
                fetchPlanos,
                savePlano: handleSavePlano,
                deletePlano: handleDeletePlano,
            }"
            @saved="handleSaved"
        />
        <OfertaModalConfirmacao
            v-model="showConfirmDelete"
            title="Excluir Módulo"
            message="Tem certeza que deseja excluir este módulo educacional?"
            type="danger"
            confirmText="Excluir"
            :loading="isDeleting"
            @confirm="handleDelete"
        />
    </div>
</template>

<style scoped>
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

.ed-oferta-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 16px 20px;
    display: flex;
    flex-direction: column;
    gap: 12px;
    min-width: 0;
    cursor: pointer;
    transition: border-color 100ms ease-out;
}

.ed-oferta-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-oferta-avatar {
    width: 34px;
    height: 34px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    font-family: var(--ed-font-display);
    font-weight: 700;
    font-size: 14px;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-badge {
    padding: 3px 8px;
    border-radius: 2px;
    white-space: nowrap;
}

.ed-badge--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-badge--neutral {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
}

.ed-mini-btn {
    width: 28px;
    height: 28px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface-variant);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    transition: border-color 100ms ease-out, color 100ms ease-out,
        background-color 100ms ease-out;
}

.ed-mini-btn:hover {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-mini-btn--danger:hover {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
}
</style>
