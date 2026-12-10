<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from "vue";
import { useDiarioClasse } from "~/composables/diario_classe/useDiarioClasse";

definePageMeta({ layout: false });

const diario = useDiarioClasse();
const { showToast } = useToast();

const abasGestao = [
    { key: "diario", label: "Diário" },
    { key: "justificativas", label: "Justificativas" },
    { key: "atestados", label: "Atestados" },
];
const abaAtiva = ref("diario");
const periodoAtivo = ref("1");
const observacaoInput = ref<HTMLTextAreaElement | null>(null);
const relatorioAberto = ref(false);
const relatorioAluno = ref<any | null>(null);
let buscaTimer: ReturnType<typeof setTimeout> | null = null;

const observacaoModal = ref<{
    open: boolean;
    item: any | null;
    periodo: any | null;
    status: "J" | "A" | null;
    isEdit: boolean;
    text: string;
    aplicarDemais: boolean;
    saving: boolean;
}>({
    open: false,
    item: null,
    periodo: null,
    status: null,
    isEdit: false,
    text: "",
    aplicarDemais: false,
    saving: false,
});

function selecionarAba(key: string) {
    if (!abasGestao.some((aba) => aba.key === key)) return;
    abaAtiva.value = key;
    if (key === "diario" && !diario.initialized.value) {
        void diario.init();
    }
}

const statusButtons = [
    { value: "P", short: "P", label: "PRES.", title: "Presente", tone: "success" },
    { value: "F", short: "F", label: "FALTA", title: "Faltou", tone: "danger" },
    { value: "J", short: "J", label: "JUST.", title: "Justificado", tone: "warning" },
    { value: "A", short: "A", label: "ABONO", title: "Abonado", tone: "warning" },
] as const;

const periodoTabs = computed(() => {
    const qtd = diario.quantidadePeriodos.value;
    if (qtd <= 1) return [];
    const tabs = Array.from({ length: qtd }, (_, index) => ({
        key: String(index + 1),
        label: `P${index + 1}`,
    }));
    tabs.push({ key: "all", label: "TODOS" });
    return tabs;
});

const exibindoTodosPeriodos = computed(
    () => diario.quantidadePeriodos.value > 1 && periodoAtivo.value === "all",
);

const cicloSelecionadoLabel = computed(() => {
    const fromPauta = diario.pauta.value?.ciclo?.descricao;
    if (fromPauta) return fromPauta;
    const found = diario.cicloOptions.value.find((o) => o.value === diario.cicloId.value);
    return found?.label || "Selecione um ciclo";
});

function periodoLabel(periodo: number) {
    return `P${periodo}`;
}

function statusKey(item: any, periodo: any) {
    return `${item.id_matricula}:${periodo.periodo}`;
}

function periodosVisiveis(item: any) {
    const lista = Array.isArray(item?.periodos) ? item.periodos : [];
    if (diario.quantidadePeriodos.value <= 1 || periodoAtivo.value === "all") {
        return lista;
    }
    const alvo = Number(periodoAtivo.value);
    const filtrado = lista.filter((p: any) => Number(p.periodo) === alvo);
    return filtrado.length ? filtrado : lista;
}

const observacaoModalTitle = computed(() => {
    const isAbono = observacaoModal.value.status === "A";
    if (observacaoModal.value.isEdit) {
        return isAbono ? "Editar abono" : "Editar justificativa";
    }
    return isAbono ? "Registrar abono" : "Registrar justificativa";
});

const observacaoModalEyebrow = computed(() => {
    const periodo = observacaoModal.value.periodo?.periodo;
    return `DIÁRIO DE CLASSE · ${periodoLabel(Number(periodo || 0))}`;
});

const observacaoModalSubtitle = computed(() => {
    const nome = observacaoModal.value.item?.nome_estudante || "Aluno";
    return `${nome} · ${diario.formatDataBr(diario.dataAula.value)}`;
});

const observacaoModalConfirmLabel = computed(() => {
    if (observacaoModal.value.isEdit) return "Salvar observação";
    return observacaoModal.value.status === "A"
        ? "Confirmar abono"
        : "Confirmar justificativa";
});

