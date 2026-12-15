<script setup lang="ts">
import { computed, reactive, ref, watch } from "vue";
import { useToast } from "~/composables/useToast";
import type {
    CicloEtapa,
    SalvarCicloEtapaPayload,
} from "~/composables/academico_oferta/useOfertaCiclos";
import { getAnoSemestre, getAnoSemestreList } from "~/utils/anoSemestre";
import CicloTabEtapas from "./ciclo/CicloTabEtapas.vue";
import CicloTabProgramacao from "./ciclo/CicloTabProgramacao.vue";

interface CicloCtx {
    simularCalendario: (params: {
        id_modulo: string;
        data_inicio: string;
        dias_semana: any[];
        dias_extras: any[];
    }) => Promise<any>;
    handleSaveCiclo: (params: any) => Promise<boolean>;
    fetchDiasConfig: (
        id_ciclo: string,
    ) => Promise<{ diasSemana: any[]; diasExtras: any[] }>;
    fetchEtapas: (id_ciclo: string) => Promise<{
        success: boolean;
        itens: CicloEtapa[];
        error?: string;
    }>;
    saveEtapa: (
        payload: SalvarCicloEtapaPayload,
        options?: { silentSuccessToast?: boolean; successMessage?: string },
    ) => Promise<{ success: boolean; id?: string; error?: string }>;
}

const props = defineProps<{
    modelValue: boolean;
    isEdit?: boolean;
    cicloId?: string | null;
    idModulo?: string | null;
    nomeModulo?: string;
    initialData?: any | null;
    modulos?: any[];
    cicloCtx: CicloCtx;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: boolean];
    saved: [];
}>();

const toast = useToast();
const loading = ref(false);
const activeTab = ref("geral");

const DOW_OPTIONS = [
    { val: 0, label: "Domingo" },
    { val: 1, label: "Segunda-feira" },
    { val: 2, label: "Terça-feira" },
    { val: 3, label: "Quarta-feira" },
    { val: 4, label: "Quinta-feira" },
    { val: 5, label: "Sexta-feira" },
    { val: 6, label: "Sábado" },
];

const TURNO_OPTIONS = [
    { val: null as string | null, label: "Não definido" },
    { val: "Matutino", label: "Matutino" },
    { val: "Vespertino", label: "Vespertino" },
    { val: "Noturno", label: "Noturno" },
    { val: "Matutino/Vespertino", label: "Matutino/Vespertino" },
    { val: "Vespertino/Noturno", label: "Vespertino/Noturno" },
    { val: "Integral", label: "Integral" },
];

function formatCarga(minutos: any) {
    const min = parseInt(minutos) || 0;
    if (min === 0) return "00:00";
    const h = Math.floor(min / 60);
    const m = min % 60;
    return `${h.toString().padStart(2, "0")}:${m.toString().padStart(2, "0")}`;
}

function getDowLabel(val: number) {
    return DOW_OPTIONS.find((d) => d.val === val)?.label || "";
}

function formatDateShort(dateStr: string) {
    if (!dateStr) return "";
    const [y, m, d] = dateStr.split("-");
    return `${d}/${m}/${y}`;
}

function getAulaNumber(dia: any, index: number | string) {
    const n = Number(index);
    if (!simulacaoData.value?.dias_gerados) return n + 1;
    return simulacaoData.value.dias_gerados.filter(
        (d: any, idx: number) =>
            idx <= n && ["regular", "extra"].includes(d.tipo),
    ).length;
}

const formGeral = reactive({
    id_modulo: null as string | null,
    data_ini: "",
    descricao: "",
    ano_semestre: null as string | null,
    turno: null as string | null,
    quantidade_periodos: 1,
});

const semestreOptions = computed(() => getAnoSemestreList(10));

const opcoesModulosCiclo = computed(() => [
    { value: "", label: "SELECIONE UM MÓDULO" },
    ...(props.modulos || []).map((m) => ({
        value: m.id,
        label:
            m.carga_horaria > 0
                ? `${m.nome_modulo} · ${formatCarga(m.carga_horaria)}`
                : m.nome_modulo,
    })),
]);

const moduloCicloModel = computed({
    get: () => formGeral.id_modulo || "",
    set: (v: string) => {
        formGeral.id_modulo = v || null;
    },
});

const opcoesSemestre = computed(() => [
    { value: "", label: "SELECIONE O ANO/SEMESTRE" },
    ...semestreOptions.value.map((s) => ({
        value: s.id,
        label: s.nome,
    })),
]);

