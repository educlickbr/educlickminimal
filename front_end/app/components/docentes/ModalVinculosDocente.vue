<script setup lang="ts">
import { ref, watch } from "vue";

const props = defineProps<{
    modelValue: boolean;
    docente: any;
    componentesDisponiveis: any[];
    vinculosAtuais: any[];
    onSave: (idDocente: string, vinculos: any[]) => Promise<boolean>;
}>();

const emit = defineEmits<{
    (e: "update:modelValue", v: boolean): void;
}>();

const vinculos = ref<any[]>([]);
const saving = ref(false);
const error = ref("");

watch(
    () => props.modelValue,
    (val) => {
        if (val) {
            vinculos.value = props.componentesDisponiveis.map((comp) => {
                const existente = props.vinculosAtuais.find(
                    (v: any) => v.id_componente === comp.id,
                );
                return {
                    id_componente: comp.id,
                    componente_nome: comp.nome,
                    elegivel: existente ? existente.elegivel : false,
                };
            });
            error.value = "";
        }
    },
    { immediate: true },
);

function toggleElegivel(index: number) {
    vinculos.value[index].elegivel = !vinculos.value[index].elegivel;
}

async function handleSave() {
    saving.value = true;
    error.value = "";

    const vinculosParaSalvar = vinculos.value
        .filter((v) => v.elegivel)
        .map((v) => ({
            id_componente: v.id_componente,
            elegivel: true,
        }));

    const ok = await props.onSave(props.docente.id, vinculosParaSalvar);
    saving.value = false;

    if (ok) {
        emit("update:modelValue", false);
    } else {
        error.value = "Erro ao salvar vínculos.";
    }
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        title="Vínculos do Docente"
        eyebrow="COMPONENTES CURRICULARES"
        :subtitle="docente?.nome_completo || '—'"
        size="md"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="emit('update:modelValue', $event)"
    >
        <div
            v-if="componentesDisponiveis.length === 0"
            class="ed-empty-box text-xs"
            style="color: var(--ed-on-surface-variant)"
        >
            Nenhum componente disponível. Crie componentes em Oferta de Cursos
            primeiro.
        </div>

        <div
            v-else
            class="flex flex-col gap-2 max-h-[380px] overflow-y-auto ed-scrollbar pr-1"
        >
            <div
                v-for="(v, idx) in vinculos"
                :key="v.id_componente"
                role="checkbox"
                :aria-checked="v.elegivel"
                tabindex="0"
                class="ed-vinculo-item"
                :class="{ 'ed-vinculo-item--active': v.elegivel }"
                @click="toggleElegivel(idx)"
                @keydown.space.prevent="toggleElegivel(idx)"
                @keydown.enter.prevent="toggleElegivel(idx)"
            >
                <div class="flex items-center gap-3 min-w-0 flex-1">
                    <div
                        class="ed-checkbox"
                        :class="{ 'ed-checkbox--checked': v.elegivel }"
                    >
                        <Icon
                            v-if="v.elegivel"
                            name="ph:check-bold"
                            class="w-3 h-3"
                        />
                    </div>
                    <span
                        class="text-sm font-medium truncate"
                        :style="{
                            color: v.elegivel
                                ? 'var(--ed-on-surface)'
                                : 'var(--ed-on-surface-variant)',
                        }"
                    >
                        {{ v.componente_nome }}
                    </span>
                </div>

                <EdStatusPill
                    v-if="v.elegivel"
                    label="Elegível"
                    variant="success"
                />
            </div>
        </div>

        <div v-if="error" class="ed-alert-error ed-label-sm">
            {{ error }}
        </div>

        <template #footer>
            <div class="flex items-center justify-end gap-2.5 w-full">
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2"
                    :disabled="saving"
                    @click="emit('update:modelValue', false)"
                >
                    Cancelar
                </button>
                <button
                    type="button"
                    class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                    :disabled="saving"
                    @click="handleSave"
                >
                    <div v-if="saving" class="ed-btn-spinner" />
                    <span>Salvar Vínculos</span>
                </button>
            </div>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-empty-box {
    padding: 32px 20px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    text-align: center;
}

.ed-vinculo-item {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding: 11px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-vinculo-item:hover {
    border-color: var(--ed-on-surface);
}

.ed-vinculo-item--active {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ed-checkbox {
    width: 18px;
    height: 18px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline);
    background-color: var(--ed-surface-lowest);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
    transition: border-color 100ms ease-out, background-color 100ms ease-out,
        color 100ms ease-out;
}

.ed-checkbox--checked {
    border-color: var(--ed-primary);
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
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
    border: 2px solid var(--ed-outline-variant);
    border-top-color: var(--ed-on-primary);
    animation: edSpin 0.8s linear infinite;
}

@keyframes edSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
