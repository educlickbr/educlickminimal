<script setup lang="ts">
import { computed, reactive, ref, watch } from "vue";
import { useToast } from "~/composables/useToast";
import OfertaModalConfirmacao from "./OfertaModalConfirmacao.vue";
import CursoTabAreas from "./curso/CursoTabAreas.vue";
import CursoTabGrade from "./curso/CursoTabGrade.vue";

interface Modulo {
    id: string;
    nome_modulo: string;
}

interface CursoCtx {
    areasDisponiveis: any[];
    loadingListAreas: boolean;
    loadingArea: boolean;
    fetchAreas: () => Promise<void>;
    saveArea: (d: any) => Promise<boolean>;
    deleteArea: (id: string) => Promise<void>;
    saveCurso: (d: any) => Promise<string | null>;
    modulosDoCurso: any[];
    loadingModulosCurso: boolean;
    loadingCM: boolean;
    fetchModulosDoCurso: (id: string) => Promise<void>;
    addModulo: (id: string, d: any) => Promise<void>;
    removeModulo: (id: string, idm: string) => Promise<void>;
}

const props = defineProps<{
    modelValue: boolean;
    isEdit?: boolean;
    cursoId?: string | null;
    initialData?: any | null;
    modulos: Modulo[];
    cursoCtx: CursoCtx;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: boolean];
    saved: [];
}>();

const toast = useToast();
const activeTab = ref("geral");
const savedCursoId = ref<string | null>(null);
const currentCursoId = computed(() => props.cursoId || savedCursoId.value);
const loadingCurso = ref(false);

const formCurso = reactive({
    nome_curso: "",
    descricao: "",
    id_area: null as string | null,
});

const areasDisponiveis = computed(() => props.cursoCtx.areasDisponiveis);
const loadingListAreas = computed(() => props.cursoCtx.loadingListAreas);
const loadingArea = computed(() => props.cursoCtx.loadingArea);
const modulosDoCurso = computed(() => props.cursoCtx.modulosDoCurso);
const loadingModulosCurso = computed(() => props.cursoCtx.loadingModulosCurso);
const loadingCM = computed(() => props.cursoCtx.loadingCM);

const tabsWithCounts = computed(() => [
    {
        key: "areas",
        label:
            areasDisponiveis.value.length > 0
                ? `1. Áreas (${areasDisponiveis.value.length})`
                : "1. Áreas",
    },
    { key: "geral", label: "2. Informações Gerais" },
    {
        key: "grade",
        label:
            modulosDoCurso.value.length > 0
                ? `3. Grade Curricular (${modulosDoCurso.value.length})`
                : "3. Grade Curricular",
    },
]);

const opcoesAreas = computed(() => [
    { value: "", label: "SELECIONE A ÁREA" },
    ...areasDisponiveis.value.map((a: any) => ({
        value: a.id,
        label: a.nome_area,
    })),
]);

const areaCursoModel = computed({
    get: () => formCurso.id_area || "",
    set: (v: string) => {
        formCurso.id_area = v || null;
    },
});

const formArea = reactive({
    id: null as string | null,
    nome_area: "",
    descricao: "",
});

const showConfirmDeleteArea = ref(false);
const deleteAreaTarget = ref<string | null>(null);
const isDeletingArea = ref(false);

function resetFormArea() {
    formArea.id = null;
    formArea.nome_area = "";
    formArea.descricao = "";
}

function editArea(a: any) {
    formArea.id = a.id;
    formArea.nome_area = a.nome_area;
    formArea.descricao = a.descricao || "";
}

async function handleSaveArea() {
    const ok = await props.cursoCtx.saveArea({ ...formArea });
    if (ok) resetFormArea();
}

function handleDeleteArea(id: string) {
    deleteAreaTarget.value = id;
    showConfirmDeleteArea.value = true;
}

async function confirmHandleDeleteArea() {
    if (!deleteAreaTarget.value) return;
    isDeletingArea.value = true;
    await props.cursoCtx.deleteArea(deleteAreaTarget.value);
    isDeletingArea.value = false;
    showConfirmDeleteArea.value = false;
    deleteAreaTarget.value = null;
}

const formCM = reactive({ id_modulo: null as string | null, ordem: 0 });
const modulosDisponiveis = computed(() => {
    const ids = new Set(
        props.cursoCtx.modulosDoCurso.map((m: any) => m.id_modulo),
    );
    return props.modulos.filter((m) => !ids.has(m.id));
});

async function handleAddModulo() {
    if (!formCM.id_modulo) return;
    if (!currentCursoId.value) {
        toast.showToast("Salve o curso primeiro", { type: "error" });
        return;
    }
    await props.cursoCtx.addModulo(currentCursoId.value, {
        id_modulo: formCM.id_modulo,
        ordem: formCM.ordem,
    });
    formCM.id_modulo = null;
    formCM.ordem = modulosDoCurso.value.length + 1;
}

