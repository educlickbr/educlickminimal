<script setup lang="ts">
import { reactive, ref, watch } from "vue";

const props = defineProps<{
    modelValue: boolean;
    isEdit?: boolean;
    initialData?: any | null;
    onSave: (data: {
        id: string | null;
        titulo: string;
        descricao: string;
        cor_ident: string;
    }) => Promise<boolean>;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: boolean];
    saved: [];
}>();

const loading = ref(false);

const form = reactive({
    id: null as string | null,
    titulo: "",
    descricao: "",
    cor_ident: "",
});

watch(
    () => props.modelValue,
    (val) => {
        if (val) {
            if (props.initialData) {
                form.id = props.initialData.id;
                form.titulo = props.initialData.titulo || "";
                form.descricao = props.initialData.descricao || "";
                form.cor_ident = props.initialData.cor_ident || "";
            } else {
                form.id = null;
                form.titulo = "";
                form.descricao = "";
                form.cor_ident = "";
            }
        }
    },
    { immediate: true },
);

async function handleSave() {
    if (!form.titulo.trim()) return;

    loading.value = true;
    const ok = await props.onSave({ ...form });
    loading.value = false;

    if (ok) {
        emit("saved");
        emit("update:modelValue", false);
    }
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        :title="isEdit ? 'Editar Bloco' : 'Novo Bloco'"
        eyebrow="REPOSITÓRIO • BLOCOS"
        subtitle="Agrupamento de conteúdo no repositório"
        size="sm"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="$emit('update:modelValue', $event)"
    >
        <div class="flex flex-col gap-5">
            <!-- 01 / Identificação -->
            <div class="flex flex-col gap-4">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-secondary)"
                >
                    01 / IDENTIFICAÇÃO DO BLOCO
                </span>

                <div class="flex flex-col gap-1.5">
                    <label
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Título *
                    </label>
                    <input
                        v-model="form.titulo"
                        type="text"
                        placeholder="Ex: Introdução ao Roteiro"
                        class="ed-input"
                    />
                </div>

                <div class="flex flex-col gap-1.5">
                    <label
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Descrição (Opcional)
                    </label>
                    <textarea
                        v-model="form.descricao"
                        rows="3"
                        placeholder="Descreva o conteúdo deste bloco..."
                        class="ed-input resize-none"
                    />
                </div>
            </div>

            <!-- 02 / Identidade Visual -->
            <div
                class="pt-4 border-t flex flex-col gap-2"
                style="border-color: var(--ed-outline-variant)"
            >
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    02 / COR DE IDENTIFICAÇÃO (OPCIONAL)
                </span>
                <div class="flex items-center gap-3">
                    <input
                        v-model="form.cor_ident"
                        type="color"
                        class="ed-color-picker"
                        aria-label="Selecionar cor do bloco"
                    />
                    <input
                        v-model="form.cor_ident"
                        type="text"
                        placeholder="#7c3aed"
                        class="ed-input font-mono flex-1"
                    />
                </div>
            </div>
        </div>

        <template #footer>
            <button
                type="button"
                class="ed-btn-secondary px-4 py-2 text-xs"
                @click="$emit('update:modelValue', false)"
            >
                Cancelar
            </button>
            <button
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-5 py-2 text-xs"
                :disabled="loading || !form.titulo.trim()"
                @click="handleSave"
            >
                <span v-if="loading" class="ed-spinner !w-3.5 !h-3.5" />
                <span>
                    {{
                        loading
                            ? "Salvando..."
                            : isEdit
                              ? "Atualizar Bloco"
                              : "Criar Bloco"
                    }}
                </span>
            </button>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-input {
    width: 100%;
    padding: 9px 12px !important;
    border-radius: 4px !important;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-size: 0.8125rem;
    outline: none;
    transition: border-color 0.15s ease;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
}

.ed-color-picker {
    width: 40px;
    height: 38px;
    padding: 2px !important;
    border-radius: 4px !important;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    cursor: pointer;
    flex-shrink: 0;
}
</style>
