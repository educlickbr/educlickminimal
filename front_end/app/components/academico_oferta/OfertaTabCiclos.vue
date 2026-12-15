<script setup lang="ts">
import { onMounted } from "vue";
import { useOfertaCore } from "~/composables/academico_oferta/useOfertaCore";
import { useOfertaCiclos } from "~/composables/academico_oferta/useOfertaCiclos";
import { useToast } from "~/composables/useToast";
import ModalCiclo from "./ModalCiclo.vue";
import OfertaModalConfirmacao from "./OfertaModalConfirmacao.vue";

const { getEntidadeAtivaId, garantirEntidade } = useOfertaCore();
const toast = useToast();

const {
    ciclos,
    modulosDisponiveis,
    loading,
    showModal,
    isEdit,
    editData,
    showConfirmDelete,
    isDeleting,
    fetchCiclos,
    openNovo,
    openEditar,
    handleSaved,
    confirmDelete,
    handleDelete,
    simularCalendario,
    handleSaveCiclo,
    fetchDiasConfig,
    fetchEtapas,
    saveEtapa,
} = useOfertaCiclos({ getEntidadeAtivaId, garantirEntidade, toast });

onMounted(() => fetchCiclos());
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Toolbar -->
        <div class="flex flex-wrap items-center justify-between gap-3">
            <span
                class="ed-label-sm uppercase tabular-nums"
                style="color: var(--ed-on-surface-variant)"
            >
                {{ loading ? "CARREGANDO..." : `${ciclos.length} CICLO(S)` }}
            </span>
            <button
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="openNovo"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Novo Ciclo</span>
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
                Carregando ciclos...
            </span>
        </div>

        <!-- Empty -->
        <div v-else-if="ciclos.length === 0" class="ed-empty-box">
            <Icon
                name="ph:calendar-blank-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhum ciclo cadastrado</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Programe o calendário de um módulo criando um ciclo
            </p>
            <button
                type="button"
                class="ed-btn-primary mt-5 inline-flex items-center gap-2 px-5 py-2.5"
                @click="openNovo"
            >
                <Icon name="ph:plus-bold" class="w-4 h-4" />
                <span>Programar Primeiro Ciclo</span>
            </button>
        </div>

        <!-- Grid -->
        <div v-else class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
            <article
                v-for="c in ciclos"
                :key="c.id"
                class="ed-oferta-card"
                @click="openEditar(c)"
            >
                <header
                    class="flex items-center justify-between gap-3 pb-3 border-b"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex flex-wrap items-center gap-1.5 min-w-0">
                        <span
                            class="ed-badge ed-badge--accent ed-label-sm uppercase tabular-nums"
                        >
                            {{
                                c.data_ini
                                    ? new Date(c.data_ini).getFullYear()
                                    : "—"
                            }}
                        </span>
                        <EdStatusPill
                            v-if="c.turno"
                            :label="c.turno"
                            variant="success"
                            :dot="false"
                        />
                    </div>

                    <div class="flex items-center gap-1 shrink-0" @click.stop>
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Editar"
                            aria-label="Editar ciclo"
                            @click="openEditar(c)"
                        >
                            <Icon name="ph:pencil-simple-bold" class="w-3.5 h-3.5" />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn ed-mini-btn--danger"
                            title="Excluir"
                            aria-label="Excluir ciclo"
                            @click="confirmDelete(c.id)"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </header>

                <div class="flex flex-col gap-1.5 min-w-0">
                    <h3 class="text-base font-semibold leading-snug truncate">
                        {{ c.descricao || "Ciclo Sem Nome" }}
                    </h3>
                    <p
                        class="text-xs flex items-center gap-1.5 min-w-0"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        <span class="ed-label-sm uppercase shrink-0">MÓDULO</span>
                        <span class="truncate font-medium" style="color: var(--ed-on-surface)">
                            {{ c.aca_modulo?.nome_modulo || "—" }}
                        </span>
                    </p>
                </div>

                <div
                    class="pt-3 border-t flex items-center justify-between gap-2 flex-wrap"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        PERÍODO
                    </span>
                    <div
                        class="flex items-center gap-1.5 ed-label-sm tabular-nums"
                        style="color: var(--ed-on-surface)"
                    >
                        <span>
                            {{
                                c.data_ini
                                    ? new Date(c.data_ini).toLocaleDateString("pt-BR")
                                    : "—"
                            }}
                        </span>
                        <Icon
                            name="ph:arrow-right-bold"
                            class="w-3 h-3 shrink-0"
                            style="color: var(--ed-outline)"
                        />
                        <span>
                            {{
                                c.data_fim
                                    ? new Date(c.data_fim).toLocaleDateString("pt-BR")
                                    : "—"
                            }}
                        </span>
                    </div>
                </div>

                <div
                    class="flex items-center justify-between gap-2"
                    style="color: var(--ed-on-surface-variant)"
                >
                    <span class="ed-label-sm uppercase">AULA</span>
                    <span class="ed-label-sm uppercase tabular-nums" style="color: var(--ed-on-surface)">
                        {{ c.quantidade_periodos || 1 }}
                        {{ (c.quantidade_periodos || 1) === 1 ? "PERÍODO" : "PERÍODOS" }}
                    </span>
                </div>
            </article>
        </div>

        <ModalCiclo
            v-model="showModal"
            :isEdit="isEdit"
            :cicloId="editData?.id || editData?.id_ciclo"
            :initialData="editData"
            :modulos="modulosDisponiveis"
            :cicloCtx="{
                simularCalendario,
                handleSaveCiclo,
                fetchDiasConfig,
                fetchEtapas,
                saveEtapa,
            }"
            @saved="handleSaved"
        />
        <OfertaModalConfirmacao
            v-model="showConfirmDelete"
            title="Excluir Ciclo"
            message="Tem certeza que deseja excluir este ciclo acadêmico?"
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

.ed-badge {
    padding: 3px 8px;
    border-radius: 2px;
    white-space: nowrap;
}

.ed-badge--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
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
