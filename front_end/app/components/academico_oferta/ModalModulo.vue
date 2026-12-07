<script setup lang="ts">
import { computed, reactive, ref, watch } from "vue";
import { useCargaHoraria } from "~/composables/useCargaHoraria";
import { useToast } from "~/composables/useToast";
import OfertaModalConfirmacao from "./OfertaModalConfirmacao.vue";
import ModuloTabComponentes from "./modulo/ModuloTabComponentes.vue";
import ModuloTabPlanos from "./modulo/ModuloTabPlanos.vue";

interface Componente {
    id: string;
    nome_componente: string;
}

interface PlanoAula {
    id?: string;
    id_componente: string | null;
    titulo_plano: string;
    ementa: string | null;
}

interface ModuloCtx {
    saveModulo: (data: {
        id: string | null;
        nome_modulo: string;
        descricao: string;
        carga_horaria: number | null;
    }) => Promise<string | null>;
    componentesDoModulo: any[];
    loadingComponentesModulo: boolean;
    loadingAddComponente: boolean;
    fetchComponentesDoModulo: (id: string) => Promise<void>;
    addComponente: (id: string, d: any) => Promise<void>;
    removeComponente: (id: string, idc: string) => Promise<void>;
    planos: any[];
    loadingPlanos: boolean;
    loadingPlano: boolean;
    fetchPlanos: (id: string) => Promise<void>;
    savePlano: (id: string, d: any) => Promise<boolean>;
    deletePlano: (id: string) => Promise<void>;
}

const props = defineProps<{
    modelValue: boolean;
    isEdit?: boolean;
    moduloId?: string | null;
    initialData?: any | null;
    componentes: Componente[];
    moduloCtx: ModuloCtx;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: boolean];
    saved: [];
}>();

const toast = useToast();
const activeTab = ref("geral");
const savedModuloId = ref<string | null>(null);
const currentModuloId = computed(() => props.moduloId || savedModuloId.value);

const componentesDoModulo = computed(() => props.moduloCtx.componentesDoModulo);
const loadingComponentesModulo = computed(
    () => props.moduloCtx.loadingComponentesModulo,
);
const loadingAddComponente = computed(
    () => props.moduloCtx.loadingAddComponente,
);
const planos = computed(() => props.moduloCtx.planos);
const loadingPlanos = computed(() => props.moduloCtx.loadingPlanos);
const loadingPlano = computed(() => props.moduloCtx.loadingPlano);

const tabsWithCounts = computed(() => [
    { key: "geral", label: "Informações Gerais" },
    {
        key: "componentes",
        label:
            componentesDoModulo.value.length > 0
                ? `Componentes (${componentesDoModulo.value.length})`
                : "Componentes",
    },
    {
        key: "planos",
        label:
            planos.value.length > 0
                ? `Planos de Aula (${planos.value.length})`
                : "Planos de Aula",
    },
]);

const loadingModulo = ref(false);
const { toHHMM } = useCargaHoraria();
const formModulo = reactive({
    nome_modulo: "",
    descricao: "",
    carga_horaria: null as number | null,
});

const totalCargaModulo = computed(() =>
    props.moduloCtx.componentesDoModulo.reduce(
        (sum: number, mc: any) => sum + (mc.carga_horaria || 0),
        0,
    ),
);

const modalSubtitle = computed(() =>
    totalCargaModulo.value > 0
        ? `Configuração pedagógica · Total: ${toHHMM(totalCargaModulo.value)}`
        : "Configuração pedagógica",
);

const formMC = reactive({
    id_componente: null as string | null,
    horas: null as number | null,
    minutos: null as number | null,
    obrigatorio: true,
});

const componentesDisponiveis = computed(() => {
    const ids = new Set(
        props.moduloCtx.componentesDoModulo.map((mc: any) => mc.id_componente),
    );
    return props.componentes.filter((c) => !ids.has(c.id));
});

const componentesParaPlano = computed(() => {
    if (props.moduloCtx.componentesDoModulo.length > 0) {
        return props.moduloCtx.componentesDoModulo.map((mc: any) => ({
            id: mc.id_componente,
            nome_componente: mc.nome_componente,
        }));
    }
    return props.componentes;
});

async function handleAddComponente() {
    if (!formMC.id_componente) return;
    if (!currentModuloId.value) {
        toast.showToast("Salve o módulo primeiro", { type: "error" });
        return;
    }
    const h = parseInt(formMC.horas as any) || 0;
    const m = parseInt(formMC.minutos as any) || 0;
    const tm = h * 60 + m;
    if (tm <= 0) {
        toast.showToast("Informe a carga horária", { type: "error" });
        return;
    }
    await props.moduloCtx.addComponente(currentModuloId.value, {
        id_componente: formMC.id_componente,
        carga_horaria: tm,
        obrigatorio: formMC.obrigatorio,
    });
    formMC.id_componente = null;
    formMC.horas = null;
    formMC.minutos = null;
}

