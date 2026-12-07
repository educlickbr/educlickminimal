<script setup lang="ts">
import { computed, reactive, ref, watch } from "vue";
import { useToast } from "~/composables/useToast";

const props = defineProps<{
    modelValue: boolean;
    aulaData: any;
    idEntidade: string | null;
    componentes: any[];
    docentes: any[];
    atribuicoes: any[];
    loadingOpcoes?: boolean;
    onSaveDetails: (payload: any) => Promise<boolean>;
    onDividirAula: (payload: any) => Promise<boolean>;
    onCancelarAula: (aula: any) => void;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: boolean];
    saved: [];
}>();

const toast = useToast();
const loading = ref(false);
const loadingDividir = ref(false);

const showDivisao = ref(false);
const divisaoForm = reactive({
    id_componente_b: null as string | null,
    id_docente_b: null as string | null,
});

const form = reactive({
    id_componente: null as string | null,
    id_docente_override: null as string | null,
    observacao: "",
    sub_turma: null as string | null,
});

const modalSubtitle = computed(() => {
    const parts = [
        formatDate(props.aulaData?.data),
        `${props.aulaData?.hora_ini || "--:--"} – ${props.aulaData?.hora_fim || "--:--"}`,
    ];
    if (props.aulaData?.ciclo_desc) {
        parts.push(props.aulaData.ciclo_desc);
    }
    return parts.join(" · ");
});

const componentesSelectOptions = computed(() => [
    { value: "", label: "— NENHUM COMPONENTE ATRIBUÍDO —" },
    ...props.componentes.map((c: any) => ({
        value: String(c.id),
        label: String(c.label_enriquecido || c.nome_componente || ""),
    })),
]);

const componentesDivisaoOptions = computed(() => [
    { value: "", label: "MESMO DA TURMA A" },
    ...props.componentes.map((c: any) => ({
        value: String(c.id),
        label: String(c.label_enriquecido || c.nome_componente || ""),
    })),
]);

const docenteAutoNome = computed(() => {
    if (props.aulaData?.nome_docente && !props.aulaData?.is_docente_override) {
        return props.aulaData.nome_docente;
    }
    if (!form.id_componente) return "";
    const atr = props.atribuicoes.find(
        (a: any) =>
            (a.id_componente === form.id_componente ||
                a.id_modulo_componente === form.id_componente) &&
            a.tipo === "titular",
    );
    if (!atr) return "";
    const doc = props.docentes.find((d: any) => d.id === atr.id_docente);
    return doc ? doc.nome : "";
});

const docentesSelectOptions = computed(() => {
    const titularNome = docenteAutoNome.value;
    const defaultLabel = titularNome
        ? `Prof. Titular: ${titularNome} (Automático)`
        : "— SELECIONE UM PROFESSOR —";

    const baseList = [{ value: "", label: defaultLabel }];
    const substitutos = props.docentes
        .filter((d: any) => !(titularNome && d.nome === titularNome))
        .map((d: any) => ({
            value: String(d.id),
            label: `Substituto: ${d.nome}${d.email ? ` (${d.email})` : ""}`,
        }));

    return [...baseList, ...substitutos];
});

const docentesDivisaoOptions = computed(() => [
    { value: "", label: "MESMO DA TURMA A" },
    ...props.docentes.map((d: any) => ({
        value: String(d.id),
        label: `${d.nome}${d.email ? ` (${d.email})` : ""}`,
    })),
]);

watch(
    () => props.modelValue,
    (val) => {
        if (val && props.aulaData) {
            form.id_componente = props.aulaData.id_componente || null;
            form.id_docente_override = props.aulaData.is_docente_override
                ? props.aulaData.id_docente
                : null;
            form.observacao = props.aulaData.observacao || "";
            form.sub_turma = props.aulaData.sub_turma || null;
            showDivisao.value = false;
            divisaoForm.id_componente_b = null;
            divisaoForm.id_docente_b = null;
        }
    },
    { immediate: true },
);

function onComponenteSelect(val: string) {
    form.id_componente = val || null;
    if (!form.id_docente_override && form.id_componente) {
        const atr = props.atribuicoes.find(
            (a: any) =>
                (a.id_componente === form.id_componente ||
                    a.id_modulo_componente === form.id_componente) &&
                a.tipo === "titular",
        );
        if (atr) {
            form.id_docente_override = null;
        }
    }
}