function abrirObservacao(item: any, periodo: any, status: "J" | "A", isEdit = false) {
    observacaoModal.value = {
        open: true,
        item,
        periodo,
        status,
        isEdit,
        text: periodo.observacao || "",
        aplicarDemais: false,
        saving: false,
    };
    void nextTick(() => observacaoInput.value?.focus());
}

function fecharObservacao() {
    if (observacaoModal.value.saving) return;
    observacaoModal.value.open = false;
}

function selecionarStatus(item: any, periodo: any, status: string) {
    if (item.status_matricula !== "ativa") return;
    if (diario.savingKey.value === statusKey(item, periodo)) return;

    if (status === "J" || status === "A") {
        const isEdit = periodo.status === status && Boolean(periodo.observacao);
        abrirObservacao(item, periodo, status, isEdit);
        return;
    }

    if (periodo.status === status) return;
    void diario.salvarStatus(item, periodo, status);
}

async function abrirRelatorioAluno(item: any) {
    relatorioAluno.value = item;
    relatorioAberto.value = true;
    await diario.carregarRelatorio(item.id_matricula);
}

async function confirmarObservacao() {
    const state = observacaoModal.value;
    const observacao = state.text.trim();
    if (!state.item || !state.periodo || !state.status || !observacao) return;

    state.saving = true;
    const periodosAlvo = state.aplicarDemais
        ? state.item.periodos
        : [state.periodo];

    for (const periodo of periodosAlvo) {
        const salvo = await diario.salvarStatus(
            state.item,
            periodo,
            state.status,
            observacao,
            { notify: false },
        );
        if (!salvo) {
            state.saving = false;
            return;
        }
    }

    state.saving = false;
    state.open = false;
    showToast(
        state.status === "A"
            ? "Abono salvo com sucesso."
            : "Justificativa salva com sucesso.",
        { type: "success", duration: 1800 },
    );
}

function buscarImediatamente() {
    if (buscaTimer) {
        clearTimeout(buscaTimer);
        buscaTimer = null;
    }
    void diario.carregarPauta();
}

watch(
    () => diario.quantidadePeriodos.value,
    (qtd) => {
        if (qtd <= 1) {
            periodoAtivo.value = "1";
            return;
        }
        if (periodoAtivo.value !== "all" && Number(periodoAtivo.value) > qtd) {
            periodoAtivo.value = "1";
        }
    },
);

watch(
    [diario.cicloId, diario.dataAula, diario.programaId],
    () => {
        if (!diario.initialized.value) return;
        if (!diario.cicloId.value || !/^\d{4}-\d{2}-\d{2}$/.test(diario.dataAula.value)) return;
        void diario.carregarPauta();
    },
);

watch(diario.busca, () => {
    if (!diario.initialized.value) return;
    if (buscaTimer) clearTimeout(buscaTimer);
    buscaTimer = setTimeout(() => {
        void diario.carregarPauta();
    }, 350);
});

onMounted(() => {
    if (abaAtiva.value === "diario") void diario.init();
});

onBeforeUnmount(() => {
    if (buscaTimer) clearTimeout(buscaTimer);
});
</script>