async function handleRemoveComponente(idc: string) {
    if (!currentModuloId.value) return;
    await props.moduloCtx.removeComponente(currentModuloId.value, idc);
}

const editingPlanoId = ref<string | null>(null);
const formPlano = reactive<PlanoAula>({
    id_componente: null,
    titulo_plano: "",
    ementa: "",
});
const showConfirmDeletePlano = ref(false);
const planoToDelete = ref<string | null>(null);
const isDeletingPlano = ref(false);

async function handleSavePlano() {
    if (!formPlano.id_componente || !formPlano.titulo_plano.trim()) {
        toast.showToast("Componente e título são obrigatórios", {
            type: "error",
        });
        return;
    }
    if (!currentModuloId.value) return;
    const ok = await props.moduloCtx.savePlano(currentModuloId.value, {
        id: editingPlanoId.value,
        id_componente: formPlano.id_componente,
        titulo_plano: formPlano.titulo_plano,
        ementa: formPlano.ementa,
    });
    if (ok) resetPlanoForm();
}

function editPlano(p: any) {
    editingPlanoId.value = p.id;
    formPlano.id_componente = p.id_componente;
    formPlano.titulo_plano = p.titulo_plano;
    formPlano.ementa = p.ementa;
}

function resetPlanoForm() {
    editingPlanoId.value = null;
    formPlano.id_componente = null;
    formPlano.titulo_plano = "";
    formPlano.ementa = "";
}

function confirmDeletePlano(id: string) {
    planoToDelete.value = id;
    showConfirmDeletePlano.value = true;
}

async function handleDeletePlano() {
    if (!planoToDelete.value) return;
    isDeletingPlano.value = true;
    await props.moduloCtx.deletePlano(planoToDelete.value);
    await props.moduloCtx.fetchPlanos(currentModuloId.value!);
    isDeletingPlano.value = false;
    showConfirmDeletePlano.value = false;
    planoToDelete.value = null;
}

async function handleSaveModulo() {
    if (!formModulo.nome_modulo.trim()) {
        toast.showToast("O nome do módulo é obrigatório", { type: "error" });
        return;
    }
    loadingModulo.value = true;
    const id = await props.moduloCtx.saveModulo({
        id: props.moduloId || null,
        nome_modulo: formModulo.nome_modulo,
        descricao: formModulo.descricao,
        carga_horaria: totalCargaModulo.value,
    });
    loadingModulo.value = false;
    if (id) {
        savedModuloId.value = id;
        emit("saved");
        if (!props.isEdit) activeTab.value = "componentes";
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
            savedModuloId.value = null;
            if (props.initialData) {
                formModulo.nome_modulo = props.initialData.nome_modulo || "";
                formModulo.descricao = props.initialData.descricao || "";
                formModulo.carga_horaria =
                    (props.initialData as any).carga_horaria ?? null;
                if (props.moduloId) {
                    props.moduloCtx.fetchPlanos(props.moduloId);
                    props.moduloCtx.fetchComponentesDoModulo(props.moduloId);
                }
            } else {
                formModulo.nome_modulo = "";
                formModulo.descricao = "";
                formModulo.carga_horaria = null;
            }
            resetPlanoForm();
            formMC.id_componente = null;
            formMC.horas = null;
            formMC.minutos = null;
            formMC.obrigatorio = true;
        }
    },
    { immediate: true },
);

watch(activeTab, async (tab) => {
    if (tab === "componentes" && currentModuloId.value) {
        await props.moduloCtx.fetchComponentesDoModulo(currentModuloId.value);
    }
    if (tab === "planos" && currentModuloId.value) {
        await props.moduloCtx.fetchPlanos(currentModuloId.value);
    }
});
</script>

