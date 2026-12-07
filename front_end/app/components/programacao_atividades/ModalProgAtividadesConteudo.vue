<script setup lang="ts">
import { computed, reactive, ref, watch } from "vue";
import UploadArquivo from "~/components/programacao_atividades/UploadArquivo.vue";
import UploadMini from "~/components/programacao_atividades/UploadMini.vue";

const props = defineProps<{
    modelValue: boolean;
    isEdit?: boolean;
    initialData?: any | null;
    onSave: (data: any) => Promise<boolean>;
    blocosDisponiveis: any[];
    blocosSelecionados: string[];
    abaAtiva: string;
    getEntidadeId?: () => string | null;
    carregarAvaliacao?: (
        id: string,
        idEntidade?: string | null,
    ) => Promise<any>;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: boolean];
    "update:blocosSelecionados": [value: string[]];
    "update:abaAtiva": [value: string];
    saved: [];
}>();

const saving = ref(false);

const steps = [
    { key: "geral", label: "Dados Gerais", num: 1 },
    { key: "perguntas", label: "Perguntas", num: 2 },
    { key: "blocos", label: "Blocos", num: 3 },
];

const tipos = [
    { value: "material", label: "Material" },
    { value: "atividade", label: "Atividade" },
    { value: "avaliacao", label: "Questionário" },
];

const abaAtiva = computed({
    get: () => props.abaAtiva,
    set: (v) => emit("update:abaAtiva", v),
});

const visibleSteps = computed(() => {
    return steps
        .filter((s) => s.key !== "perguntas" || form.tipo === "avaliacao")
        .map((s, i) => ({ ...s, num: i + 1 }));
});

function stepIdx(key: string): number {
    return visibleSteps.value.findIndex((s) => s.key === key);
}

const stepIndex = computed(() => stepIdx(abaAtiva.value));

const blocosSelecionados = computed({
    get: () => props.blocosSelecionados,
    set: (v) => emit("update:blocosSelecionados", v),
});

interface Alternativa {
    id?: string;
    texto: string;
    correta: boolean;
    id_arquivo?: string | null;
}

interface Pergunta {
    id?: string;
    tipo: string;
    enunciado: string;
    pontuacao: number;
    obrigatoria: boolean;
    alternativas: Alternativa[];
    id_arquivo?: string | null;
}

const perguntas = ref<Pergunta[]>([]);
const ordemPerguntas = ref<"fixa" | "aleatoria">("fixa");
const ambienteSeguro = ref(false);
const autoavaliacao = ref(false);

async function carregarPerguntas(idConteudo: string) {
    try {
        const res = props.carregarAvaliacao
            ? await props.carregarAvaliacao(idConteudo, props.getEntidadeId?.())
            : null;
        if (res?.avaliacao?.ordem_perguntas) {
            ordemPerguntas.value =
                res.avaliacao.ordem_perguntas === "aleatoria"
                    ? "aleatoria"
                    : "fixa";
        }
        ambienteSeguro.value = !!res?.avaliacao?.ambiente_seguro;
        autoavaliacao.value = !!res?.avaliacao?.autoavaliacao;
        if (Array.isArray(res?.perguntas)) {
            perguntas.value = res.perguntas.map((p: any) => ({
                id: p.id,
                tipo: p.tipo || "dissertativa",
                enunciado: p.enunciado || "",
                pontuacao: Number(p.pontuacao || 0),
                obrigatoria: p.obrigatoria !== false,
                id_arquivo: p.id_arquivo || null,
                alternativas: Array.isArray(p.alternativas)
                    ? p.alternativas.map((a: any) => ({
                          id: a.id,
                          texto: a.texto || "",
                          correta: !!a.correta,
                          id_arquivo: a.id_arquivo || null,
                      }))
                    : [],
            }));
        } else {
            perguntas.value = [];
        }
    } catch {
        perguntas.value = [];
    }
}

const form = reactive({
    id: null as string | null,
    tipo: "" as string,
    titulo: "",
    descricao: "",
    id_arquivo: null as string | null,
    url: "",
});

