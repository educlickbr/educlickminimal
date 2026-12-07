<script setup lang="ts">
import { computed, reactive, ref, watch } from "vue";
import ProgramaStepOrigem from "./programa/ProgramaStepOrigem.vue";
import ProgramaStepCiclos from "./programa/ProgramaStepCiclos.vue";
import ProgramaStepProcessos from "./programa/ProgramaStepProcessos.vue";
import ProgramaStepConclusao from "./programa/ProgramaStepConclusao.vue";

type ProcessoForm = {
    id: string | null;
    nome_processo: string;
    data_inicio: string | null;
    data_fim: string | null;
    matricula_inicio: string | null;
    matricula_fim: string | null;
};

function createEmptyProcesso(ordem: number): ProcessoForm {
    return {
        id: null,
        nome_processo: `Processo ${ordem}`,
        data_inicio: null,
        data_fim: null,
        matricula_inicio: null,
        matricula_fim: null,
    };
}

interface ProgramaCtx {
    loading: import("vue").Ref<boolean>;
    listCursos: import("vue").Ref<any[]>;
    listModulos: import("vue").Ref<any[]>;
    listAreas: import("vue").Ref<any[]>;
    loadingCiclos: import("vue").Ref<boolean>;
    ciclosEncontrados: import("vue").Ref<any[]>;
    modulosPendentesCurso: import("vue").Ref<string[]>;
    temOverlapping: import("vue").Ref<boolean>;
    fetchBaseLists: (cursosProp?: any[]) => Promise<void>;
    fetchCursoCiclos: (id_curso: string) => Promise<void>;
    fetchAllCiclos: () => Promise<void>;
    checkOverlapping: (selected: string[]) => void;
    toDateMs: (dateStr: string | null) => number | null;
    handleSave: (params: any) => Promise<boolean>;
    initEdit: (
        programaId: string,
    ) => Promise<{ resCiclos: any; resProcessos: any }>;
}

const props = defineProps<{
    modelValue: boolean;
    isEdit?: boolean;
    programaId?: string | null;
    initialData?: any | null;
    cursos?: any[];
    programaCtx: ProgramaCtx;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: boolean];
    saved: [];
}>();

// Aliases do programaCtx
const listCursos = computed(() => props.programaCtx.listCursos.value);
const listAreas = computed(() => props.programaCtx.listAreas.value);
const ciclosEncontrados = computed(
    () => props.programaCtx.ciclosEncontrados.value,
);
const loadingCiclos = computed(() => props.programaCtx.loadingCiclos.value);
const modulosPendentesCurso = computed(
    () => props.programaCtx.modulosPendentesCurso.value,
);
const temOverlapping = computed(() => props.programaCtx.temOverlapping.value);
const loading = computed(() => props.programaCtx.loading.value);

const steps = [
    { key: "origem", label: "Origem" },
    { key: "selecao", label: "Ciclos" },
    { key: "processos", label: "Processos" },
    { key: "resumo", label: "Conclusão" },
];
const activeStep = ref(0);

const form = reactive({
    origem: null as "curso" | "ciclo" | null,
    id_curso: null as string | null,
    id_modulo: null as string | null,
    id_area: null as string | null,
    ciclos_selecionados: [] as string[],
    estrategia: "unica" as "unica" | "separada",
    descricao: "",
    descricoes_multiplas: {} as Record<string, string>,
    processos: [createEmptyProcesso(1)] as ProcessoForm[],
    gratuito: true,
    exige_processo_seletivo: false,
});

function setOrigem(val: "curso" | "ciclo") {
    form.origem = val;
    form.id_curso = null;
    form.id_modulo = null;
    form.id_area = null;
    form.ciclos_selecionados = [];
    if (val === "ciclo") props.programaCtx.fetchAllCiclos();
}

async function fetchCursoCiclos() {
    if (form.id_curso) await props.programaCtx.fetchCursoCiclos(form.id_curso);
}

const canAddProcesso = computed(() =>
    form.processos.every((p) => Boolean(p.data_inicio && p.data_fim)),
);

function addProcessoCard() {
    if (!canAddProcesso.value) return;
    form.processos.push(createEmptyProcesso(form.processos.length + 1));
}

function removeProcessoCard(index: number) {
    if (form.processos.length <= 1) return;
    form.processos.splice(index, 1);
}

