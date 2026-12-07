<script setup lang="ts">
import { onMounted, ref } from "vue";
import { useCalendarioSalas } from "~/composables/calendario-salas/useCalendarioSalas";
import { useToast } from "~/composables/useToast";

const props = defineProps<{
    idEntidade: string;
}>();

const emit = defineEmits<{
    (e: "refresh"): void;
}>();

const { fetchSalas, saveSala, deleteSala } = useCalendarioSalas();
const { showToast } = useToast();

const salas = ref<any[]>([]);
const isLoading = ref(false);
const showModal = ref(false);
const editingSala = ref<any>(null);
const formNome = ref("");
const formCor = ref("#8b5cf6");
const isSaving = ref(false);

const showConfirmDelete = ref(false);
const salaToDelete = ref<any>(null);
const isDeleting = ref(false);

const availableColors = [
    "#8b5cf6",
    "#ef4444",
    "#f59e0b",
    "#10b981",
    "#3b82f6",
    "#ec4899",
    "#14b8a6",
    "#f97316",
];

const loadSalas = async () => {
    isLoading.value = true;
    try {
        salas.value = (await fetchSalas(props.idEntidade)) || [];
    } catch (e: any) {
        showToast("Erro ao carregar salas: " + e.message, { type: "error" });
    } finally {
        isLoading.value = false;
    }
};

const openNew = () => {
    editingSala.value = null;
    formNome.value = "";
    formCor.value = "#8b5cf6";
    showModal.value = true;
};

const openEdit = (sala: any) => {
    editingSala.value = sala;
    formNome.value = sala.nome || "";
    formCor.value = sala.cor || "#8b5cf6";
    showModal.value = true;
};

const save = async () => {
    if (!formNome.value.trim()) return;
    isSaving.value = true;
    try {
        await saveSala({
            id: editingSala.value?.id || null,
            id_entidade: props.idEntidade,
            nome: formNome.value.trim(),
            cor: formCor.value,
        });
        showModal.value = false;
        await loadSalas();
        emit("refresh");
        showToast(
            editingSala.value
                ? "Sala atualizada com sucesso"
                : "Sala cadastrada com sucesso",
            { type: "success" },
        );
    } catch (e: any) {
        showToast("Erro ao salvar sala: " + e.message, { type: "error" });
    } finally {
        isSaving.value = false;
    }
};

const requestDelete = (sala: any) => {
    salaToDelete.value = sala;
    showConfirmDelete.value = true;
};

const confirmDelete = async () => {
    if (!salaToDelete.value?.id) return;
    isDeleting.value = true;
    try {
        await deleteSala(salaToDelete.value.id);
        showConfirmDelete.value = false;
        salaToDelete.value = null;
        await loadSalas();
        emit("refresh");
        showToast("Sala excluída com sucesso", { type: "info" });
    } catch (e: any) {
        showToast("Erro ao excluir sala: " + e.message, { type: "error" });
    } finally {
        isDeleting.value = false;
    }
};

defineExpose({ openNew });

