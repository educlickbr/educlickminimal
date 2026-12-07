<script setup lang="ts">
import { computed, reactive, ref, watch } from "vue";

const props = defineProps<{
    modelValue: boolean;
    isEdit?: boolean;
    eventoId?: string | null;
    initialData?: any | null;
    idEntidade?: string | null;
    onSave: (payload: any) => Promise<boolean>;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: boolean];
    saved: [];
}>();

const loading = ref(false);

const formEvento = reactive({
    id: null as string | null,
    nome_evento: "",
    data_inicio: "",
    duracao: 1,
    sobrescrever_calendario: false,
    descricao: "",
});

const calculatedDataFim = computed(() => {
    if (!formEvento.data_inicio) return "";
    const date = new Date(formEvento.data_inicio + "T12:00:00");
    date.setDate(
        date.getDate() + (parseInt(formEvento.duracao as any) || 1) - 1,
    );
    return date.toISOString().slice(0, 10);
});

const formatDataFim = computed(() => {
    if (!calculatedDataFim.value) return "—";
    return calculatedDataFim.value.split("-").reverse().join("/");
});

watch(
    () => props.modelValue,
    (val) => {
        if (val) {
            if (props.initialData) {
                formEvento.id =
                    props.eventoId || props.initialData.id || null;
                formEvento.nome_evento = props.initialData.nome_evento || "";
                formEvento.data_inicio =
                    props.initialData.data_inicio?.slice(0, 10) || "";
                formEvento.sobrescrever_calendario =
                    !!props.initialData.sobrescrever_calendario;
                formEvento.descricao = props.initialData.descricao || "";

                if (
                    props.initialData.data_inicio &&
                    props.initialData.data_fim
                ) {
                    const start = new Date(
                        props.initialData.data_inicio + "T12:00:00",
                    );
                    const end = new Date(
                        props.initialData.data_fim + "T12:00:00",
                    );
                    const diff =
                        Math.round(
                            (end.getTime() - start.getTime()) /
                                (1000 * 60 * 60 * 24),
                        ) + 1;
                    formEvento.duracao = diff > 0 ? diff : 1;
                } else {
                    formEvento.duracao = 1;
                }
            } else {
                formEvento.id = null;
                formEvento.nome_evento = "";
                formEvento.data_inicio = new Date().toISOString().slice(0, 10);
                formEvento.duracao = 1;
                formEvento.sobrescrever_calendario = false;
                formEvento.descricao = "";
            }
        }
    },
    { immediate: true },
);

async function handleSave() {
    if (!formEvento.nome_evento.trim() || !formEvento.data_inicio) return;

    loading.value = true;
    try {
        const success = await props.onSave({
            ...formEvento,
            data_fim: calculatedDataFim.value,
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
        :title="isEdit ? 'Editar Evento Acadêmico' : 'Novo Evento Acadêmico'"
        eyebrow="CALENDÁRIO ACADÊMICO • EVENTOS"
        subtitle="Cronograma e marcos escolares"
        size="md"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="emit('update:modelValue', $event)"
    >
        <!-- 01 / Identificação e Período -->
        <section class="flex flex-col gap-4">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">
                    01 / IDENTIFICAÇÃO E PERÍODO
                </h3>
            </div>

            <label class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    NOME DO EVENTO *
                </span>
                <input
                    v-model="formEvento.nome_evento"
                    type="text"
                    placeholder="Ex: Reunião de Pais, Workshop de Tecnologia..."
                    class="ed-input"
                />
            </label>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DATA DE INÍCIO *
                    </span>
                    <input
                        v-model="formEvento.data_inicio"
                        type="date"
                        class="ed-input tabular-nums"
                    />
                </label>
                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DURAÇÃO (DIAS) *
                    </span>
                    <input
                        v-model="formEvento.duracao"
                        type="number"
                        min="1"
                        class="ed-input tabular-nums"
                    />
                </label>
            </div>

            <div class="ed-preview-box">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    TÉRMINO PREVISTO
                </span>
                <span
                    class="ed-label-md uppercase tabular-nums font-semibold"
                    style="color: var(--ed-secondary)"
                >
                    {{ formatDataFim }}
                </span>
            </div>
        </section>

        <!-- 02 / Comportamento no Calendário -->
        <section class="flex flex-col gap-3">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">
                    02 / IMPACTO NA GRADE DE AULAS
                </h3>
            </div>

            <label class="ed-check-row">
                <div class="flex flex-col gap-0.5 min-w-0">
                    <span class="text-xs font-semibold">
                        Sobrepor Calendário?
                    </span>
                    <span
                        class="text-[11px]"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Cancela as aulas normais nestes dias
                    </span>
                </div>
                <input
                    v-model="formEvento.sobrescrever_calendario"
                    type="checkbox"
                    class="ed-checkbox-native"
                />
            </label>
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
                        loading ||
                        !formEvento.nome_evento.trim() ||
                        !formEvento.data_inicio
                    "
                    @click="handleSave"
                >
                    <span v-if="loading" class="ed-btn-spinner" />
                    <span>
                        {{
                            loading
                                ? "Salvando..."
                                : isEdit
                                  ? "Atualizar Evento"
                                  : "Criar Evento"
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

.ed-preview-box {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding: 10px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-check-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: border-color 100ms ease-out;
}

.ed-check-row:hover {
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
    animation: edEventoSpin 0.8s linear infinite;
}

@keyframes edEventoSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