const processosValidationMessage = computed(() => {
    if (!form.processos.length) {
        return "Adicione ao menos um processo seletivo.";
    }
    for (let i = 0; i < form.processos.length; i++) {
        const p = form.processos[i]!;
        const nome = p.nome_processo?.trim();
        const iniMs = props.programaCtx.toDateMs(p.data_inicio);
        const fimMs = props.programaCtx.toDateMs(p.data_fim);
        const matIniMs = props.programaCtx.toDateMs(p.matricula_inicio);
        const matFimMs = props.programaCtx.toDateMs(p.matricula_fim);
        if (!nome) return `Informe o nome do processo ${i + 1}.`;
        if (iniMs === null || fimMs === null) {
            return `Informe início e fim do processo ${i + 1}.`;
        }
        if (fimMs < iniMs) {
            return `No processo ${i + 1}, a data final deve ser maior ou igual à inicial.`;
        }
        if (matIniMs !== null && matFimMs !== null && matFimMs < matIniMs) {
            return `No processo ${i + 1}, o período de matrícula está inválido.`;
        }
    }
    const ordenados = [...form.processos]
        .map((p, idx) => ({
            idx,
            inicioMs: props.programaCtx.toDateMs(p.data_inicio) as number,
            fimMs: props.programaCtx.toDateMs(p.data_fim) as number,
        }))
        .sort((a, b) => a.inicioMs - b.inicioMs);
    for (let i = 1; i < ordenados.length; i++) {
        if (ordenados[i]!.inicioMs < ordenados[i - 1]!.fimMs) {
            return "Os processos não podem ter overlap.";
        }
    }
    return null;
});

const canProceed = computed(() => {
    if (activeStep.value === 0) return form.origem !== null;
    if (activeStep.value === 1) return form.ciclos_selecionados.length > 0;
    if (activeStep.value === 2) {
        return processosValidationMessage.value === null;
    }
    return true;
});

const canSave = computed(() => {
    if (form.origem === "ciclo" && !form.id_area) return false;
    if (processosValidationMessage.value !== null) return false;
    if (props.isEdit) return form.descricao.trim().length > 0;
    if (form.estrategia === "separada" && form.ciclos_selecionados.length > 1) {
        return form.ciclos_selecionados.every(
            (cId) => (form.descricoes_multiplas[cId] || "").trim().length > 0,
        );
    }
    return (
        form.descricao.trim().length > 0 && form.ciclos_selecionados.length > 0
    );
});

function nextStep() {
    if (!canProceed.value) return;
    if (activeStep.value === 1) {
        props.programaCtx.checkOverlapping(form.ciclos_selecionados);
        if (form.estrategia === "separada" && !props.isEdit) {
            const cursoBase = listCursos.value.find(
                (c: any) => c.id === form.id_curso,
            );
            form.ciclos_selecionados.forEach((cId) => {
                if (!form.descricoes_multiplas[cId]) {
                    const c = ciclosEncontrados.value.find(
                        (x: any) => x.id === cId,
                    );
                    if (c) {
                        form.descricoes_multiplas[cId] =
                            `${cursoBase ? cursoBase.nome_curso + " - " : ""}${c.ano_semestre ? c.ano_semestre + " - " : ""}${c.modulo_nome || "Módulo"}`;
                    }
                }
            });
        }
    }
    activeStep.value++;
}

async function handleSave() {
    if (!canSave.value) return;
    const ok = await props.programaCtx.handleSave({
        isEdit: props.isEdit,
        programaId: props.programaId || null,
        id_curso: form.id_curso,
        id_area: form.id_area,
        ciclos_selecionados: form.ciclos_selecionados,
        descricao: form.descricao,
        estrategia: form.estrategia,
        descricoes_multiplas: form.descricoes_multiplas,
        processos: form.processos,
        gratuito: form.gratuito,
        exige_processo_seletivo: form.exige_processo_seletivo,
    });
    if (ok) {
        emit("saved");
        emit("update:modelValue", false);
    }
}

function formatDateShort(dateStr: string) {
    if (!dateStr) return "-";
    try {
        const d = new Date(dateStr);
        if (isNaN(d.getTime())) return dateStr;
        return d.toLocaleDateString("pt-BR", { timeZone: "UTC" });
    } catch {
        return dateStr;
    }
}

