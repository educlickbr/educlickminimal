<script setup lang="ts">
import { ref, watch } from "vue";
import { useToast } from "~/composables/useToast";

const props = defineProps<{
    modelValue: boolean;
    isEdit: boolean;
    initialData?: any;
    onSave: (data: any) => Promise<boolean>;
}>();

const emit = defineEmits(["update:modelValue", "saved"]);
const toast = useToast();

const loading = ref(false);

const form = ref({
    id: null as string | null,
    nome_interno: "",
    label: "",
    placeholder: "",
    tipo_pergunta: "text",
    opcoes: [] as string[],
});

const tiposPergunta = [
    { value: "text", label: "TEXTO CURTO" },
    { value: "textarea", label: "TEXTO LONGO" },
    { value: "select", label: "CAIXA DE SELEÇÃO" },
    { value: "radio", label: "MÚLTIPLA ESCOLHA (ÚNICA)" },
    { value: "checkbox", label: "MÚLTIPLA ESCOLHA (MÚLTIPLA)" },
    { value: "data", label: "DATA" },
    { value: "file", label: "ARQUIVO / UPLOAD" },
];

watch(
    () => props.modelValue,
    (isOpen) => {
        if (isOpen) {
            if (props.isEdit && props.initialData) {
                form.value = {
                    id: props.initialData.id,
                    nome_interno: props.initialData.nome_interno,
                    label: props.initialData.label,
                    placeholder: props.initialData.placeholder || "",
                    tipo_pergunta:
                        props.initialData.tipo_pergunta === "date"
                            ? "data"
                            : props.initialData.tipo_pergunta || "text",
                    opcoes: Array.isArray(props.initialData.opcoes)
                        ? [...props.initialData.opcoes]
                        : [],
                };
            } else {
                form.value = {
                    id: null,
                    nome_interno: "",
                    label: "",
                    placeholder: "",
                    tipo_pergunta: "text",
                    opcoes: [],
                };
            }
        }
    },
    { immediate: true },
);

function fechar() {
    emit("update:modelValue", false);
}

function autoFillNomeInterno() {
    if (!props.isEdit && !form.value.nome_interno && form.value.label) {
        form.value.nome_interno = form.value.label
            .toLowerCase()
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .replace(/[^a-z0-9]+/g, "_")
            .replace(/(^_|_$)/g, "");
    }
}

function addOption() {
    form.value.opcoes.push("");
}

function removeOption(idx: number) {
    form.value.opcoes.splice(idx, 1);
}

async function salvar() {
    if (
        !form.value.label ||
        !form.value.nome_interno ||
        !form.value.tipo_pergunta
    ) {
        toast.showToast("Preencha os campos obrigatórios", { type: "error" });
        return;
    }

    loading.value = true;
    try {
        const success = await props.onSave({
            id: form.value.id,
            nome_interno: form.value.nome_interno,
            label: form.value.label,
            placeholder: form.value.placeholder,
            tipo_pergunta: form.value.tipo_pergunta,
            opcoes: ["select", "radio", "checkbox"].includes(
                form.value.tipo_pergunta,
            )
                ? form.value.opcoes
                : null,
        });

        if (success) {
            emit("saved");
        }
    } catch (e: any) {
        toast.showToast(e.message || "Erro de comunicação", { type: "error" });
    } finally {
        loading.value = false;
    }
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        :title="isEdit ? 'Editar Pergunta' : 'Nova Pergunta'"
        eyebrow="BANCO DE PERGUNTAS"
        subtitle="Configure este campo para reutilizar nos formulários."
        size="md"
        @close="fechar"
    >
        <div class="flex flex-col gap-4">
            <label class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    TÍTULO / LABEL DA PERGUNTA *
                </span>
                <input
                    v-model="form.label"
                    type="text"
                    placeholder="Ex: Qual o seu nome completo?"
                    class="ed-input"
                    @blur="autoFillNomeInterno"
                />
            </label>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        NOME INTERNO (ÚNICO) *
                    </span>
                    <input
                        v-model="form.nome_interno"
                        type="text"
                        placeholder="Ex: nome_completo"
                        class="ed-input ed-input--mono"
                    />
                </label>

                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        TIPO DE RESPOSTA *
                    </span>
                    <EdDropdown
                        v-model="form.tipo_pergunta"
                        :options="tiposPergunta"
                        aria-label="Tipo de resposta"
                        variant="outlined"
                    />
                </div>
            </div>

            <label class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    PLACEHOLDER (TEXTO DE AJUDA)
                </span>
                <input
                    v-model="form.placeholder"
                    type="text"
                    placeholder="Ex: Digite igual consta no RG..."
                    class="ed-input"
                />
            </label>

            <!-- Opções para select / radio / checkbox -->
            <div
                v-if="
                    ['select', 'radio', 'checkbox'].includes(form.tipo_pergunta)
                "
                class="ed-options-box"
            >
                <div class="flex items-center justify-between gap-2 mb-3">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-secondary)"
                    >
                        OPÇÕES DA LISTA
                    </span>
                    <button
                        type="button"
                        class="ed-add-opt-btn ed-label-sm uppercase"
                        @click="addOption"
                    >
                        + Adicionar Opção
                    </button>
                </div>

                <div
                    v-if="form.opcoes.length === 0"
                    class="text-xs text-center py-3"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Nenhuma opção adicionada.
                </div>

                <div
                    v-else
                    class="flex flex-col gap-2 max-h-[160px] overflow-y-auto ed-scrollbar pr-1"
                >
                    <div
                        v-for="(_, idx) in form.opcoes"
                        :key="idx"
                        class="flex items-center gap-2"
                    >
                        <input
                            v-model="form.opcoes[idx]"
                            type="text"
                            placeholder="Opção (ex: Sim)"
                            class="ed-input flex-1"
                        />
                        <button
                            type="button"
                            class="ed-icon-btn ed-remove-opt-btn shrink-0"
                            aria-label="Remover opção"
                            @click="removeOption(idx)"
                        >
                            <Icon name="ph:x-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </div>
            </div>
        </div>

        <template #footer>
            <div class="flex items-center justify-end gap-2.5 w-full">
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2"
                    @click="fechar"
                >
                    Cancelar
                </button>
                <button
                    type="button"
                    class="ed-btn-primary px-5 py-2"
                    :disabled="loading"
                    @click="salvar"
                >
                    {{ loading ? "Salvando..." : "Salvar Pergunta" }}
                </button>
            </div>
        </template>
    </EdModal>
</template>

<style scoped>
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

.ed-input--mono {
    font-family: var(--ed-font-mono);
    font-size: 13px;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}

.ed-options-box {
    padding: 14px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
}

.ed-add-opt-btn {
    padding: 4px 10px;
    border-radius: 2px;
    border: 1px solid var(--ed-border-strong);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: background-color 100ms ease-out, color 100ms ease-out;
}

.ed-add-opt-btn:hover {
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ed-remove-opt-btn:hover {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
}
</style>
