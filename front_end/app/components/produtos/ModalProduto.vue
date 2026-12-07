<script setup lang="ts">
import { computed, toRef } from "vue";
import { useProdutoForm } from "~/composables/produtos/useProdutoForm";

const props = defineProps<{
    produto: any | null;
    programas: any[];
    programaFiltro?: string | null;
    onSave: (data: any) => Promise<boolean>;
}>();

const emit = defineEmits<{ close: [] }>();

const {
    form,
    saving,
    errorMessage,
    programasOptions,
    canSave,
    handleSave,
} = useProdutoForm({
    produto: toRef(props, "produto"),
    programaFiltro: toRef(props, "programaFiltro"),
    programas: toRef(props, "programas"),
    onSave: (data) => props.onSave(data),
});

const programasDropdownOptions = computed(() =>
    programasOptions.value.map((p: any) => ({
        value: String(p.id),
        label: String(p.nome),
    })),
);
</script>

<template>
    <EdModal
        :modelValue="true"
        :title="produto ? 'Editar Produto' : 'Novo Produto'"
        eyebrow="CATÁLOGO COMERCIAL • PRODUTO"
        :subtitle="
            produto
                ? 'Altere os dados do produto'
                : 'Crie um novo produto comercial'
        "
        size="md"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="(v) => !v && emit('close')"
    >
        <div v-if="errorMessage" class="ed-alert-error ed-label-sm">
            {{ errorMessage }}
        </div>

        <!-- 01 / Vínculo e Identificação -->
        <section class="flex flex-col gap-4">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">
                    01 / VÍNCULO E IDENTIFICAÇÃO
                </h3>
            </div>

            <div class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    PROGRAMA *
                </span>
                <EdDropdown
                    v-model="form.id_programa"
                    :options="programasDropdownOptions"
                    placeholder="Selecione o programa..."
                    ariaLabel="Programa do produto"
                    variant="outlined"
                />
            </div>

            <label class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    NOME DO PRODUTO *
                </span>
                <input
                    v-model="form.nome_produto"
                    type="text"
                    placeholder="Ex: Curso Completo, Mentoria Premium"
                    class="ed-input"
                />
            </label>

            <label class="ed-field-group">
                <div class="flex items-center gap-2">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DESCRIÇÃO
                    </span>
                    <span class="ed-opt-tag ed-label-sm uppercase">
                        OPCIONAL
                    </span>
                </div>
                <textarea
                    v-model="form.descricao"
                    rows="2"
                    placeholder="Descrição opcional do produto"
                    class="ed-input ed-textarea"
                />
            </label>
        </section>

        <!-- 02 / Disponibilidade -->
        <section class="flex flex-col gap-4">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">02 / DISPONIBILIDADE</h3>
            </div>

            <label for="chk-ativo" class="ed-check-box">
                <input
                    id="chk-ativo"
                    v-model="form.is_ativo"
                    type="checkbox"
                    class="ed-checkbox"
                />
                <span class="text-xs font-semibold select-none">
                    Produto ativo para comercialização
                </span>
            </label>
        </section>

        <template #footer>
            <div class="flex items-center justify-end gap-2.5 w-full">
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2"
                    :disabled="saving"
                    @click="emit('close')"
                >
                    Cancelar
                </button>
                <button
                    type="button"
                    class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                    :disabled="!canSave || saving"
                    @click="handleSave"
                >
                    <span v-if="saving" class="ed-btn-spinner" />
                    <span>
                        {{
                            saving
                                ? "Salvando..."
                                : produto
                                  ? "Salvar"
                                  : "Criar Produto"
                        }}
                    </span>
                </button>
            </div>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-section-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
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

.ed-opt-tag {
    padding: 1px 6px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    font-size: 10px;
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

.ed-textarea {
    resize: none;
    line-height: 1.5;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}

.ed-check-box {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 12px 14px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: border-color 120ms ease-out;
}

.ed-check-box:hover {
    border-color: var(--ed-border-strong);
}

.ed-checkbox {
    width: 16px;
    height: 16px;
    accent-color: var(--ed-secondary);
    cursor: pointer;
    flex-shrink: 0;
}

.ed-alert-error {
    padding: 10px 12px;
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
    animation: edProdSpin 0.8s linear infinite;
}

@keyframes edProdSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