function formatDate(dateStr?: string) {
    if (!dateStr) return "—";
    return dateStr.split("-").reverse().join("/");
}

function handleCancelar() {
    if (props.aulaData) {
        emit("update:modelValue", false);
        props.onCancelarAula(props.aulaData);
    }
}

async function handleSave() {
    if (!props.aulaData?.id) return;
    loading.value = true;
    try {
        const payload = {
            id: props.aulaData.id,
            id_entidade: props.idEntidade,
            id_componente: form.id_componente,
            id_docente_override: form.id_docente_override,
            observacao: form.observacao,
            sub_turma: form.sub_turma,
            action: "atualizar_detalhes",
        };

        const ok = await props.onSaveDetails(payload);
        if (ok) {
            emit("saved");
            emit("update:modelValue", false);
        }
    } catch (e: any) {
        toast.showToast(e.message || "Erro ao salvar aula", { type: "error" });
    } finally {
        loading.value = false;
    }
}

async function handleDividir() {
    if (!props.aulaData?.id) return;
    loadingDividir.value = true;
    try {
        const payload = {
            id: props.aulaData.id,
            id_entidade: props.idEntidade,
            id_componente_b: divisaoForm.id_componente_b,
            id_docente_b: divisaoForm.id_docente_b,
            action: "dividir",
        };

        const ok = await props.onDividirAula(payload);
        if (ok) {
            emit("saved");
            emit("update:modelValue", false);
        }
    } catch (e: any) {
        toast.showToast(e.message || "Erro ao dividir aula", { type: "error" });
    } finally {
        loadingDividir.value = false;
    }
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        title="Detalhes da Aula"
        eyebrow="GRADE DE HORÁRIOS • ENCONTRO"
        :subtitle="modalSubtitle"
        size="md"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="emit('update:modelValue', $event)"
    >
        <template #eyebrow-extra>
            <EdStatusPill
                v-if="aulaData?.sub_turma"
                :label="`Turma ${aulaData.sub_turma}`"
                variant="neutral"
                :dot="false"
            />
            <EdStatusPill
                v-if="aulaData?.status === 'cancelada'"
                label="Cancelada"
                variant="danger"
            />
            <EdStatusPill
                v-else-if="aulaData?.status === 'reagendada'"
                label="Reposição"
                variant="success"
            />
        </template>

        <!-- 01 / Componente e Docente -->
        <section class="flex flex-col gap-4">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">
                    01 / COMPONENTE E DOCENTE
                </h3>
                <span
                    v-if="loadingOpcoes"
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    CARREGANDO OPÇÕES...
                </span>
            </div>

            <div class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    COMPONENTE CURRICULAR (MÓDULO DO CICLO)
                </span>
                <EdDropdown
                    :modelValue="form.id_componente || ''"
                    :options="componentesSelectOptions"
                    placeholder="— SELECIONE O COMPONENTE —"
                    ariaLabel="Componente curricular"
                    variant="outlined"
                    :disabled="loadingOpcoes"
                    @update:modelValue="onComponenteSelect"
                />
            </div>

            <div class="ed-field-group">
                <div class="flex items-center justify-between gap-2 flex-wrap">
                    <span class="ed-field-label ed-label-sm uppercase">
                        PROFESSOR RESPONSÁVEL
                    </span>
                    <EdStatusPill
                        v-if="docenteAutoNome && !form.id_docente_override"
                        label="Atribuído Automático"
                        variant="success"
                    />
                    <EdStatusPill
                        v-else-if="form.id_docente_override"
                        label="Substituição Manual"
                        variant="warning"
                    />
                </div>

                <EdDropdown
                    :modelValue="form.id_docente_override || ''"
                    :options="docentesSelectOptions"
                    placeholder="— SELECIONE O PROFESSOR —"
                    ariaLabel="Professor responsável"
                    variant="outlined"
                    :disabled="loadingOpcoes"
                    @update:modelValue="
                        (v) => (form.id_docente_override = v || null)
                    "
                />
            </div>
        </section>

        <!-- 02 / Aula Dividida (Turma A / B) -->
        <section class="flex flex-col gap-3">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">
                    02 / DIVISÃO DE TURMA (A / B)
                </h3>
            </div>

            <div class="ed-subbox">
                <div class="flex items-center justify-between gap-3">
                    <div class="flex flex-col gap-0.5 min-w-0">
                        <span class="text-xs font-semibold">
                            Aula Dividida (Turma A e B)
                        </span>
                        <span
                            class="text-[11px]"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Divide os alunos matriculados em ordem alfabética entre duas salas/turmas.
                        </span>
                    </div>
                    <button
                        v-if="!aulaData?.sub_turma"
                        type="button"
                        class="ed-btn-secondary px-3 py-1.5 ed-label-sm uppercase shrink-0"
                        @click="showDivisao = !showDivisao"
                    >
                        {{ showDivisao ? "Cancelar" : "Dividir Aula" }}
                    </button>
                    <EdStatusPill
                        v-else
                        :label="`Turma ${aulaData.sub_turma}`"
                        variant="neutral"
                    />
                </div>

                <div
                    v-if="showDivisao"
                    class="mt-3 pt-3 border-t flex flex-col gap-3"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <p
                        class="text-xs font-medium"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Configure o Componente e Docente para a
                        <strong style="color: var(--ed-secondary)">Turma B</strong>:
                    </p>
                    <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                        <div class="ed-field-group">
                            <span class="ed-field-label ed-label-sm uppercase">
                                COMPONENTE TURMA B
                            </span>
                            <EdDropdown
                                :modelValue="divisaoForm.id_componente_b || ''"
                                :options="componentesDivisaoOptions"
                                placeholder="MESMO DA TURMA A"
                                ariaLabel="Componente turma B"
                                variant="outlined"
                                :disabled="loadingOpcoes"
                                @update:modelValue="
                                    (v) =>
                                        (divisaoForm.id_componente_b =
                                            v || null)
                                "
                            />
                        </div>
                        <div class="ed-field-group">
                            <span class="ed-field-label ed-label-sm uppercase">
                                PROFESSOR TURMA B
                            </span>
                            <EdDropdown
                                :modelValue="divisaoForm.id_docente_b || ''"
                                :options="docentesDivisaoOptions"
                                placeholder="MESMO DA TURMA A"
                                ariaLabel="Professor turma B"
                                variant="outlined"
                                :disabled="loadingOpcoes"
                                @update:modelValue="
                                    (v) => (divisaoForm.id_docente_b = v || null)
                                "
                            />
                        </div>
                    </div>
                    <button
                        type="button"
                        class="ed-btn-primary w-full py-2 px-4 inline-flex items-center justify-center gap-2"
                        :disabled="loadingDividir"
                        @click="handleDividir"
                    >
                        <span v-if="loadingDividir" class="ed-btn-spinner" />
                        <Icon
                            v-else
                            name="ph:split-vertical-bold"
                            class="w-4 h-4"
                        />
                        <span>
                            {{
                                loadingDividir
                                    ? "Dividindo Turma..."
                                    : "Confirmar Divisão A/B"
                            }}
                        </span>
                    </button>
                </div>
            </div>
        </section>

        <!-- 03 / Observações / Plano da Aula -->
        <section class="flex flex-col gap-3">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">
                    03 / PLANO E OBSERVAÇÕES
                </h3>
            </div>

            <label class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    OBSERVAÇÕES / PLANO DA AULA
                </span>
                <textarea
                    v-model="form.observacao"
                    rows="3"
                    placeholder="Ex: Aula de laboratório, entrega de trabalhos..."
                    class="ed-input ed-textarea"
                />
            </label>
        </section>

        <template #footer>
            <div class="flex items-center justify-between gap-2 w-full flex-wrap">
                <div>
                    <button
                        v-if="aulaData?.status !== 'cancelada'"
                        type="button"
                        class="ed-btn-danger px-3.5 py-2 inline-flex items-center gap-1.5 text-xs sm:text-sm"
                        @click="handleCancelar"
                    >
                        <Icon name="ph:prohibit-bold" class="w-4 h-4" />
                        <span>Cancelar Aula</span>
                    </button>
                </div>
                <div class="flex items-center gap-2.5 ml-auto">
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        :disabled="loading"
                        @click="emit('update:modelValue', false)"
                    >
                        Fechar
                    </button>
                    <button
                        type="button"
                        class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                        :disabled="loading"
                        @click="handleSave"
                    >
                        <span v-if="loading" class="ed-btn-spinner" />
                        <span>
                            {{ loading ? "Salvando..." : "Salvar Alterações" }}
                        </span>
                    </button>
                </div>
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

.ed-textarea {
    resize: none;
    line-height: 1.5;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}

.ed-subbox {
    padding: 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edAulaSpin 0.8s linear infinite;
}

@keyframes edAulaSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