<template>
    <NuxtLayout name="base-02">
        <template #header-tabs>
            <div class="gestao-frequencia-tabs">
                <EdTabs
                    :modelValue="abaAtiva"
                    :options="abasGestao"
                    ariaLabel="Seções da gestão de frequência"
                    @update:modelValue="selecionarAba"
                />
                <EdTabs
                    v-if="abaAtiva === 'diario' && periodoTabs.length > 0"
                    v-model="periodoAtivo"
                    :options="periodoTabs"
                    ariaLabel="Selecionar período da aula"
                />
            </div>
        </template>

        <template #default>
            <div
                v-if="abaAtiva !== 'diario'"
                class="frequencia-placeholder ed-card"
            >
                <EdStatusPill label="EM PREPARAÇÃO" variant="neutral" />
                <h1 class="frequencia-placeholder-title">
                    {{ abaAtiva === "justificativas" ? "Justificativas" : "Atestados" }}
                </h1>
                <p class="frequencia-placeholder-text">
                    Esta área será disponibilizada na próxima etapa da Gestão de Frequência.
                </p>
            </div>

            <section v-else class="diario-workspace">
                <!-- Barra de Filtros Fixa -->
                <div class="ed-filter-box shrink-0">
                    <!-- Campos de Filtro -->
                    <div class="diario-filter-fields">
                        <label class="diario-field diario-field--ciclo">
                            <span class="ed-label-sm uppercase">Ciclo</span>
                            <EdDropdown
                                v-model="diario.cicloId.value"
                                :options="diario.cicloOptions.value"
                                placeholder="SELECIONE O CICLO"
                                ariaLabel="Ciclo do diário"
                                :disabled="diario.loadingCatalogos.value"
                            />
                        </label>

                        <label class="diario-field diario-field--date">
                            <span class="ed-label-sm uppercase">Data da aula</span>
                            <input
                                v-model="diario.dataAula.value"
                                class="ed-input diario-date-input tabular-nums"
                                type="date"
                                aria-label="Data da aula"
                            />
                        </label>

                        <label class="diario-field diario-field--program">
                            <span class="ed-label-sm uppercase">Programa</span>
                            <EdDropdown
                                v-model="diario.programaId.value"
                                :options="diario.programaOptions.value"
                                placeholder="TODOS OS PROGRAMAS"
                                ariaLabel="Filtrar por programa"
                                :disabled="diario.loadingCatalogos.value"
                            />
                        </label>
                    </div>

                    <!-- Linha Inferior: Busca + Renovar -->
                    <div class="diario-search-bar">
                        <label class="diario-search-wrap flex-1 min-w-0">
                            <Icon
                                name="ph:magnifying-glass-bold"
                                class="diario-search-icon w-4 h-4"
                            />
                            <input
                                v-model="diario.busca.value"
                                class="diario-search-input"
                                type="search"
                                placeholder="Buscar aluno por nome ou e-mail..."
                                aria-label="Buscar aluno por nome ou e-mail"
                                @keyup.enter="buscarImediatamente"
                            />
                        </label>

                        <button
                            type="button"
                            class="ed-icon-btn shrink-0"
                            aria-label="Recarregar diário"
                            title="Recarregar diário"
                            :disabled="diario.loading.value || diario.loadingCatalogos.value"
                            @click="buscarImediatamente"
                        >
                            <Icon
                                name="ph:arrow-clockwise-bold"
                                class="w-4 h-4"
                                :class="{ 'diario-spinner': diario.loading.value }"
                            />
                        </button>
                    </div>
                </div>

                <!-- Faixa de Contexto Compacta (sempre visível) -->
                <div
                    v-if="diario.pauta.value && diario.temAula.value"
                    class="diario-context-bar shrink-0"
                >
                    <div class="diario-context-summary">
                        <span class="ed-label-sm uppercase tabular-nums diario-context-date">
                            {{ diario.formatDataBr(diario.dataAula.value) }}
                        </span>
                        <span class="diario-context-sep" aria-hidden="true">·</span>
                        <span class="diario-context-cycle truncate">
                            {{ cicloSelecionadoLabel }}
                        </span>
                        <span
                            v-if="diario.quantidadePeriodos.value > 1"
                            class="ed-label-sm uppercase diario-context-period"
                        >
                            {{ exibindoTodosPeriodos ? `${diario.quantidadePeriodos.value} PERÍODOS` : `PERÍODO ${periodoAtivo}` }}
                        </span>
                    </div>

                    <span class="ed-label-sm uppercase tabular-nums diario-context-count">
                        {{ diario.itens.value.length }} ALUNO(S)
                    </span>
                </div>

                <!-- Mensagens de Erro / Loading Inicial -->
                <div
                    v-if="diario.error.value"
                    class="diario-message diario-message--error shrink-0"
                    role="alert"
                >
                    <Icon name="ph:warning-circle-bold" class="w-5 h-5 shrink-0" />
                    <span>{{ diario.error.value }}</span>
                </div>

                <!-- Área Rolável da Pauta -->
                <div class="diario-list-scroll ed-scrollbar">
                    <div
                        v-if="diario.loadingCatalogos.value || (diario.loading.value && !diario.pauta.value)"
                        class="diario-loading-stack"
                    >
                        <div v-for="i in 5" :key="i" class="diario-student-card">
                            <div class="flex items-center gap-3">
                                <div class="ed-skeleton w-11 h-11 rounded-full shrink-0" />
                                <div class="flex flex-col gap-2 flex-1 min-w-0">
                                    <div class="ed-skeleton h-4 w-44 max-w-full" />
                                    <div class="ed-skeleton h-3 w-32 max-w-full" />
                                </div>
                                <div class="hidden sm:block ed-skeleton h-10 w-56 shrink-0" />
                            </div>
                        </div>
                    </div>

                    <div
                        v-else-if="diario.pauta.value && !diario.temAula.value"
                        class="ed-empty-state"
                    >
                        <EdStatusPill label="SEM AULA" variant="warning" />
                        <h2 class="diario-empty-title mt-3">Não há aula para esta data</h2>
                        <p class="diario-empty-text">
                            O calendário não possui uma aula não cancelada para o ciclo e a data informados.
                        </p>
                    </div>

                    <template v-else-if="diario.pauta.value && diario.temAula.value">
                        <div v-if="diario.itens.value.length" class="diario-student-list">
                            <article
                                v-for="item in diario.itens.value"
                                :key="item.id_matricula"
                                class="diario-student-card"
                            >
                                <div
                                    class="diario-student-layout"
                                    :class="{ 'diario-student-layout--multi': exibindoTodosPeriodos }"
                                >
                                    <!-- Identidade do Aluno -->
                                    <div class="diario-student-identity">
                                        <div class="diario-student-avatar">
                                            <img
                                                v-if="diario.fotos.value[item.id_matricula]"
                                                :src="diario.fotos.value[item.id_matricula]"
                                                :alt="`Foto de ${item.nome_estudante || 'aluno'}`"
                                                class="w-full h-full object-cover"
                                            />
                                            <span v-else>{{ diario.getInitial(item.nome_estudante) }}</span>
                                        </div>

                                        <div class="diario-student-copy">
                                            <div class="flex items-center gap-2 min-w-0">
                                                <h2 class="diario-student-name">
                                                    {{ item.nome_estudante || "Aluno sem nome" }}
                                                </h2>
                                                <EdStatusPill
                                                    v-if="item.status_matricula && item.status_matricula !== 'ativa'"
                                                    :label="item.status_matricula"
                                                    variant="warning"
                                                />
                                            </div>
                                            <p class="diario-student-email">
                                                {{ item.email_estudante || "—" }}
                                            </p>
                                            <p v-if="item.programa" class="diario-student-program ed-label-sm uppercase">
                                                {{ item.programa }}
                                            </p>
                                        </div>
                                    </div>

                                    <!-- Controles de Período (1 clique: P | F | J | A) -->
                                    <div class="diario-student-controls">
                                        <div
                                            class="diario-periods-wrap"
                                            :class="{ 'diario-periods-wrap--multi': exibindoTodosPeriodos }"
                                        >
                                            <div
                                                v-for="periodo in periodosVisiveis(item)"
                                                :key="periodo.periodo"
                                                class="diario-period-block"
                                            >
                                                <div
                                                    v-if="exibindoTodosPeriodos"
                                                    class="diario-period-head"
                                                >
                                                    <span class="ed-label-sm uppercase">
                                                        {{ periodoLabel(periodo.periodo) }}
                                                    </span>
                                                    <span
                                                        v-if="!periodo.status"
                                                        class="ed-label-sm uppercase diario-awaiting-tag"
                                                    >
                                                        AGUARDANDO
                                                    </span>
                                                </div>

                                                <div class="diario-period-controls">
                                                    <button
                                                        v-if="periodo.status === 'J' || periodo.status === 'A'"
                                                        type="button"
                                                        class="diario-note-btn"
                                                        :title="periodo.observacao || 'Ver ou editar observação'"
                                                        :aria-label="`Ver ou editar observação de ${item.nome_estudante} (${periodoLabel(periodo.periodo)})`"
                                                        @click="abrirObservacao(item, periodo, periodo.status, true)"
                                                    >
                                                        <Icon name="ph:note-pencil-bold" class="w-4 h-4" />
                                                    </button>
                                                    <div v-else class="diario-note-spacer" aria-hidden="true" />

                                                    <div
                                                        role="group"
                                                        :aria-label="`Frequência de ${item.nome_estudante} — ${periodoLabel(periodo.periodo)}`"
                                                        class="diario-segmented"
                                                        :class="{
                                                            'diario-segmented--saving':
                                                                diario.savingKey.value === statusKey(item, periodo),
                                                        }"
                                                    >
                                                        <button
                                                            v-for="opt in statusButtons"
                                                            :key="opt.value"
                                                            type="button"
                                                            class="diario-seg-btn"
                                                            :class="[
                                                                periodo.status === opt.value
                                                                    ? `diario-seg-btn--active-${opt.tone}`
                                                                    : '',
                                                            ]"
                                                            :aria-pressed="periodo.status === opt.value"
                                                            :title="opt.title"
                                                            :disabled="
                                                                diario.savingKey.value === statusKey(item, periodo) ||
                                                                item.status_matricula !== 'ativa'
                                                            "
                                                            @click="selecionarStatus(item, periodo, opt.value)"
                                                        >
                                                            <span class="diario-seg-short">{{ opt.short }}</span>
                                                            <span class="diario-seg-label">{{ opt.label }}</span>
                                                        </button>
                                                    </div>
                                                </div>
                                            </div>
                                        </div>

                                        <button
                                            type="button"
                                            class="diario-report-btn"
                                            :aria-label="`Visualizar relatório de faltas de ${item.nome_estudante || 'aluno'}`"
                                            title="Visualizar relatório de faltas"
                                            @click.stop="abrirRelatorioAluno(item)"
                                        >
                                            <Icon name="ph:chart-line-up-bold" class="w-4 h-4" />
                                        </button>
                                    </div>
                                </div>
                            </article>
                        </div>

                        <div v-else class="ed-empty-state">
                            <EdStatusPill label="SEM MATRÍCULAS" variant="neutral" />
                            <h2 class="diario-empty-title mt-3">Nenhum aluno encontrado</h2>
                            <p class="diario-empty-text">
                                Nenhuma matrícula corresponde aos filtros informados.
                            </p>
                        </div>
                    </template>

                    <div v-else class="ed-empty-state">
                        <EdStatusPill label="AGUARDANDO CONSULTA" variant="neutral" />
                        <h2 class="diario-empty-title mt-3">Selecione um ciclo e uma data</h2>
                        <p class="diario-empty-text">
                            O diário será exibido automaticamente quando houver uma aula cadastrada para a data.
                        </p>
                    </div>
                </div>

                <!-- Modal Obrigatório de Observação (Justificativa / Abono) -->
                <EdModal
                    v-model="observacaoModal.open"
                    :eyebrow="observacaoModalEyebrow"
                    :title="observacaoModalTitle"
                    :subtitle="observacaoModalSubtitle"
                    size="sm"
                    @close="fecharObservacao"
                >
                    <label class="diario-observacao-field">
                        <span class="ed-label-sm uppercase">Observação *</span>
                        <textarea
                            ref="observacaoInput"
                            v-model="observacaoModal.text"
                            class="ed-input ed-textarea"
                            rows="4"
                            autofocus
                            :placeholder="observacaoModal.status === 'A'
                                ? 'Informe o motivo do abono...'
                                : 'Informe o motivo da justificativa / atestado...'"
                        />
                    </label>

                    <label
                        v-if="diario.quantidadePeriodos.value > 1"
                        class="diario-apply-periods mt-3"
                    >
                        <input
                            v-model="observacaoModal.aplicarDemais"
                            type="checkbox"
                        />
                        <span>Aplicar também aos demais períodos deste aluno nesta data</span>
                    </label>

                    <template #footer>
                        <button
                            type="button"
                            class="ed-btn-secondary px-4 py-2.5"
                            :disabled="observacaoModal.saving"
                            @click="fecharObservacao"
                        >
                            Cancelar
                        </button>
                        <button
                            type="button"
                            class="ed-btn-primary px-4 py-2.5"
                            :disabled="observacaoModal.saving || !observacaoModal.text.trim()"
                            @click="confirmarObservacao"
                        >
                            {{ observacaoModal.saving ? "Salvando..." : observacaoModalConfirmLabel }}
                        </button>
                    </template>
                </EdModal>

                <DiarioClasseDiarioAlunoRelatorioModal
                    v-model="relatorioAberto"
                    :report="diario.relatorio.value"
                    :student="relatorioAluno"
                    :loading="diario.relatorioLoading.value"
                    :error="diario.relatorioError.value"
                    :format-date="diario.formatDataBr"
                />
            </section>
        </template>

        <template #sidebar>
            <DiarioClasseDashboardSidebar
                v-if="abaAtiva === 'diario'"
                :diario="diario"
                :periodoSelecionado="periodoAtivo"
            />
            <div v-else class="ed-aside-box frequencia-placeholder-aside p-6">
                <EdStatusPill label="EM PREPARAÇÃO" variant="neutral" />
                <p class="frequencia-placeholder-aside-text">
                    Os indicadores desta aba serão definidos junto com o fluxo correspondente.
                </p>
            </div>
        </template>
    </NuxtLayout>