async function handleRemoveModulo(idm: string) {
    if (!currentCursoId.value) return;
    await props.cursoCtx.removeModulo(currentCursoId.value, idm);
}

async function handleSaveCurso() {
    if (!formCurso.nome_curso.trim()) {
        toast.showToast("O nome do curso é obrigatório", { type: "error" });
        return;
    }
    loadingCurso.value = true;
    const id = await props.cursoCtx.saveCurso({
        ...formCurso,
        id: props.cursoId || null,
    });
    loadingCurso.value = false;
    if (id) {
        savedCursoId.value = id;
        emit("saved");
        if (!props.isEdit) activeTab.value = "grade";
    }
}

function fechar() {
    emit("update:modelValue", false);
}

watch(
    () => props.modelValue,
    async (val) => {
        if (val) {
            activeTab.value = props.isEdit ? "geral" : "areas";
            savedCursoId.value = null;
            await props.cursoCtx.fetchAreas();
            if (props.initialData) {
                formCurso.nome_curso = props.initialData.nome_curso || "";
                formCurso.descricao = props.initialData.descricao || "";
                formCurso.id_area = props.initialData.id_area || null;
                if (props.cursoId) {
                    await props.cursoCtx.fetchModulosDoCurso(props.cursoId);
                }
            } else {
                formCurso.nome_curso = "";
                formCurso.descricao = "";
                formCurso.id_area = null;
            }
            formCM.id_modulo = null;
            resetFormArea();
        }
    },
    { immediate: true },
);

watch(activeTab, async (tab) => {
    if (tab === "grade" && currentCursoId.value) {
        await props.cursoCtx.fetchModulosDoCurso(currentCursoId.value);
    }
});
</script>

<template>
    <div>
        <EdModal
            :modelValue="modelValue"
            :title="isEdit ? 'Editar Curso' : 'Novo Curso'"
            eyebrow="OFERTA ACADÊMICA • CURSOS"
            subtitle="Configuração da grade curricular"
            size="lg"
            @close="fechar"
        >
            <EdTabs
                :modelValue="activeTab"
                :options="tabsWithCounts"
                ariaLabel="Seções do curso"
                compact
                @update:modelValue="activeTab = $event"
            />

            <!-- TAB GERAL -->
            <div v-if="activeTab === 'geral'" class="flex flex-col gap-5">
                <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                    <label class="ed-field-group md:col-span-2">
                        <span class="ed-field-label ed-label-sm uppercase">
                            NOME DO CURSO *
                        </span>
                        <input
                            v-model="formCurso.nome_curso"
                            type="text"
                            placeholder="Ex: Engenharia de Software"
                            class="ed-input"
                        />
                    </label>

                    <div class="ed-field-group">
                        <span class="ed-field-label ed-label-sm uppercase">
                            ÁREA EDUCACIONAL
                        </span>
                        <EdDropdown
                            v-model="areaCursoModel"
                            :options="opcoesAreas"
                            aria-label="Área educacional"
                            variant="outlined"
                        />
                    </div>
                </div>

                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DESCRIÇÃO DO CURSO
                    </span>
                    <div class="ed-richtext-wrap">
                        <RichTextEditor
                            v-model="formCurso.descricao"
                            placeholder="Descreva os objetivos e o público-alvo deste curso..."
                        />
                    </div>
                </div>
            </div>

            <!-- TAB ÁREAS -->
            <CursoTabAreas
                v-if="activeTab === 'areas'"
                :form-area="formArea"
                :areas-disponiveis="areasDisponiveis"
                :loading-list-areas="loadingListAreas"
                :loading-area="loadingArea"
                @save-area="handleSaveArea"
                @reset-form-area="resetFormArea"
                @edit-area="editArea"
                @delete-area="handleDeleteArea"
            />

            <!-- TAB GRADE -->
            <CursoTabGrade
                v-if="activeTab === 'grade'"
                :saved-curso-id="currentCursoId"
                :formCM="formCM"
                :modulos-disponiveis="modulosDisponiveis"
                :modulos-do-curso="modulosDoCurso"
                :loading-modulos-curso="loadingModulosCurso"
                :loadingCM="loadingCM"
                @add-modulo="handleAddModulo"
                @remove-modulo="handleRemoveModulo"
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
                            :disabled="loadingCurso"
                            @click="handleSaveCurso"
                        >
                            <span v-if="loadingCurso" class="ed-btn-spinner" />
                            <span>
                                {{
                                    loadingCurso
                                        ? "Processando..."
                                        : "Salvar Curso"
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
            v-model="showConfirmDeleteArea"
            title="Excluir Área"
            message="Tem certeza que deseja excluir esta área educacional?"
            type="danger"
            confirmText="Excluir"
            :loading="isDeletingArea"
            @confirm="confirmHandleDeleteArea"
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
    animation: edCurSpin 0.8s linear infinite;
}

@keyframes edCurSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
