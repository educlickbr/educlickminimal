<script setup lang="ts">
import { reactive, ref, watch } from "vue";

const props = defineProps<{
    modelValue: boolean;
    isEdit?: boolean;
    feriadoId?: string | null;
    initialData?: any | null;
    idEntidade?: string | null;
    onSave: (payload: any) => Promise<boolean>;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: boolean];
    saved: [];
}>();

const loading = ref(false);

const formFeriado = reactive({
    id: null as string | null,
    nome: "",
    data: "",
    recorrente_anual: false,
});

watch(
    () => props.modelValue,
    (val) => {
        if (val) {
            if (props.initialData) {
                formFeriado.id =
                    props.feriadoId || props.initialData.id || null;
                formFeriado.nome = props.initialData.nome || "";
                formFeriado.data = props.initialData.data
                    ? String(props.initialData.data).slice(0, 10)
                    : "";
                formFeriado.recorrente_anual =
                    !!props.initialData.recorrente_anual;
            } else {
                formFeriado.id = null;
                formFeriado.nome = "";
                formFeriado.data = new Date().toISOString().slice(0, 10);
                formFeriado.recorrente_anual = false;
            }
        }
    },
    { immediate: true },
);

async function handleSave() {
    if (!formFeriado.nome.trim() || !formFeriado.data) return;

    loading.value = true;
    try {
        const success = await props.onSave({
            ...formFeriado,
            id_entidade: props.idEntidade,
        });
        if (success) {
            emit("saved");
            emit("update:modelValue", false);
        }
    } catch {
        // O composable já exibe a mensagem de erro com o toast do contexto.
    } finally {
        loading.value = false;
    }
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        :title="isEdit ? 'Editar Feriado / Recesso' : 'Novo Feriado / Recesso'"
        eyebrow="CALENDÁRIO ACADÊMICO • FERIADOS"
        subtitle="Gestão de datas não letivas"
        size="md"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="emit('update:modelValue', $event)"
    >
        <!-- 01 / Identificação e Data -->
        <section class="flex flex-col gap-4">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">01 / IDENTIFICAÇÃO E DATA</h3>
            </div>

            <label class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    NOME DO FERIADO *
                </span>
                <input
                    v-model="formFeriado.nome"
                    type="text"
                    placeholder="Ex: Tiradentes, Padroeira local..."
                    class="ed-input"
                />
            </label>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4 items-end">
                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DATA *
                    </span>
                    <input
                        v-model="formFeriado.data"
                        type="date"
                        class="ed-input tabular-nums"
                    />
                </label>

                <label class="ed-check-card">
                    <input
                        v-model="formFeriado.recorrente_anual"
                        type="checkbox"
                        class="ed-checkbox-native"
                    />
                    <div class="flex flex-col gap-0.5 min-w-0">
                        <span class="text-xs font-semibold">
                            Recorrente Anual
                        </span>
                        <span
                            class="text-[11px]"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Repete todo ano nesta data
                        </span>
                    </div>
                </label>
            </div>
        </section>

        <template #footer>
            <div class="flex items-center justify-end gap-2.5 w-full">
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2"
                    :disabled="loading"
                    @click="emit('update:modelValue', false)"
                >
                    Cancelar
                </button>
                <button
                    type="button"
                    class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                    :disabled="
                        loading || !formFeriado.nome.trim() || !formFeriado.data
                    "
                    @click="handleSave"
                >
                    <span v-if="loading" class="ed-btn-spinner" />
                    <span>
                        {{
                            loading
                                ? "Salvando..."
                                : isEdit
                                  ? "Atualizar Feriado"
                                  : "Salvar Feriado"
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

.ed-check-card {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
    cursor: pointer;
    min-height: 40px;
    transition: border-color 100ms ease-out;
}

.ed-check-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-checkbox-native {
    width: 16px;
    height: 16px;
    accent-color: var(--ed-secondary);
    cursor: pointer;
    flex-shrink: 0;
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edFeriadoSpin 0.8s linear infinite;
}

@keyframes edFeriadoSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