</template>

<style scoped>
.gestao-frequencia-tabs {
    display: flex;
    align-items: center;
    gap: 12px;
    min-width: 0;
}

.frequencia-placeholder {
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    justify-content: center;
    min-height: 280px;
    padding: 28px;
    border-color: var(--ed-outline-variant);
    background: var(--ed-card-bg);
}

.frequencia-placeholder-title {
    margin-top: 14px;
    color: var(--ed-on-surface);
    font-family: var(--ed-font-display);
    font-size: 24px;
    font-weight: 700;
}

.frequencia-placeholder-text {
    max-width: 520px;
    margin-top: 6px;
    color: var(--ed-on-surface-variant);
    font-size: 14px;
}

.frequencia-placeholder-aside {
    display: flex;
    flex-direction: column;
    gap: 12px;
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background: var(--ed-card-bg);
}

.frequencia-placeholder-aside-text {
    color: var(--ed-on-surface-variant);
    font-size: 13px;
    line-height: 18px;
}

.diario-workspace {
    display: flex;
    flex-direction: column;
    flex: 1 1 0%;
    min-width: 0;
    min-height: 0;
    gap: 12px;
}

@media (min-width: 640px) {
    .diario-workspace {
        gap: 16px;
    }
}

/* ── Filter Box Editorial ──────────────────────────────── */
.ed-filter-box {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    overflow: visible;
}