const anoSemestreModel = computed({
    get: () => formGeral.ano_semestre || "",
    set: (v: string) => {
        formGeral.ano_semestre = v || null;
    },
});

const opcoesTurno = computed(() =>
    TURNO_OPTIONS.map((t) => ({
        value: t.val ?? "",
        label: t.label,
    })),
);

const turnoModel = computed({
    get: () => formGeral.turno || "",
    set: (v: string) => {
        formGeral.turno = v || null;
    },
});

const opcoesQuantidadePeriodos = [1, 2, 3, 4].map((valor) => ({
    value: String(valor),
    label: `${valor} ${valor === 1 ? "PERÍODO" : "PERÍODOS"}`,
}));

const quantidadePeriodosModel = computed({
    get: () => String(formGeral.quantidade_periodos),
    set: (v: string) => {
        const valor = Number(v);
        formGeral.quantidade_periodos = valor >= 1 && valor <= 4 ? valor : 1;
    },
});

watch(
    () => formGeral.data_ini,
    (newDate) => {
        if (newDate && !formGeral.ano_semestre) {
            formGeral.ano_semestre = getAnoSemestre(newDate + "T12:00:00");
        }
    },
);

watch([() => formGeral.id_modulo, () => formGeral.ano_semestre], ([nm, ns]) => {
    if (nm && ns && !formGeral.descricao) {
        const mod = props.modulos?.find((m) => m.id === nm);
        if (mod) formGeral.descricao = `${mod.nome_modulo} - ${ns}`;
    }
});

const diasSemana = ref<any[]>([]);
const formSemana = reactive({
    dia_sem: null as number | null,
    hora_ini: "",
    hora_fim: "",
});
const diasExtras = ref<any[]>([]);
const formExtra = reactive({
    data: "",
    hora_ini: "",
    hora_fim: "",
    observacoes: "",
});
const simulacaoData = ref<any>(null);
const loadingSimulacao = ref(false);

// ── Etapas do ciclo (independentes do calendário) ────────
const savedCicloId = computed(() => props.cicloId || null);
const etapas = ref<CicloEtapa[]>([]);
const loadingEtapas = ref(false);
const etapasError = ref<string | null>(null);
const savingEtapa = ref(false);
const togglingEtapaId = ref<string | null>(null);
const editingEtapaId = ref<string | null>(null);
const formEtapa = reactive({
    nome: "",
    descricao: "",
    data_inicio: "",
    data_fim: "",
    ordem: 1,
    ativo: true,
});

function proximaOrdemEtapa(): number {
    if (etapas.value.length === 0) return 1;
    const maior = Math.max(
        ...etapas.value.map((e) => (Number.isFinite(Number(e.ordem)) ? Number(e.ordem) : 0)),
    );
    return maior + 1;
}

function resetFormEtapa() {
    editingEtapaId.value = null;
    formEtapa.nome = "";
    formEtapa.descricao = "";
    formEtapa.data_inicio = "";
    formEtapa.data_fim = "";
    formEtapa.ordem = proximaOrdemEtapa();
    formEtapa.ativo = true;
}

async function carregarEtapas(idCiclo: string) {
    loadingEtapas.value = true;
    etapasError.value = null;
    try {
        const res = await props.cicloCtx.fetchEtapas(idCiclo);
        if (res.success) {
            etapas.value = res.itens;
            if (!editingEtapaId.value) {
                formEtapa.ordem = proximaOrdemEtapa();
            }
        } else {
            etapas.value = [];
            etapasError.value =
                res.error || "Não foi possível carregar as etapas do ciclo.";
        }
    } finally {
        loadingEtapas.value = false;
    }
}

function handleEditEtapa(etapa: CicloEtapa) {
    editingEtapaId.value = etapa.id;
    formEtapa.nome = etapa.nome || "";
    formEtapa.descricao = etapa.descricao || "";
    formEtapa.data_inicio = etapa.data_inicio || "";
    formEtapa.data_fim = etapa.data_fim || "";
    formEtapa.ordem = Number.isFinite(Number(etapa.ordem)) ? Number(etapa.ordem) : 0;
    formEtapa.ativo = etapa.ativo ?? true;
}