watch(
    () => props.modelValue,
    (val) => {
        if (val) {
            if (props.initialData) {
                form.id = props.initialData.id;
                form.tipo = props.initialData.tipo || "";
                form.titulo = props.initialData.titulo || "";
                form.descricao = props.initialData.descricao || "";
                form.id_arquivo = props.initialData.id_arquivo || null;
                form.url = props.initialData.url || "";
                perguntas.value = [];
                if (form.tipo === "avaliacao" && form.id) {
                    void carregarPerguntas(form.id);
                }
            } else {
                form.id = null;
                form.tipo = "";
                form.titulo = "";
                form.descricao = "";
                form.id_arquivo = null;
                form.url = "";
                perguntas.value = [];
                ordemPerguntas.value = "fixa";
                ambienteSeguro.value = false;
                autoavaliacao.value = false;
            }
            abaAtiva.value = "geral";
        }
    },
    { immediate: true },
);

function addPergunta() {
    perguntas.value.push({
        tipo: autoavaliacao.value ? "multipla_escolha" : "dissertativa",
        enunciado: "",
        pontuacao: 0,
        obrigatoria: true,
        alternativas: autoavaliacao.value
            ? [{ texto: "", correta: false, id_arquivo: null }]
            : [],
        id_arquivo: null,
    });
}

function marcarCorreta(perguntaIdx: number, altIdx: number) {
    const p = perguntas.value[perguntaIdx];
    if (!p) return;
    p.alternativas.forEach((a, i) => {
        a.correta = i === altIdx;
    });
}

function toggleBloco(id: string) {
    const arr = [...blocosSelecionados.value];
    const idx = arr.indexOf(id);
    if (idx >= 0) arr.splice(idx, 1);
    else arr.push(id);
    blocosSelecionados.value = arr;
}

function irParaStep(key: string) {
    const stepsKeys = visibleSteps.value.map((s) => s.key);
    const currentIdx = stepsKeys.indexOf(abaAtiva.value);
    const targetIdx = stepsKeys.indexOf(key);
    if (targetIdx <= currentIdx) {
        abaAtiva.value = key;
    }
}

function nextStep() {
    const vSteps = visibleSteps.value;
    if (vSteps.length === 0) return;
    const idx = stepIdx(abaAtiva.value);
    if (idx < 0) {
        abaAtiva.value = vSteps[0]?.key ?? "geral";
        return;
    }
    if (idx < vSteps.length - 1) {
        abaAtiva.value = vSteps[idx + 1]?.key ?? "geral";
    }
}

function prevStep() {
    const vSteps = visibleSteps.value;
    if (vSteps.length === 0) return;
    const idx = stepIdx(abaAtiva.value);
    if (idx < 0) {
        emit("update:modelValue", false);
        return;
    }
    if (idx > 0) {
        abaAtiva.value = vSteps[idx - 1]?.key ?? "geral";
    } else {
        emit("update:modelValue", false);
    }
}