.diario-search-wrap {
    position: relative;
    display: flex;
    align-items: center;
}

.diario-search-icon {
    position: absolute;
    left: 10px;
    color: var(--ed-outline);
    pointer-events: none;
}

.diario-search-input {
    width: 100%;
    height: 36px;
    padding: 0 10px 0 34px !important;
    border-radius: 4px !important;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-body);
    font-size: 14px;
    outline: none;
}

.diario-search-input:focus {
    border-color: var(--ed-secondary) !important;
}

.diario-search-input::placeholder {
    color: var(--ed-outline) !important;
}

.diario-filter-fields {
    display: grid;
    grid-template-columns: 1fr;
    gap: 10px;
    padding: 12px;
}

@media (min-width: 768px) {
    .diario-filter-fields {
        grid-template-columns: minmax(0, 5fr) minmax(150px, 3fr) minmax(0, 4fr);
        gap: 12px;
        padding: 12px 14px;
    }
}

.diario-field {
    display: flex;
    flex-direction: column;
    gap: 5px;
    min-width: 0;
    color: var(--ed-on-surface-variant);
}

.diario-date-input {
    height: 40px;
    padding: 8px 12px !important;
}

.diario-filter-fields :deep(.ed-dropdown-trigger) {
    min-height: 40px;
    padding: 8px 12px;
}