onMounted(loadSalas);
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Toolbar / Section Header -->
        <div
            class="flex items-center justify-between gap-3 pb-3 border-b flex-wrap"
            style="border-color: var(--ed-outline-variant)"
        >
            <div class="flex items-center gap-3 flex-wrap">
                <span
                    class="ed-label-md uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Espaços Físicos
                </span>
                <span
                    class="ed-label-sm uppercase tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ isLoading ? "CARREGANDO..." : `${salas.length} SALA(S)` }}
                </span>
            </div>

            <button
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="openNew"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Nova Sala</span>
            </button>
        </div>

        <!-- Loading -->
        <div
            v-if="isLoading"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando salas...
            </span>
        </div>

        <!-- Empty -->
        <div v-else-if="salas.length === 0" class="ed-empty-box">
            <Icon
                name="ph:door-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhuma sala cadastrada</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Cadastre os espaços físicos disponíveis para reserva
            </p>
            <button
                type="button"
                class="ed-btn-primary mt-5 inline-flex items-center gap-2 px-5 py-2.5"
                @click="openNew"
            >
                <Icon name="ph:plus-bold" class="w-4 h-4" />
                <span>Criar Primeira Sala</span>
            </button>
        </div>

        <!-- Grid -->
        <div v-else class="grid grid-cols-1 md:grid-cols-2 gap-4">
            <article
                v-for="sala in salas"
                :key="sala.id"
                class="ed-sala-card"
                :style="{
                    borderLeft: `4px solid ${sala.cor || 'var(--ed-secondary)'}`,
                }"
                @click="openEdit(sala)"
            >
                <div class="flex items-center justify-between gap-3">
                    <div class="flex items-center gap-3 min-w-0 flex-1">
                        <div
                            class="ed-sala-avatar"
                            :style="{
                                backgroundColor: `color-mix(in srgb, ${sala.cor || '#8b5cf6'} 16%, var(--ed-surface-low))`,
                                borderColor: `color-mix(in srgb, ${sala.cor || '#8b5cf6'} 45%, var(--ed-outline-variant))`,
                            }"
                        >
                            {{ (sala.nome || "?").charAt(0).toUpperCase() }}
                        </div>

                        <div class="flex flex-col gap-1 min-w-0 flex-1">
                            <h3 class="text-base font-semibold leading-snug truncate">
                                {{ sala.nome }}
                            </h3>
                            <div class="flex items-center gap-2 flex-wrap">
                                <span
                                    class="ed-color-tag ed-label-sm uppercase tabular-nums"
                                >
                                    <span
                                        class="ed-color-dot"
                                        :style="{
                                            backgroundColor:
                                                sala.cor || '#8b5cf6',
                                        }"
                                    />
                                    {{ sala.cor || "#8b5cf6" }}
                                </span>
                                <span
                                    v-if="
                                        sala.capacidade !== null &&
                                        sala.capacidade !== undefined
                                    "
                                    class="ed-label-sm uppercase tabular-nums"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    {{ sala.capacidade }} LUGARES
                                </span>
                            </div>
                        </div>
                    </div>

                    <div class="flex items-center gap-1.5 shrink-0" @click.stop>
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Editar"
                            aria-label="Editar sala"
                            @click="openEdit(sala)"
                        >
                            <Icon
                                name="ph:pencil-simple-bold"
                                class="w-3.5 h-3.5"
                            />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn ed-mini-btn--danger"
                            title="Excluir"
                            aria-label="Excluir sala"
                            @click="requestDelete(sala)"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </div>
            </article>
        </div>

        <!-- Modal Criar / Editar Sala -->
        <EdModal
            :modelValue="showModal"
            :title="editingSala ? 'Editar Sala' : 'Nova Sala'"
            eyebrow="CALENDÁRIO DE SALAS • ESPAÇOS"
            subtitle="Cadastro de espaço físico"
            size="md"
            closeButtonClass="ds-modal-close-btn"
            @update:modelValue="showModal = $event"
        >
            <form
                id="form-sala"
                class="flex flex-col gap-5"
                @submit.prevent="save"
            >
                <section class="flex flex-col gap-3">
                    <div class="ed-section-head">
                        <h3 class="ed-label-md uppercase">01 / IDENTIFICAÇÃO</h3>
                    </div>

                    <label class="ed-field-group">
                        <span class="ed-field-label ed-label-sm uppercase">
                            NOME DA SALA *
                        </span>
                        <input
                            v-model="formNome"
                            type="text"
                            required
                            placeholder="Ex: Sala 101, Laboratório 2..."
                            class="ed-input"
                        />
                    </label>
                </section>

                <section class="flex flex-col gap-3">
                    <div class="ed-section-head">
                        <h3 class="ed-label-md uppercase">
                            02 / COR DE IDENTIFICAÇÃO
                        </h3>
                    </div>

                    <div class="flex flex-wrap items-center gap-2.5">
                        <button
                            v-for="color in availableColors"
                            :key="color"
                            type="button"
                            :aria-label="`Selecionar cor ${color}`"
                            :aria-pressed="formCor === color"
                            class="ed-swatch-btn"
                            :class="{
                                'ed-swatch-btn--active': formCor === color,
                            }"
                            :style="{ backgroundColor: color }"
                            @click="formCor = color"
                        >
                            <Icon
                                v-if="formCor === color"
                                name="ph:check-bold"
                                class="w-4 h-4 text-white drop-shadow"
                            />
                        </button>
                    </div>
                </section>
            </form>

            <template #footer>
                <div class="flex items-center justify-end gap-2.5 w-full">
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        :disabled="isSaving"
                        @click="showModal = false"
                    >
                        Cancelar
                    </button>
                    <button
                        type="submit"
                        form="form-sala"
                        class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                        :disabled="isSaving || !formNome.trim()"
                    >
                        <span v-if="isSaving" class="ed-btn-spinner" />
                        <span>{{ isSaving ? "Salvando..." : "Salvar" }}</span>
                    </button>
                </div>
            </template>
        </EdModal>

        <!-- Modal Confirmação Exclusão -->
        <EdModal
            :modelValue="showConfirmDelete"
            title="Excluir Sala"
            eyebrow="AÇÃO IRREVERSÍVEL • CONFIRMAÇÃO"
            eyebrowTone="error"
            size="sm"
            closeButtonClass="ds-modal-close-btn"
            @update:modelValue="showConfirmDelete = $event"
        >
            <div class="ed-confirm-box">
                <Icon
                    name="ph:warning-circle-bold"
                    class="w-5 h-5 shrink-0 mt-0.5"
                />
                <div class="flex flex-col gap-1 min-w-0">
                    <span class="ed-label-sm uppercase font-semibold">
                        CONFIRMAR EXCLUSÃO
                    </span>
                    <p class="text-sm leading-relaxed break-words">
                        Tem certeza que deseja excluir a sala
                        <strong>{{ salaToDelete?.nome }}</strong>?
                    </p>
                </div>
            </div>

            <template #footer>
                <div class="flex items-center justify-end gap-2.5 w-full">
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        :disabled="isDeleting"
                        @click="showConfirmDelete = false"
                    >
                        Cancelar
                    </button>
                    <button
                        type="button"
                        class="ed-btn-danger px-5 py-2 inline-flex items-center gap-2"
                        :disabled="isDeleting"
                        @click="confirmDelete"
                    >
                        <span v-if="isDeleting" class="ed-btn-spinner" />
                        <span>{{ isDeleting ? "Excluindo..." : "Excluir" }}</span>
                    </button>
                </div>
            </template>
        </EdModal>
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

