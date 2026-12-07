<script setup lang="ts">
import { reactive, ref, watch } from "vue";

const props = defineProps<{
    modelValue: boolean;
    isEdit?: boolean;
    areaId?: string | null;
    initialData?: any | null;
    /** Função de save injetada pelo composable da tab */
    onSave: (data: {
        id: string | null;
        nome_area: string;
        descricao: string;
    }) => Promise<boolean>;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: boolean];
    saved: [];
}>();

const loading = ref(false);

const formArea = reactive({
    id: null as string | null,
    nome_area: "",
    descricao: "",
});

watch(
    () => props.modelValue,
    (val) => {
        if (val) {
            if (props.initialData) {
                formArea.id = props.areaId || props.initialData.id;
                formArea.nome_area = props.initialData.nome_area || "";
                formArea.descricao = props.initialData.descricao || "";
            } else {
                formArea.id = null;
                formArea.nome_area = "";
                formArea.descricao = "";
            }
        }
    },
    { immediate: true },
);

function fechar() {
    emit("update:modelValue", false);
}

async function handleSave() {
    if (!formArea.nome_area.trim()) return;

    loading.value = true;
    const ok = await props.onSave({ ...formArea });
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
        :title="isEdit ? 'Editar Área Educacional' : 'Nova Área Educacional'"
        eyebrow="OFERTA ACADÊMICA • ÁREAS"
        subtitle="Organização e categorização da oferta"
        size="md"
        @close="fechar"
    >
        <div class="flex flex-col gap-4">
            <label class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    NOME DA ÁREA *
                </span>
                <input
                    v-model="formArea.nome_area"
                    type="text"
                    placeholder="Ex: Pós-Graduação, Saúde, Exatas..."
                    class="ed-input"
                />
            </label>

            <label class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase flex items-center gap-2">
                    <span>DESCRIÇÃO</span>
                    <span class="ed-optional-tag">OPCIONAL</span>
                </span>
                <textarea
                    v-model="formArea.descricao"
                    rows="4"
                    placeholder="Breve descrição dos cursos que compõem esta área..."
                    class="ed-input ed-textarea"
                />
            </label>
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
                    class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                    :disabled="loading || !formArea.nome_area.trim()"
                    @click="handleSave"
                >
                    <span v-if="loading" class="ed-btn-spinner" />
                    <span>
                        {{
                            loading
                                ? "Salvando..."
                                : isEdit
                                  ? "Atualizar Área"
                                  : "Criar Área"
                        }}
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

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edAreaSpin 0.8s linear infinite;
}

@keyframes edAreaSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