.diario-search-bar {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 10px 12px;
    border-top: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

@media (min-width: 768px) {
    .diario-search-bar {
        padding: 10px 14px;
    }
}

/* ── Context Bar Compacta ──────────────────────────────── */
.diario-context-bar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 10px;
    padding: 8px 12px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
}

.diario-context-summary {
    display: flex;
    align-items: center;
    gap: 6px;
    min-width: 0;
    flex: 1;
    text-align: left;
    background: transparent;
    border: none;
    padding: 0;
    color: var(--ed-on-surface);
}

.diario-context-date {
    color: var(--ed-secondary);
    flex-shrink: 0;
}

.diario-context-sep {
    color: var(--ed-outline);
    flex-shrink: 0;
}

.diario-context-cycle {
    font-size: 13px;
    font-weight: 500;
    color: var(--ed-on-surface);
}

.diario-context-period {
    padding: 2px 6px;
    border-radius: 2px;
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
    flex-shrink: 0;
}

.diario-context-count {
    color: var(--ed-on-surface-variant);
    flex-shrink: 0;
}

/* ── Área Rolável & Lista ──────────────────────────────── */
.diario-list-scroll {
    flex: 1 1 0%;
    min-height: 0;
}

@media (min-width: 1024px) {
    .diario-list-scroll {
        overflow-y: auto;
        padding-right: 4px;
    }
}