.ed-sala-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 16px 18px;
    min-width: 0;
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-sala-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-sala-avatar {
    width: 40px;
    height: 40px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface);
    font-family: var(--ed-font-display);
    font-weight: 700;
    font-size: 16px;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-color-tag {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 2px 7px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
    font-size: 10px;
}

.ed-color-dot {
    width: 8px;
    height: 8px;
    border-radius: 9999px;
    flex-shrink: 0;
}

.ed-mini-btn {
    width: 30px;
    height: 30px;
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

.ed-section-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding-bottom: 8px;
    border-bottom: 1px solid var(--ed-outline-variant);
    color: var(--ed-secondary);
}

.ed-field-group {
    display: flex;
    flex-direction: column;
    gap: 6px;
}

.ed-field-label {
    color: var(--ed-on-surface-variant);
}

.ed-input {
    width: 100%;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-body);
    font-size: 14px;
    line-height: 20px;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}

.ed-swatch-btn {
    width: 34px;
    height: 34px;
    border-radius: 4px;
    border: 1px solid rgba(0, 0, 0, 0.12);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    transition: transform 100ms ease-out, outline-color 100ms ease-out;
}

.ed-swatch-btn:hover {
    transform: translateY(-1px);
}

.ed-swatch-btn--active {
    outline: 2px solid var(--ed-on-surface);
    outline-offset: 2px;
}

.ed-confirm-box {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    padding: 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edSalaSpin 0.8s linear infinite;
}

@keyframes edSalaSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