async function handleSave() {
    if (!form.titulo.trim() || !form.tipo) return;

    saving.value = true;

    const payload = {
        ...form,
        perguntas: form.tipo === "avaliacao" ? perguntas.value : undefined,
        ordem_perguntas:
            form.tipo === "avaliacao" ? ordemPerguntas.value : undefined,
        ambiente_seguro:
            form.tipo === "avaliacao" ? ambienteSeguro.value : undefined,
        autoavaliacao: form.tipo === "avaliacao" ? autoavaliacao.value : undefined,
    };

    const ok = await props.onSave(payload);
    saving.value = false;

    if (ok) {
        emit("saved");
        emit("update:modelValue", false);
    }
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        :title="isEdit ? 'Editar Conteúdo' : 'Novo Conteúdo'"
        eyebrow="REPOSITÓRIO • CONTEÚDO"
        :subtitle="form.titulo || 'Configure o material, atividade ou questionário'"
        size="lg"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="$emit('update:modelValue', $event)"
    >
        <!-- Step Indicator Editorial (1 -> 2 -> 3) -->
        <div class="ed-modal-steps mb-5">
            <button
                v-for="step in visibleSteps"
                :key="step.key"
                type="button"
                @click="irParaStep(step.key)"
                class="ed-step-item"
                :class="{
                    'step--active': abaAtiva === step.key,
                    'step--done': stepIdx(step.key) < stepIdx(abaAtiva),
                    'step--future': stepIdx(step.key) > stepIdx(abaAtiva),
                }"
            >
                <span class="ed-step-bubble tabular-nums">
                    <Icon
                        v-if="stepIdx(step.key) < stepIdx(abaAtiva)"
                        name="ph:check-bold"
                        class="w-3 h-3"
                    />
                    <span v-else>{{ step.num }}</span>
                </span>
                <span class="ed-step-label ed-label-sm uppercase">
                    {{ step.label }}
                </span>
            </button>
        </div>

        <!-- Passo 1: Dados Gerais -->
        <div v-if="abaAtiva === 'geral'" class="flex flex-col gap-5">
            <div class="flex flex-col gap-2">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-secondary)"
                >
                    01 / TIPO DE CONTEÚDO *
                </span>
                <div class="flex flex-wrap gap-2">
                    <button
                        v-for="t in tipos"
                        :key="t.value"
                        type="button"
                        @click="form.tipo = t.value"
                        class="ed-tipo-btn"
                        :class="[
                            form.tipo === t.value
                                ? `ed-tipo-btn--active ed-tipo--${t.value}`
                                : '',
                        ]"
                    >
                        {{ t.label }}
                    </button>
                </div>
            </div>

            <div class="flex flex-col gap-1.5">
                <label
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Título *
                </label>
                <input
                    v-model="form.titulo"
                    type="text"
                    placeholder="Ex: Introdução ao Roteiro"
                    class="ed-input"
                />
            </div>

            <div class="flex flex-col gap-1.5">
                <label
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Descrição (Opcional)
                </label>
                <textarea
                    v-model="form.descricao"
                    rows="2"
                    placeholder="Descreva o conteúdo..."
                    class="ed-input resize-none"
                />
            </div>

            <div
                class="pt-4 border-t grid grid-cols-1 md:grid-cols-2 gap-4"
                style="border-color: var(--ed-outline-variant)"
            >
                <UploadArquivo
                    v-model="form.id_arquivo"
                    label="Arquivo (Opcional)"
                    placeholder="Clique para selecionar um arquivo"
                    :getIdEntidade="getEntidadeId"
                />
                <div class="flex flex-col gap-1.5">
                    <label
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        URL (Opcional)
                    </label>
                    <input
                        v-model="form.url"
                        type="text"
                        placeholder="https://..."
                        class="ed-input"
                    />
                </div>
            </div>
        </div>

        <!-- Passo 2: Perguntas (só para avaliação) -->
        <div
            v-else-if="abaAtiva === 'perguntas'"
            class="flex flex-col gap-4"
        >
            <!-- Config fixa -->
            <div class="ed-perguntas-config">
                <div class="flex flex-wrap items-center justify-between gap-3">
                    <div class="flex flex-wrap items-center gap-3">
                        <span
                            class="ed-label-sm uppercase tabular-nums"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ perguntas.length }} pergunta(s)
                        </span>
                        <div class="flex items-center gap-1.5">
                            <span
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                Ordem:
                            </span>
                            <button
                                type="button"
                                @click="ordemPerguntas = 'fixa'"
                                class="ed-tipo-btn small"
                                :class="{
                                    'ed-tipo-btn--active ed-tipo--avaliacao':
                                        ordemPerguntas === 'fixa',
                                }"
                            >
                                Fixa
                            </button>
                            <button
                                type="button"
                                @click="ordemPerguntas = 'aleatoria'"
                                class="ed-tipo-btn small"
                                :class="{
                                    'ed-tipo-btn--active ed-tipo--avaliacao':
                                        ordemPerguntas === 'aleatoria',
                                }"
                            >
                                Aleatória
                            </button>
                        </div>
                    </div>
                    <button
                        type="button"
                        @click="addPergunta"
                        class="ed-btn-primary inline-flex items-center gap-1.5 px-3 py-1.5 text-xs"
                    >
                        <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                        <span>Pergunta</span>
                    </button>
                </div>

                <!-- Modo da avaliação -->
                <div class="flex items-center gap-4 flex-wrap">
                    <label
                        class="flex items-center gap-2 text-xs cursor-pointer select-none"
                        style="color: var(--ed-on-surface)"
                    >
                        <input
                            type="checkbox"
                            v-model="ambienteSeguro"
                            class="ed-checkbox"
                        />
                        <span>Ambiente seguro</span>
                        <span style="color: var(--ed-on-surface-variant)">
                            (trava a tela do aluno)
                        </span>
                    </label>
                    <label
                        class="flex items-center gap-2 text-xs cursor-pointer select-none"
                        style="color: var(--ed-on-surface)"
                    >
                        <input
                            type="checkbox"
                            v-model="autoavaliacao"
                            class="ed-checkbox"
                        />
                        <span>Autoavaliação</span>
                        <span style="color: var(--ed-on-surface-variant)">
                            (nota na hora — sem dissertativas)
                        </span>
                    </label>
                </div>

                <div
                    v-if="autoavaliacao"
                    class="ed-warning-banner text-xs font-medium"
                >
                    Em autoavaliação as perguntas dissertativas são bloqueadas —
                    somente múltipla escolha.
                </div>
            </div>

            <!-- Lista de perguntas -->
            <div v-if="perguntas.length === 0" class="ed-empty-box py-10">
                <p class="text-sm font-semibold">
                    Nenhuma pergunta adicionada
                </p>
                <p
                    class="ed-label-sm uppercase mt-1"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Clique em "+ Pergunta" acima para começar
                </p>
            </div>

            <div v-else class="flex flex-col gap-3">
                <div
                    v-for="(p, idx) in perguntas"
                    :key="idx"
                    class="ed-pergunta-card"
                >
                    <div class="flex items-center justify-between gap-2 mb-3">
                        <div class="flex items-center gap-2">
                            <span
                                class="ed-label-sm uppercase tabular-nums"
                                style="color: var(--ed-secondary)"
                            >
                                Pergunta {{ idx + 1 }}
                            </span>
                            <UploadMini
                                v-model="p.id_arquivo"
                                label="Anexar imagem/arquivo à pergunta"
                                :getIdEntidade="getEntidadeId"
                            />
                        </div>
                        <button
                            type="button"
                            @click="perguntas.splice(idx, 1)"
                            class="ed-icon-btn ed-icon-btn--danger w-7 h-7"
                            title="Remover pergunta"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>

                    <div class="flex flex-wrap gap-2 mb-3">
                        <button
                            v-for="t in ['dissertativa', 'multipla_escolha']"
                            :key="t"
                            type="button"
                            @click="p.tipo = t"
                            :disabled="autoavaliacao && t === 'dissertativa'"
                            class="ed-tipo-btn small"
                            :class="[
                                p.tipo === t
                                    ? 'ed-tipo-btn--active ed-tipo--avaliacao'
                                    : '',
                                autoavaliacao && t === 'dissertativa'
                                    ? 'opacity-40 cursor-not-allowed'
                                    : '',
                            ]"
                        >
                            {{
                                t === "dissertativa"
                                    ? "Dissertativa"
                                    : "Múltipla Escolha"
                            }}
                        </button>
                    </div>

                    <textarea
                        v-model="p.enunciado"
                        placeholder="Digite o enunciado da pergunta..."
                        rows="2"
                        class="ed-input resize-none mb-3"
                    />

                    <div class="flex flex-wrap items-center gap-4 mb-2">
                        <div class="flex items-center gap-2">
                            <label
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                Pontos:
                            </label>
                            <input
                                v-model.number="p.pontuacao"
                                type="number"
                                min="0"
                                step="0.5"
                                class="ed-input !w-20 tabular-nums"
                            />
                        </div>
                        <label
                            class="flex items-center gap-1.5 text-xs cursor-pointer"
                            style="color: var(--ed-on-surface)"
                        >
                            <input
                                v-model="p.obrigatoria"
                                type="checkbox"
                                class="ed-checkbox"
                            />
                            <span>Obrigatória</span>
                        </label>
                    </div>

                    <!-- Alternativas -->
                    <div
                        v-if="p.tipo === 'multipla_escolha'"
                        class="ml-3 pl-3 border-l-2 flex flex-col gap-2 mt-3"
                        style="border-color: var(--ed-outline-variant)"
                    >
                        <div
                            v-for="(alt, ai) in p.alternativas"
                            :key="ai"
                            class="flex flex-wrap sm:flex-nowrap items-center gap-2"
                        >
                            <input
                                v-model="alt.texto"
                                type="text"
                                :placeholder="'Alternativa ' + (ai + 1)"
                                class="ed-input flex-1 min-w-[160px]"
                            />
                            <label
                                class="flex items-center gap-1.5 text-xs whitespace-nowrap cursor-pointer"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                <input
                                    type="radio"
                                    :name="'correta_' + idx"
                                    :checked="alt.correta"
                                    @change="marcarCorreta(idx, ai)"
                                    class="ed-checkbox"
                                />
                                <span>Correta</span>
                            </label>
                            <UploadMini
                                v-model="alt.id_arquivo"
                                label="Anexar imagem/arquivo à alternativa"
                                :getIdEntidade="getEntidadeId"
                            />
                            <button
                                type="button"
                                @click="p.alternativas.splice(ai, 1)"
                                class="ed-icon-btn ed-icon-btn--danger w-7 h-7 shrink-0"
                                title="Remover alternativa"
                            >
                                <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                            </button>
                        </div>
                        <button
                            type="button"
                            @click="
                                p.alternativas.push({
                                    texto: '',
                                    correta: false,
                                    id_arquivo: null,
                                })
                            "
                            class="ed-label-sm uppercase self-start mt-1 hover:underline"
                            style="color: var(--ed-secondary)"
                        >
                            + Alternativa
                        </button>
                    </div>
                </div>
            </div>
        </div>

        <!-- Passo 3: Blocos -->
        <div v-else-if="abaAtiva === 'blocos'" class="flex flex-col gap-4">
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-secondary)"
            >
                ASSOCIAR A BLOCOS (OPCIONAL)
            </span>

            <div v-if="blocosDisponiveis.length === 0" class="ed-empty-box py-10">
                <p class="text-sm font-semibold">Nenhum bloco disponível</p>
                <p
                    class="ed-label-sm uppercase mt-1"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Crie blocos na visão "Blocos" do repositório
                </p>
            </div>

            <div v-else class="grid grid-cols-1 gap-2">
                <button
                    v-for="b in blocosDisponiveis"
                    :key="b.id"
                    type="button"
                    @click="toggleBloco(b.id)"
                    class="ed-bloco-select-row"
                    :class="{
                        'ed-bloco-select-row--selected':
                            blocosSelecionados.includes(b.id),
                    }"
                >
                    <span class="shrink-0 flex items-center justify-center">
                        <Icon
                            v-if="blocosSelecionados.includes(b.id)"
                            name="ph:check-square-fill"
                            class="w-4 h-4"
                            style="color: var(--ed-secondary)"
                        />
                        <span
                            v-else
                            class="w-3.5 h-3.5 rounded-[2px] border inline-block"
                            style="border-color: var(--ed-outline)"
                        />
                    </span>
                    <span
                        class="ed-bloco-avatar"
                        :style="
                            b.cor_ident
                                ? {
                                      backgroundColor: `color-mix(in srgb, ${b.cor_ident} 18%, var(--ed-surface-low))`,
                                      borderColor: b.cor_ident,
                                      color: 'var(--ed-on-surface)',
                                  }
                                : undefined
                        "
                    >
                        {{ (b.titulo || "?").charAt(0).toUpperCase() }}
                    </span>
                    <span class="text-sm font-semibold text-left truncate">
                        {{ b.titulo }}
                    </span>
                </button>
            </div>
        </div>

        <template #footer>
            <button
                type="button"
                class="ed-btn-secondary px-4 py-2 text-xs"
                @click="prevStep"
            >
                {{ stepIndex === 0 ? "Cancelar" : "Anterior" }}
            </button>
            <button
                v-if="stepIndex < visibleSteps.length - 1"
                type="button"
                class="ed-btn-primary px-5 py-2 text-xs"
                @click="nextStep"
            >
                Próximo
            </button>
            <button
                v-if="stepIndex === visibleSteps.length - 1"
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-5 py-2 text-xs"
                :disabled="saving || !form.titulo.trim() || !form.tipo"
                @click="handleSave"
            >
                <span v-if="saving" class="ed-spinner !w-3.5 !h-3.5" />
                <span>
                    {{
                        saving
                            ? "Salvando..."
                            : isEdit
                              ? "Atualizar"
                              : "Criar Conteúdo"
                    }}
                </span>
            </button>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-modal-steps {
    display: flex;
    align-items: center;
    gap: 4px;
    border-bottom: 1px solid var(--ed-outline-variant);
    overflow-x: auto;
}