async function handleSaveEtapa() {
    if (!savedCicloId.value) {
        return toast.showToast("Salve o ciclo antes de cadastrar etapas.", {
            type: "error",
        });
    }
    const nomeLimpo = formEtapa.nome.trim();
    if (!nomeLimpo || !formEtapa.data_inicio || !formEtapa.data_fim) {
        return toast.showToast("Nome, data de início e data de fim são obrigatórios.", {
            type: "error",
        });
    }
    if (formEtapa.data_inicio > formEtapa.data_fim) {
        return toast.showToast(
            "A data de início não pode ser posterior à data de fim.",
            { type: "error" },
        );
    }
    const ordemNum = Number(formEtapa.ordem);
    if (Number.isNaN(ordemNum) || ordemNum < 0) {
        return toast.showToast("A ordem deve ser maior ou igual a zero.", {
            type: "error",
        });
    }

    savingEtapa.value = true;
    try {
        const res = await props.cicloCtx.saveEtapa({
            id: editingEtapaId.value,
            id_ciclo: savedCicloId.value,
            nome: nomeLimpo,
            descricao: formEtapa.descricao.trim() || null,
            data_inicio: formEtapa.data_inicio,
            data_fim: formEtapa.data_fim,
            ordem: Math.floor(ordemNum),
            ativo: editingEtapaId.value ? formEtapa.ativo : true,
        });
        if (res.success) {
            await carregarEtapas(savedCicloId.value);
            resetFormEtapa();
        }
    } finally {
        savingEtapa.value = false;
    }
}

async function handleToggleEtapaAtivo(etapa: CicloEtapa) {
    if (!savedCicloId.value) return;
    togglingEtapaId.value = etapa.id;
    try {
        const novoAtivo = !etapa.ativo;
        const res = await props.cicloCtx.saveEtapa(
            {
                id: etapa.id,
                id_ciclo: savedCicloId.value,
                nome: etapa.nome,
                descricao: etapa.descricao ?? null,
                data_inicio: etapa.data_inicio,
                data_fim: etapa.data_fim,
                ordem: etapa.ordem ?? 0,
                ativo: novoAtivo,
            },
            {
                successMessage: novoAtivo
                    ? "Etapa reativada com sucesso!"
                    : "Etapa desativada com sucesso!",
            },
        );
        if (res.success) {
            if (editingEtapaId.value === etapa.id) {
                formEtapa.ativo = novoAtivo;
            }
            await carregarEtapas(savedCicloId.value);
        }
    } finally {
        togglingEtapaId.value = null;
    }
}

const tabsWithCounts = computed(() => {
    const totalDias = diasSemana.value.length + diasExtras.value.length;
    const totalEtapas = etapas.value.length;
    return [
        { key: "geral", label: "Dados Iniciais" },
        {
            key: "programacao",
            label:
                totalDias > 0
                    ? `Programação do Ciclo (${totalDias})`
                    : "Programação do Ciclo",
        },
        {
            key: "etapas",
            label: totalEtapas > 0 ? `Etapas (${totalEtapas})` : "Etapas",
        },
    ];
});

function addDiaSemana() {
    if (
        formSemana.dia_sem === null ||
        !formSemana.hora_ini ||
        !formSemana.hora_fim
    ) {
        return toast.showToast("Preencha os campos de horário e dia", {
            type: "error",
        });
    }
    if (diasSemana.value.some((d) => d.dia_sem === formSemana.dia_sem)) {
        return toast.showToast(
            "Esse dia da semana já tem uma regra cadastrada",
            { type: "error" },
        );
    }
    diasSemana.value.push({
        dia_sem: formSemana.dia_sem,
        hora_ini: formSemana.hora_ini,
        hora_fim: formSemana.hora_fim,
        dia_sem_txt: getDowLabel(formSemana.dia_sem),
    });
    formSemana.dia_sem = null;
    formSemana.hora_ini = "";
    formSemana.hora_fim = "";
    invalidateSimulacao();
}

function removeDiaSemana(idx: number) {
    diasSemana.value.splice(idx, 1);
    invalidateSimulacao();
}

function addDiaExtra() {
    if (!formExtra.data || !formExtra.hora_ini || !formExtra.hora_fim) {
        return toast.showToast("Data e horários obrigatórios", {
            type: "error",
        });
    }
    diasExtras.value.push({ ...formExtra });
    formExtra.data = "";
    formExtra.hora_ini = "";
    formExtra.hora_fim = "";
    formExtra.observacoes = "";
    invalidateSimulacao();
}

