<script setup lang="ts">
defineProps<{
    formArea: { id: string | null; nome_area: string; descricao: string };
    areasDisponiveis: any[];
    loadingListAreas: boolean;
    loadingArea: boolean;
}>();

defineEmits<{
    saveArea: [];
    resetFormArea: [];
    editArea: [a: any];
    deleteArea: [id: string];
}>();
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Form criar/editar área -->
        <section class="ed-subpanel">
            <div class="ed-section-head">
                <h4
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-secondary)"
                >
                    01 /
                    {{
                        formArea.id
                            ? "EDITAR ÁREA"
                            : "NOVA ÁREA EDUCACIONAL"
                    }}
                </h4>
            </div>

            <div class="flex flex-col sm:flex-row sm:items-end gap-3">
                <label class="ed-field-group flex-1 min-w-0">
                    <span class="ed-field-label ed-label-sm uppercase">
                        NOME DA ÁREA
                    </span>
                    <input
                        v-model="formArea.nome_area"
                        type="text"
                        placeholder="Ex: Exatas, Saúde, Humanas..."
                        class="ed-input"
                    />
                </label>

                <div class="flex items-center gap-2 shrink-0">
                    <button
                        type="button"
                        class="ed-btn-primary px-4 py-2"
                        :disabled="loadingArea || !formArea.nome_area.trim()"
                        @click="$emit('saveArea')"
                    >
                        {{
                            loadingArea
                                ? "Salvando..."
                                : formArea.id
                                  ? "Atualizar"
                                  : "Criar Área"
                        }}
                    </button>
                    <button
                        v-if="formArea.id"
                        type="button"
                        class="ed-icon-btn"
                        title="Cancelar edição"
                        aria-label="Cancelar edição"
                        @click="$emit('resetFormArea')"
                    >
                        <Icon name="ph:x-bold" class="w-3.5 h-3.5" />
                    </button>
                </div>
            </div>
        </section>

        <!-- Lista de áreas -->
        <section class="flex flex-col gap-3">
            <div class="flex items-center justify-between gap-2">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    02 / ÁREAS CADASTRADAS
                </span>
                <span class="ed-count-badge ed-label-sm tabular-nums">
                    {{ areasDisponiveis.length }}
                </span>
            </div>

            <div v-if="loadingListAreas" class="py-6 flex justify-center">
                <div class="ed-spinner" />
            </div>

            <div
                v-else-if="areasDisponiveis.length === 0"
                class="ed-empty-box"
            >
                <Icon
                    name="ph:compass-bold"
                    class="w-7 h-7 mb-2"
                    style="color: var(--ed-outline)"
                />
                <p
                    class="text-xs"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Nenhuma área cadastrada para esta entidade.
                </p>
            </div>

            <div v-else class="flex flex-col gap-2">
                <div
                    v-for="a in areasDisponiveis"
                    :key="a.id"
                    class="ed-area-row"
                >
                    <span class="ed-area-dot" aria-hidden="true" />
                    <span class="flex-1 min-w-0 text-sm font-medium truncate">
                        {{ a.nome_area }}
                    </span>
                    <div class="flex items-center gap-1 shrink-0">
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Editar"
                            aria-label="Editar área"
                            @click="$emit('editArea', a)"
                        >
                            <Icon name="ph:pencil-simple-bold" class="w-3.5 h-3.5" />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn ed-mini-btn--danger"
                            title="Excluir"
                            aria-label="Excluir área"
                            @click="$emit('deleteArea', a.id)"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </div>
            </div>
        </section>
    </div>
</template>

<style scoped>
.ed-subpanel {
    display: flex;
    flex-direction: column;
    gap: 14px;
    padding: 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-section-head {
    padding-bottom: 8px;
    border-bottom: 1px solid var(--ed-outline-variant);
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

.ed-count-badge {
    padding: 2px 8px;
    border-radius: 2px;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-empty-box {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 28px 16px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    text-align: center;
}

.ed-area-row {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 10px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    transition: border-color 100ms ease-out;
}

.ed-area-row:hover {
    border-color: var(--ed-on-surface);
}

.ed-area-dot {
    width: 6px;
    height: 6px;
    border-radius: 9999px;
    flex-shrink: 0;
    background-color: var(--ed-secondary);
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