.ed-step-item {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 8px 14px 12px;
    border: none;
    border-bottom: 2px solid transparent;
    background: transparent;
    cursor: pointer;
    transition: all 0.15s ease;
    white-space: nowrap;
}

.ed-step-item.step--active {
    border-bottom-color: var(--ed-secondary);
}

.ed-step-bubble {
    width: 22px;
    height: 22px;
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    font-family: var(--ed-font-mono);
    font-size: 0.6875rem;
    font-weight: 700;
    transition: all 0.15s ease;
}

.ed-step-item.step--done .ed-step-bubble {
    background-color: var(--ed-success);
    color: var(--ed-surface);
}

.ed-step-item.step--active .ed-step-bubble {
    background-color: var(--ed-secondary);
    color: #ffffff;
}

.ed-step-item.step--future .ed-step-bubble {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
    border: 1px solid var(--ed-outline-variant);
}

.ed-step-label {
    color: var(--ed-on-surface-variant);
}

.step--active .ed-step-label {
    color: var(--ed-secondary);
}

.step--done .ed-step-label {
    color: var(--ed-success);
}

.ed-input {
    width: 100%;
    padding: 9px 12px !important;
    border-radius: 4px !important;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-size: 0.8125rem;
    outline: none;
    transition: border-color 0.15s ease;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
}