function removeDiaExtra(idx: number) {
    diasExtras.value.splice(idx, 1);
    invalidateSimulacao();
}

function invalidateSimulacao() {
    simulacaoData.value = null;
}

const isValidForSave = computed(
    () =>
        simulacaoData.value?.success &&
        simulacaoData.value?.saldo_minutos === 0,
);

async function simularCalendario(options: { silent?: boolean } = {}) {
    const fid = formGeral.id_modulo || props.idModulo;
    if (!fid) {
        activeTab.value = "geral";
        return toast.showToast("Selecione primeiro o Módulo.", {
            type: "error",
        });
    }
    if (!formGeral.data_ini) {
        activeTab.value = "geral";
        return toast.showToast("Preencha a Data de Início.", { type: "error" });
    }
    if (diasSemana.value.length === 0) {
        if (!options.silent) {
            toast.showToast("Adicione ao menos um dia semanal regular.", {
                type: "warning",
            });
        }
        return;
    }
    loadingSimulacao.value = true;
    try {
        simulacaoData.value = await props.cicloCtx.simularCalendario({
            id_modulo: fid,
            data_inicio: formGeral.data_ini,
            dias_semana: diasSemana.value,
            dias_extras: diasExtras.value,
        });
    } catch (e: any) {
        toast.showToast(e.message, { type: "error" });
        simulacaoData.value = { success: false, message: e.message };
    } finally {
        loadingSimulacao.value = false;
    }
}

async function handleSaveFinal() {
    if (!isValidForSave.value) return;
    const fid = formGeral.id_modulo || props.idModulo;
    if (!fid) {
        activeTab.value = "geral";
        return toast.showToast("Selecione um módulo", { type: "error" });
    }
    loading.value = true;
    const ok = await props.cicloCtx.handleSaveCiclo({
        cicloId: props.cicloId || null,
        id_modulo: fid,
        descricao: formGeral.descricao,
        ano_semestre: formGeral.ano_semestre,
        turno: formGeral.turno,
        quantidade_periodos: formGeral.quantidade_periodos,
        data_ini: formGeral.data_ini,
        data_fim: simulacaoData.value.data_fim,
        dias_semana: diasSemana.value,
        dias_extras: diasExtras.value,
    });
    loading.value = false;
    if (ok) {
        emit("saved");
        emit("update:modelValue", false);
    }
}

function fechar() {
    emit("update:modelValue", false);
}