<template>
    <div>
        <EdModal
            :modelValue="modelValue"
            :title="isEdit ? 'Editar Módulo' : 'Novo Módulo'"
            eyebrow="OFERTA ACADÊMICA • MÓDULOS"
            :subtitle="modalSubtitle"
            size="lg"
            @close="fechar"
        >
            <template #eyebrow-extra>
                <EdStatusPill
                    v-if="totalCargaModulo > 0"
                    :label="`TOTAL ${toHHMM(totalCargaModulo)}`"
                    variant="neutral"
                    :dot="false"
                />
            </template>

            <EdTabs
                :modelValue="activeTab"
                :options="tabsWithCounts"
                ariaLabel="Seções do módulo"
                compact
                @update:modelValue="activeTab = $event"
            />

            <!-- TAB GERAL -->
            <div v-if="activeTab === 'geral'" class="flex flex-col gap-5">
                <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                    <label class="ed-field-group md:col-span-2">
                        <span class="ed-field-label ed-label-sm uppercase">
                            NOME DO MÓDULO *
                        </span>
                        <input
                            v-model="formModulo.nome_modulo"
                            type="text"
                            placeholder="Ex: Fundamentos de IA"
                            class="ed-input"
                        />
                    </label>

                    <div class="ed-field-group">
                        <span class="ed-field-label ed-label-sm uppercase">
                            CARGA HORÁRIA TOTAL
                        </span>
                        <div class="ed-display-field tabular-nums">
                            {{ toHHMM(totalCargaModulo) || "0:00" }}
                        </div>
                        <p
                            class="text-[11px] leading-snug"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Soma automática dos componentes na aba seguinte.
                        </p>
                    </div>
                </div>

                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DESCRIÇÃO / OBJETIVO
                    </span>
                    <div class="ed-richtext-wrap">
                        <RichTextEditor
                            v-model="formModulo.descricao"
                            placeholder="Descreva o que será abordado neste módulo..."
                        />
                    </div>
                </div>
            </div>

            <!-- TAB COMPONENTES -->
            <ModuloTabComponentes
                v-if="activeTab === 'componentes'"
                :saved-modulo-id="currentModuloId"
                :formMC="formMC"
                :componentes-disponiveis="componentesDisponiveis"
                :componentes-do-modulo="componentesDoModulo"
                :loading-componentes-modulo="loadingComponentesModulo"
                :loading-add-componente="loadingAddComponente"
                @add-componente="handleAddComponente"
                @remove-componente="handleRemoveComponente"
            />

            <!-- TAB PLANOS -->
            <ModuloTabPlanos
                v-if="activeTab === 'planos'"
                :saved-modulo-id="currentModuloId"
                :editing-plano-id="editingPlanoId"
                :form-plano="formPlano"
                :componentes-para-plano="componentesParaPlano"
                :planos="planos"
                :loading-planos="loadingPlanos"
                :loading-plano="loadingPlano"
                @save-plano="handleSavePlano"
                @reset-plano="resetPlanoForm"
                @edit-plano="editPlano"
                @delete-plano="confirmDeletePlano"
            />

            <template #footer>
                <div class="flex items-center justify-end gap-2.5 w-full">
                    <template v-if="activeTab === 'geral'">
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
                            :disabled="loadingModulo"
                            @click="handleSaveModulo"
                        >
                            <span v-if="loadingModulo" class="ed-btn-spinner" />
                            <span>
                                {{
                                    loadingModulo
                                        ? "Processando..."
                                        : "Salvar Módulo"
                                }}
                            </span>
                        </button>
                    </template>
                    <button
                        v-else
                        type="button"
                        class="ed-btn-secondary px-5 py-2"
                        @click="fechar"
                    >
                        Fechar
                    </button>
                </div>
            </template>
        </EdModal>

        <OfertaModalConfirmacao
            v-model="showConfirmDeletePlano"
            title="Excluir Plano de Aula"
            message="Tem certeza que deseja excluir este plano de aula?"
            type="danger"
            confirmText="Excluir Plano"
            :loading="isDeletingPlano"
            @confirm="handleDeletePlano"
        />
    </div>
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

.ed-display-field {
    width: 100%;
    min-height: 40px;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-secondary);
    font-family: var(--ed-font-mono);
    font-size: 14px;
    font-weight: 600;
    display: flex;
    align-items: center;
}

.ed-richtext-wrap :deep(.rounded-t-lg) {
    background-color: var(--ed-surface-low) !important;
    border-color: var(--ed-outline-variant) !important;
    border-radius: 4px 4px 0 0 !important;
}

.ed-richtext-wrap :deep(.rounded-b-lg) {
    background-color: var(--ed-surface-lowest) !important;
    border-color: var(--ed-outline-variant) !important;
    color: var(--ed-on-surface) !important;
    border-radius: 0 0 4px 4px !important;
}

.ed-richtext-wrap :deep(.prose-editor),
.ed-richtext-wrap :deep(.prose-editor h3),
.ed-richtext-wrap :deep(.prose-editor strong) {
    color: var(--ed-on-surface);
}

.ed-richtext-wrap :deep(.prose-editor h2) {
    color: var(--ed-secondary);
}

.ed-richtext-wrap :deep(.prose-editor p.is-editor-empty:first-child::before) {
    color: var(--ed-outline);
}

.ed-richtext-wrap :deep(button) {
    color: var(--ed-on-surface-variant);
    border-radius: 2px;
}

.ed-richtext-wrap :deep(button:hover) {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
}

.ed-richtext-wrap :deep(button.bg-primary) {
    background-color: var(--ed-primary) !important;
    color: var(--ed-on-primary) !important;
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edModSpin 0.8s linear infinite;
}

@keyframes edModSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