.ed-checkbox {
    accent-color: var(--ed-secondary);
    cursor: pointer;
}

.ed-tipo-btn {
    padding: 7px 14px;
    border-radius: 4px;
    font-family: var(--ed-font-mono);
    font-size: 0.75rem;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition: all 0.15s ease;
}

.ed-tipo-btn.small {
    padding: 4px 10px;
    font-size: 0.6875rem;
}

.ed-tipo-btn:hover:not(:disabled) {
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-tipo--material.ed-tipo-btn--active {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-color: var(--ed-secondary);
}

.ed-tipo--atividade.ed-tipo-btn--active {
    background-color: var(--ed-warning-container);
    color: var(--ed-warning);
    border-color: var(--ed-warning);
}

.ed-tipo--avaliacao.ed-tipo-btn--active {
    background-color: var(--ed-success-container);
    color: var(--ed-success);
    border-color: var(--ed-success);
}

.ed-perguntas-config {
    display: flex;
    flex-direction: column;
    gap: 10px;
    padding: 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-warning-banner {
    padding: 8px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-warning);
    background-color: var(--ed-warning-container);
    color: var(--ed-warning);
}

.ed-pergunta-card {
    padding: 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
}

.ed-empty-box {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 2rem 1.5rem;
    border-radius: 4px;
    border: 1px dashed var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    text-align: center;
}

.ed-bloco-select-row {
    display: flex;
    align-items: center;
    gap: 10px;
    width: 100%;
    padding: 10px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: border-color 0.15s ease, background-color 0.15s ease;
}

.ed-bloco-select-row:hover {
    background-color: var(--ed-surface-container);
    border-color: var(--ed-secondary);
}

.ed-bloco-select-row--selected {
    background-color: var(--ed-secondary-container);
    border-color: var(--ed-secondary);
}

.ed-bloco-avatar {
    width: 28px;
    height: 28px;
    border-radius: 4px;
    flex-shrink: 0;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-secondary);
    font-family: var(--ed-font-display);
    font-size: 0.75rem;
    font-weight: 800;
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-icon-btn--danger:hover {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
}
</style>