watch(
    () => props.modelValue,
    async (val) => {
        if (val) {
            activeTab.value = "geral";
            simulacaoData.value = null;
            etapas.value = [];
            etapasError.value = null;
            resetFormEtapa();
            if (props.initialData && props.cicloId) {
                formGeral.id_modulo =
                    props.initialData.id_modulo || props.idModulo || null;
                formGeral.data_ini = props.initialData.data_ini || "";
                formGeral.descricao = props.initialData.descricao || "";
                formGeral.ano_semestre = props.initialData.ano_semestre || null;
                formGeral.turno = props.initialData.turno || null;
                formGeral.quantidade_periodos = Number(
                    props.initialData.quantidade_periodos || 1,
                );
                const [config] = await Promise.all([
                    props.cicloCtx.fetchDiasConfig(props.cicloId),
                    carregarEtapas(props.cicloId),
                ]);
                diasSemana.value = config.diasSemana;
                diasExtras.value = config.diasExtras;
                await simularCalendario({ silent: true });
            } else {
                formGeral.id_modulo = props.idModulo || null;
                formGeral.data_ini = "";
                formGeral.descricao = "";
                formGeral.ano_semestre = null;
                formGeral.turno = null;
                formGeral.quantidade_periodos = 1;
                diasSemana.value = [];
                diasExtras.value = [];
            }
        }
    },
    { immediate: true },
);
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        :title="isEdit ? 'Editar Ciclo' : 'Programar Ciclo'"
        eyebrow="OFERTA ACADÊMICA • CICLOS"
        subtitle="Alocação temporal do módulo"
        size="lg"
        tall
        @close="fechar"
    >
        <EdTabs
            :modelValue="activeTab"
            :options="tabsWithCounts"
            ariaLabel="Seções do ciclo"
            compact
            @update:modelValue="activeTab = $event"
        />

        <!-- TAB GERAL -->
        <div v-if="activeTab === 'geral'" class="flex flex-col gap-5">
            <div class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    MÓDULO ACADÊMICO (OBRIGATÓRIO) *
                </span>
                <EdDropdown
                    v-model="moduloCicloModel"
                    :options="opcoesModulosCiclo"
                    :disabled="isEdit"
                    aria-label="Módulo acadêmico"
                    variant="outlined"
                />
            </div>

            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DATA DE INÍCIO *
                    </span>
                    <input
                        v-model="formGeral.data_ini"
                        type="date"
                        class="ed-input tabular-nums"
                    />
                    <p
                        class="text-[11px] leading-snug"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Fim automático pela carga horária.
                    </p>
                </label>

                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        ANO / SEMESTRE LETIVO
                    </span>
                    <EdDropdown
                        v-model="anoSemestreModel"
                        :options="opcoesSemestre"
                        aria-label="Ano ou semestre letivo"
                        variant="outlined"
                    />
                </div>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        TURNO
                    </span>
                    <EdDropdown
                        v-model="turnoModel"
                        :options="opcoesTurno"
                        aria-label="Turno"
                        variant="outlined"
                    />
                </div>

                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        TÍTULO DO CICLO
                    </span>
                    <input
                        v-model="formGeral.descricao"
                        type="text"
                        placeholder="Ex: Turma A - Manhã"
                        class="ed-input"
                    />
                </label>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        PERÍODOS POR AULA *
                    </span>
                    <EdDropdown
                        v-model="quantidadePeriodosModel"
                        :options="opcoesQuantidadePeriodos"
                        aria-label="Quantidade de períodos por aula"
                        variant="outlined"
                    />
                    <p
                        class="text-[11px] leading-snug"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Define quantos lançamentos de frequência cada aula terá.
                    </p>
                </div>
            </div>
        </div>

        <!-- TAB PROGRAMAÇÃO -->
        <CicloTabProgramacao
            v-if="activeTab === 'programacao'"
            :dias-semana="diasSemana"
            :form-semana="formSemana"
            :DOW_OPTIONS="DOW_OPTIONS"
            :dias-extras="diasExtras"
            :form-extra="formExtra"
            :simulacao-data="simulacaoData"
            :loading-simulacao="loadingSimulacao"
            :data-ini="formGeral.data_ini"
            :format-carga="formatCarga"
            :format-date-short="formatDateShort"
            :get-dow-label="getDowLabel"
            :get-aula-number="getAulaNumber"
            @add-dia-semana="addDiaSemana"
            @remove-dia-semana="removeDiaSemana"
            @simular-calendario="simularCalendario"
            @add-dia-extra="addDiaExtra"
            @remove-dia-extra="removeDiaExtra"
        />

        <!-- TAB ETAPAS -->
        <CicloTabEtapas
            v-if="activeTab === 'etapas'"
            :saved-ciclo-id="savedCicloId"
            :etapas="etapas"
            :loading-etapas="loadingEtapas"
            :etapas-error="etapasError"
            :saving-etapa="savingEtapa"
            :toggling-etapa-id="togglingEtapaId"
            :editing-etapa-id="editingEtapaId"
            :form-etapa="formEtapa"
            @save-etapa="handleSaveEtapa"
            @reset-etapa="resetFormEtapa"
            @edit-etapa="handleEditEtapa"
            @toggle-etapa-ativo="handleToggleEtapaAtivo"
            @retry-fetch="savedCicloId && carregarEtapas(savedCicloId)"
            @go-to-tab="activeTab = $event"
        />

        <template #footer>
            <div
                class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 w-full"
            >
                <div class="min-w-0">
                    <EdStatusPill
                        v-if="!isValidForSave"
                        label="RODE A SIMULAÇÃO E ZERE O SALDO PARA SALVAR"
                        variant="warning"
                    />
                    <EdStatusPill
                        v-else
                        label="CRONOGRAMA VÁLIDO · SALDO ZERO"
                        variant="success"
                    />
                </div>

                <div class="flex items-center justify-end gap-2.5 shrink-0">
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        @click="fechar"
                    >
                        Cancelar / Fechar
                    </button>
                    <button
                        type="button"
                        class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                        :disabled="loading || !isValidForSave"
                        @click="handleSaveFinal"
                    >
                        <span v-if="loading" class="ed-btn-spinner" />
                        <span>
                            {{
                                loading
                                    ? "Processando..."
                                    : "Gravar Ciclo e Calendário"
                            }}
                        </span>
                    </button>
                </div>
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
    animation: edCicSpin 0.8s linear infinite;
}

@keyframes edCicSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