.diario-loading-stack,
.diario-student-list {
    display: flex;
    flex-direction: column;
    gap: 10px;
    padding-bottom: 8px;
}

/* ── Card do Aluno Editorial ───────────────────────────── */
.diario-student-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 12px 14px;
    transition: border-color 120ms ease-out;
}

.diario-student-card:hover {
    border-color: var(--ed-on-surface);
}

.diario-student-layout {
    display: flex;
    flex-direction: column;
    gap: 12px;
}

@media (min-width: 768px) {
    .diario-student-layout:not(.diario-student-layout--multi) {
        flex-direction: row;
        align-items: center;
        justify-content: space-between;
        gap: 16px;
    }
}

.diario-student-identity {
    display: flex;
    align-items: center;
    gap: 12px;
    min-width: 0;
    flex: 1;
}

.diario-student-avatar {
    width: 44px;
    height: 44px;
    border-radius: 9999px;
    overflow: hidden;
    flex-shrink: 0;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
    font-family: var(--ed-font-display);
    font-weight: 700;
    font-size: 16px;
    display: flex;
    align-items: center;
    justify-content: center;
}

.diario-student-copy {
    display: flex;
    flex-direction: column;
    gap: 2px;
    min-width: 0;
    flex: 1;
}

.diario-student-name {
    font-family: var(--ed-font-body);
    font-size: 15px;
    line-height: 20px;
    font-weight: 600;
    color: var(--ed-on-surface);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.diario-student-controls {
    display: flex;
    align-items: center;
    gap: 8px;
    min-width: 0;
    flex: 0 0 auto;
}

.diario-report-btn {
    width: 40px;
    height: 40px;
    display: inline-flex;
    align-items: center;
    justify-content: center;
    flex: 0 0 auto;
    color: var(--ed-secondary);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 2px;
    background: transparent;
    cursor: pointer;
}

.diario-report-btn:hover {
    color: var(--ed-on-surface);
    background: var(--ed-surface-container);
}

@media (max-width: 767px) {
    .diario-student-controls {
        width: 100%;
        align-items: stretch;
    }

    .diario-student-controls .diario-periods-wrap {
        flex: 1 1 auto;
    }

    .diario-report-btn {
        align-self: center;
        width: 40px;
        height: 44px;
    }
}

.diario-student-email {
    font-size: 12px;
    line-height: 16px;
    color: var(--ed-on-surface-variant);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.diario-student-program {
    margin-top: 2px;
    color: var(--ed-secondary);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

/* ── Blocos de Período & Botões Segmentados (1 clique) ─── */
.diario-periods-wrap {
    display: flex;
    flex-direction: column;
    gap: 8px;
    width: 100%;
}

@media (min-width: 768px) {
    .diario-periods-wrap:not(.diario-periods-wrap--multi) {
        width: 308px;
        flex-shrink: 0;
    }
}

.diario-periods-wrap--multi {
    display: grid;
    grid-template-columns: 1fr;
    gap: 10px;
    padding-top: 10px;
    border-top: 1px solid var(--ed-outline-variant);
}

@media (min-width: 1280px) {
    .diario-periods-wrap--multi {
        grid-template-columns: repeat(2, minmax(0, 1fr));
    }
}

.diario-period-block {
    display: flex;
    flex-direction: column;
    gap: 6px;
    min-width: 0;
}

.diario-period-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    color: var(--ed-on-surface-variant);
}

.diario-awaiting-tag {
    color: var(--ed-outline);
    font-size: 10px;
}

.diario-period-controls {
    display: grid;
    grid-template-columns: 44px minmax(0, 1fr);
    grid-template-rows: 44px;
    gap: 6px;
    align-items: stretch;
}

@media (min-width: 768px) {
    .diario-period-controls {
        grid-template-columns: 40px minmax(0, 1fr);
        grid-template-rows: 40px;
    }
}

.diario-note-spacer {
    width: 100%;
    height: 100%;
}

.diario-segmented {
    display: grid;
    grid-template-columns: repeat(4, minmax(0, 1fr));
    box-sizing: border-box;
    height: 100%;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    overflow: hidden;
    background-color: var(--ed-surface-lowest);
}

.diario-segmented--saving {
    opacity: 0.65;
    pointer-events: none;
}

.diario-seg-btn {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 1px;
    height: 100%;
    min-height: 0;
    padding: 0 2px;
    border: none;
    border-right: 1px solid var(--ed-outline-variant);
    background-color: transparent;
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition: background-color 110ms ease-out, color 110ms ease-out;
}

.diario-seg-btn:last-child {
    border-right: none;
}

.diario-seg-btn:hover:not(:disabled) {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
}

.diario-seg-btn:disabled {
    opacity: 0.45;
    cursor: not-allowed;
}

.diario-seg-short {
    font-family: var(--ed-font-mono);
    font-size: 13px;
    line-height: 15px;
    font-weight: 700;
}

.diario-seg-label {
    font-family: var(--ed-font-mono);
    font-size: 9px;
    line-height: 11px;
    letter-spacing: 0.04em;
    opacity: 0.85;
}

.diario-seg-btn--active-success,
.diario-seg-btn--active-success:hover:not(:disabled) {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}

.diario-seg-btn--active-danger,
.diario-seg-btn--active-danger:hover:not(:disabled) {
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.diario-seg-btn--active-warning,
.diario-seg-btn--active-warning:hover:not(:disabled) {
    background-color: #eeb949;
    color: #1b1c1a;
}

.diario-seg-btn--active-warning .diario-seg-label {
    opacity: 0.9;
}

/* ── Botão de Observação Inline (mesma caixa e moldura) ── */
.diario-note-btn {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 0;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    cursor: pointer;
    transition: border-color 110ms ease-out, background-color 110ms ease-out,
        color 110ms ease-out;
}

.diario-note-btn:hover,
.diario-note-btn:focus-visible {
    background-color: #eeb949;
    border-color: var(--ed-outline-variant);
    color: #1b1c1a;
    outline: none;
}

/* ── Mensagens, Empty State & Modal ────────────────────── */
.diario-message {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 12px 14px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    color: var(--ed-on-surface-variant);
    background-color: var(--ed-surface-container);
    font-size: 13px;
}

.diario-message--error {
    color: var(--ed-on-error-container);
    border-color: var(--ed-error);
    background-color: var(--ed-error-container);
}

.ed-empty-state {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 48px 20px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    text-align: center;
}

.diario-empty-title {
    color: var(--ed-on-surface);
    font-size: 16px;
    font-weight: 600;
}

.diario-empty-text {
    margin-top: 4px;
    max-width: 380px;
    font-size: 13px;
    color: var(--ed-on-surface-variant);
}

.diario-observacao-field {
    display: flex;
    flex-direction: column;
    gap: 8px;
}

.diario-apply-periods {
    display: flex;
    align-items: flex-start;
    gap: 9px;
    color: var(--ed-on-surface-variant);
    font-size: 13px;
    line-height: 18px;
}

.diario-apply-periods input {
    width: 16px;
    height: 16px;
    margin-top: 1px;
    accent-color: var(--ed-secondary);
    flex-shrink: 0;
}

.diario-spinner {
    animation: diario-spin 800ms linear infinite;
}

@keyframes diario-spin {
    to {
        transform: rotate(360deg);
    }
}
</style>
