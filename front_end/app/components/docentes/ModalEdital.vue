<script setup lang="ts">
import { computed, ref, watch } from "vue";

const props = defineProps<{
    modelValue: boolean;
    edital?: any | null;
    idEntidade: string;
    formsDisponiveis: any[];
    loadingForms: boolean;
    onSave: (dados: any) => Promise<boolean>;
}>();

const emit = defineEmits<{
    (e: "update:modelValue", v: boolean): void;
}>();

const form = ref({
    nome: "",
    descricao: "",
    data_ini: "",
    data_fim: "",
    status: "ativo" as string,
    id_form_config: "",
});

const saving = ref(false);
const error = ref("");

const opcoesFormularios = computed(() => [
    { value: "", label: "SEM FORMULÁRIO" },
    ...props.formsDisponiveis.map((f: any) => ({
        value: String(f.area_id || f.programa_id || "global"),
        label: `${String(f.contexto_nome || f.escopo || "GLOBAL").toUpperCase()} — ${f.qtd_perguntas ?? 0} PERGUNTAS`,
    })),
]);

watch(
    () => props.modelValue,
    (val) => {
        if (val) {
            if (props.edital) {
                form.value = {
                    nome: props.edital.nome || "",
                    descricao: props.edital.descricao || "",
                    data_ini: props.edital.data_ini || "",
                    data_fim: props.edital.data_fim || "",
                    status: props.edital.status || "ativo",
                    id_form_config: props.edital.id_form_config || "",
                };
            } else {
                form.value = {
                    nome: "",
                    descricao: "",
                    data_ini: "",
                    data_fim: "",
                    status: "ativo",
                    id_form_config: "",
                };
            }
            error.value = "";
        }
    },
    { immediate: true },
);

async function handleSave() {
    if (!form.value.nome.trim()) {
        error.value = "Nome do edital é obrigatório.";
        return;
    }
    if (!form.value.data_ini || !form.value.data_fim) {
        error.value = "Período do edital é obrigatório.";
        return;
    }

    saving.value = true;
    error.value = "";

    const dados: any = { ...form.value };
    if (props.edital?.id) dados.id = props.edital.id;

    const ok = await props.onSave(dados);
    saving.value = false;

    if (ok) {
        emit("update:modelValue", false);
    } else {
        error.value = "Erro ao salvar edital.";
    }
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        :title="edital?.id ? 'Editar Edital' : 'Novo Edital'"
        eyebrow="PROCESSO SELETIVO DOCENTE"
        :subtitle="
            edital?.id
                ? 'Altere as informações do edital'
                : 'Crie um edital de seleção docente'
        "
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
                    NOME DO EDITAL *
                </span>
                <input
                    v-model="form.nome"
                    type="text"
                    placeholder="Ex: Seleção Docente 2026.2"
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
                    placeholder="Breve descrição do edital..."
                    class="ed-input ed-textarea"
                />
            </label>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DATA INÍCIO *
                    </span>
                    <input
                        v-model="form.data_ini"
                        type="date"
                        class="ed-input tabular-nums"
                    />
                </label>

                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DATA FIM *
                    </span>
                    <input
                        v-model="form.data_fim"
                        type="date"
                        class="ed-input tabular-nums"
                    />
                </label>
            </div>
        </section>

        <!-- 02 / Formulário e Status -->
        <section class="flex flex-col gap-4">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">02 / FORMULÁRIO E STATUS</h3>
            </div>

            <div class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    FORMULÁRIO DE INSCRIÇÃO
                </span>

                <div
                    v-if="props.loadingForms"
                    class="ed-label-sm uppercase py-2"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Carregando formulários...
                </div>

                <EdDropdown
                    v-else
                    v-model="form.id_form_config"
                    :options="opcoesFormularios"
                    ariaLabel="Formulário de inscrição"
                    variant="outlined"
                />

                <div
                    v-if="
                        !props.loadingForms &&
                        props.formsDisponiveis.length === 0
                    "
                    class="ed-alert-warning text-xs mt-1"
                >
                    ⚠ Nenhum formulário de processo seletivo para docentes
                    encontrado. Crie um em
                    <NuxtLink
                        to="/formularios?tab=configuracoes"
                        class="underline font-semibold"
                        style="color: var(--ed-secondary)"
                    >
                        Formulários → Configurações
                    </NuxtLink>.
                </div>
            </div>

            <div class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    STATUS
                </span>
                <div class="flex items-center gap-2.5 flex-wrap">
                    <button
                        type="button"
                        class="ed-seg-btn ed-label-sm uppercase"
                        :class="{
                            'ed-seg-btn--success': form.status === 'ativo',
                        }"
                        @click="form.status = 'ativo'"
                    >
                        ● Ativo
                    </button>
                    <button
                        type="button"
                        class="ed-seg-btn ed-label-sm uppercase"
                        :class="{
                            'ed-seg-btn--active': form.status === 'inativo',
                        }"
                        @click="form.status = 'inativo'"
                    >
                        ○ Inativo
                    </button>
                </div>
            </div>
        </section>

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
                    <span>{{ edital?.id ? "Salvar" : "Criar Edital" }}</span>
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

.ed-seg-btn {
    padding: 8px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out,
        color 100ms ease-out;
}

.ed-seg-btn:hover {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
}

.ed-seg-btn--success {
    border-color: var(--ed-success);
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}

.ed-seg-btn--active {
    border-color: var(--ed-primary);
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ed-alert-warning {
    padding: 10px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-warning);
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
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