function formatToLocal(isoStr: string | null) {
    if (!isoStr) return null;
    const date = new Date(isoStr);
    return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}-${String(date.getDate()).padStart(2, "0")}T${String(date.getHours()).padStart(2, "0")}:${String(date.getMinutes()).padStart(2, "0")}`;
}

function fechar() {
    emit("update:modelValue", false);
}

watch(
    () => props.modelValue,
    async (val) => {
        if (val) {
            props.programaCtx.fetchBaseLists(props.cursos);
            if (props.isEdit && props.initialData) {
                activeStep.value = 1;
                form.descricao = props.initialData.descricao || "";
                form.id_area = props.initialData.id_area || null;
                form.gratuito = props.initialData.gratuito !== false;
                form.exige_processo_seletivo =
                    props.initialData.exige_processo_seletivo === true;
                form.processos = [createEmptyProcesso(1)];
                const { resCiclos, resProcessos } =
                    await props.programaCtx.initEdit(props.programaId!);
                if (resCiclos?.success) {
                    const loaded = resCiclos.ciclos || [];
                    if (props.initialData.id_curso) {
                        form.origem = "curso";
                        form.id_curso = props.initialData.id_curso;
                        await props.programaCtx.fetchCursoCiclos(
                            props.initialData.id_curso,
                        );
                        form.ciclos_selecionados = loaded;
                    } else {
                        form.origem = "ciclo";
                        form.id_modulo = resCiclos.id_modulo || null;
                        await props.programaCtx.fetchAllCiclos();
                        form.ciclos_selecionados = loaded;
                    }
                }
                if (
                    resProcessos?.success &&
                    Array.isArray(resProcessos.itens) &&
                    resProcessos.itens.length > 0
                ) {
                    form.processos = resProcessos.itens.map(
                        (p: any, idx: number) => ({
                            id: p.id || null,
                            nome_processo:
                                p.nome_processo || `Processo ${idx + 1}`,
                            data_inicio: formatToLocal(p.data_inicio),
                            data_fim: formatToLocal(p.data_fim),
                            matricula_inicio: formatToLocal(p.matricula_inicio),
                            matricula_fim: formatToLocal(p.matricula_fim),
                        }),
                    );
                } else {
                    const fb = createEmptyProcesso(1);
                    fb.nome_processo = props.initialData.descricao
                        ? `${props.initialData.descricao} - Processo`
                        : "Processo Seletivo";
                    fb.data_inicio = formatToLocal(
                        props.initialData.processo_seletivo_inicio,
                    );
                    fb.data_fim = formatToLocal(
                        props.initialData.processo_seletivo_fim,
                    );
                    fb.matricula_inicio = formatToLocal(
                        props.initialData.matricula_inicio,
                    );
                    fb.matricula_fim = formatToLocal(
                        props.initialData.matricula_fim,
                    );
                    form.processos = [fb];
                }
            } else {
                activeStep.value = 0;
                form.origem = null;
                form.id_curso = null;
                form.id_modulo = null;
                form.id_area = null;
                form.ciclos_selecionados = [];
                form.estrategia = "unica";
                form.descricao = "";
                form.descricoes_multiplas = {};
                form.processos = [createEmptyProcesso(1)];
                form.gratuito = true;
                form.exige_processo_seletivo = false;
            }
        }
    },
    { immediate: true },
);
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        :title="
            isEdit
                ? 'Editar Oferta Acadêmica (Programa)'
                : 'Nova Oferta Acadêmica (Programa)'
        "
        eyebrow="OFERTA ACADÊMICA • PROGRAMAS"
        subtitle="Agrupamento de ciclos para oferta"
        size="lg"
        @close="fechar"
    >
        <!-- Step indicator -->
        <nav aria-label="Etapas do programa" class="ed-step-bar ed-scrollbar">
            <template v-for="(step, idx) in steps" :key="step.key">
                <div
                    class="ed-step-item"
                    :class="{
                        'ed-step-item--active': activeStep === idx,
                        'ed-step-item--done': activeStep > idx,
                        'ed-step-item--future': activeStep < idx,
                    }"
                >
                    <div class="ed-step-bubble ed-label-sm tabular-nums">
                        <Icon
                            v-if="activeStep > idx"
                            name="ph:check-bold"
                            class="w-3 h-3"
                        />
                        <span v-else>{{ idx + 1 }}</span>
                    </div>
                    <span class="ed-step-label ed-label-sm uppercase">
                        {{ step.label }}
                    </span>
                </div>
                <div
                    v-if="idx < steps.length - 1"
                    class="ed-step-connector"
                >
                    <div
                        class="ed-step-connector-line"
                        :class="{
                            'ed-step-connector-line--done': activeStep > idx,
                        }"
                    />
                </div>
            </template>
        </nav>

        <!-- Step content -->
        <div class="flex flex-col min-w-0">
            <ProgramaStepOrigem
                v-if="!isEdit && activeStep === 0"
                :origem="form.origem"
                @select-origem="setOrigem"
            />
            <ProgramaStepCiclos
                v-if="activeStep === 1"
                :origem="form.origem"
                :id-curso="form.id_curso"
                :ciclos-selecionados="form.ciclos_selecionados"
                :list-cursos="listCursos"
                :ciclos-encontrados="ciclosEncontrados"
                :loading-ciclos="loadingCiclos"
                :modulos-pendentes-curso="modulosPendentesCurso"
                :format-date-short="formatDateShort"
                @update:id-curso="form.id_curso = $event"
                @update:ciclos-selecionados="form.ciclos_selecionados = $event"
                @fetch-curso-ciclos="fetchCursoCiclos"
            />
            <ProgramaStepProcessos
                v-if="activeStep === 2"
                :processos="form.processos"
                :can-add-processo="canAddProcesso"
                :validation-message="processosValidationMessage"
                @add-processo="addProcessoCard"
                @remove-processo="removeProcessoCard"
            />
            <ProgramaStepConclusao
                v-if="activeStep === 3"
                :is-edit="isEdit"
                :origem="form.origem"
                :id-curso="form.id_curso"
                :id-area="form.id_area"
                :estrategia="form.estrategia"
                :descricao="form.descricao"
                :descricoes-multiplas="form.descricoes_multiplas"
                :ciclos-selecionados="form.ciclos_selecionados"
                :ciclos-encontrados="ciclosEncontrados"
                :list-cursos="listCursos"
                :list-areas="listAreas"
                :tem-overlapping="temOverlapping"
                :gratuito="form.gratuito"
                :exige-processo-seletivo="form.exige_processo_seletivo"
                @update:estrategia="
                    form.estrategia = $event as 'unica' | 'separada'
                "
                @update:id-area="form.id_area = $event"
                @update:descricao="form.descricao = $event"
                @update:descricao-multipla="
                    (cId, v) => (form.descricoes_multiplas[cId] = v)
                "
                @update:gratuito="form.gratuito = $event"
                @update:exige-processo-seletivo="
                    form.exige_processo_seletivo = $event
                "
            />
        </div>

        <template #footer>
            <div class="flex items-center justify-between gap-3 w-full">
                <button
                    v-if="activeStep > (isEdit ? 1 : 0)"
                    type="button"
                    class="ed-btn-secondary px-4 py-2"
                    @click="activeStep--"
                >
                    Voltar
                </button>
                <button
                    v-else
                    type="button"
                    class="ed-btn-secondary px-4 py-2"
                    @click="fechar"
                >
                    Cancelar
                </button>

                <button
                    v-if="activeStep < steps.length - 1"
                    type="button"
                    class="ed-btn-primary px-5 py-2"
                    :disabled="!canProceed"
                    @click="nextStep"
                >
                    Avançar Etapa
                </button>
                <button
                    v-else
                    type="button"
                    class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                    :disabled="loading || !canSave"
                    @click="handleSave"
                >
                    <span v-if="loading" class="ed-btn-spinner" />
                    <span>{{ loading ? "Salvando..." : "Salvar Programa" }}</span>
                </button>
            </div>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-step-bar {
    display: flex;
    align-items: center;
    padding: 12px 16px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    overflow-x: auto;
    flex-shrink: 0;
}

.ed-step-item {
    display: flex;
    align-items: center;
    gap: 8px;
    flex-shrink: 0;
}

.ed-step-bubble {
    width: 24px;
    height: 24px;
    border-radius: 2px;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
    border: 1px solid var(--ed-outline-variant);
    transition: background-color 120ms ease-out, border-color 120ms ease-out,
        color 120ms ease-out;
}

.ed-step-item--active .ed-step-bubble {
    background-color: var(--ed-primary);
    border-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ed-step-item--done .ed-step-bubble {
    background-color: var(--ed-success-container);
    border-color: var(--ed-success);
    color: var(--ed-on-success-container);
}

.ed-step-item--future .ed-step-bubble {
    background-color: var(--ed-card-bg);
    border-color: var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-step-label {
    white-space: nowrap;
}

.ed-step-item--active .ed-step-label {
    color: var(--ed-on-surface);
    font-weight: 600;
}

.ed-step-item--done .ed-step-label {
    color: var(--ed-success);
}

.ed-step-item--future .ed-step-label {
    color: var(--ed-on-surface-variant);
}

.ed-step-connector {
    flex: 1;
    min-width: 16px;
    padding: 0 8px;
}

.ed-step-connector-line {
    height: 1px;
    background-color: var(--ed-outline-variant);
}

.ed-step-connector-line--done {
    background-color: var(--ed-success);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edProgSpin 0.8s linear infinite;
}

@keyframes edProgSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
