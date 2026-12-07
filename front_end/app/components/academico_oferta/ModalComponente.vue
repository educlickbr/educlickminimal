<script setup lang="ts">
import { reactive, watch } from "vue";

interface ComponenteForm {
    nome_componente: string;
    descricao: string | null;
}

const props = withDefaults(
    defineProps<{
        modelValue: boolean;
        isEdit?: boolean;
        initialData?: { nome_componente?: string; descricao?: string } | null;
    }>(),
    {
        isEdit: false,
        initialData: null,
    },
);

const emit = defineEmits<{
    "update:modelValue": [value: boolean];
    save: [value: ComponenteForm];
}>();

const form = reactive<ComponenteForm>({
    nome_componente: "",
    descricao: null,
});

watch(
    [() => props.modelValue, () => props.initialData],
    ([isOpen, val]) => {
        if (!isOpen && !val) return;
        if (val) {
            form.nome_componente = val.nome_componente || "";
            form.descricao = val.descricao || null;
        } else {
            form.nome_componente = "";
            form.descricao = null;
        }
    },
    { immediate: true },
);

function fechar() {
    emit("update:modelValue", false);
}

function handleSubmit(): void {
    emit("save", { ...form });
    // Reset apenas se não for edição (novo registro)
    if (!props.isEdit) {
        form.nome_componente = "";
        form.descricao = null;
    }
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        :title="isEdit ? 'Editar Componente' : 'Novo Componente'"
        eyebrow="OFERTA ACADÊMICA • COMPONENTES"
        subtitle="Componente educacional / curricular"
        size="md"
        @close="fechar"
    >
        <form
            id="form-componente"
            class="flex flex-col gap-4"
            @submit.prevent="handleSubmit"
        >
            <label class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    NOME DO COMPONENTE *
                </span>
                <input
                    v-model="form.nome_componente"
                    type="text"
                    required
                    autocomplete="off"
                    placeholder="Ex: Matemática, Língua Portuguesa..."
                    class="ed-input"
                />
            </label>

            <label class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase flex items-center gap-2">
                    <span>DESCRIÇÃO</span>
                    <span class="ed-optional-tag">OPCIONAL</span>
                </span>
                <textarea
                    :value="form.descricao ?? ''"
                    rows="4"
                    placeholder="Descreva o objetivo ou ementa deste componente..."
                    class="ed-input ed-textarea"
                    @input="
                        form.descricao =
                            ($event.target as HTMLTextAreaElement).value || null
                    "
                />
            </label>
        </form>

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
                    type="submit"
                    form="form-componente"
                    class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                >
                    <Icon name="ph:check-bold" class="w-3.5 h-3.5" />
                    <span>
                        {{ isEdit ? "Salvar Alterações" : "Criar Componente" }}
                    </span>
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

.ed-optional-tag {
    padding: 1px 6px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    font-size: 9px;
    line-height: 14px;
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
    resize: vertical;
    min-height: 96px;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}
</style>
