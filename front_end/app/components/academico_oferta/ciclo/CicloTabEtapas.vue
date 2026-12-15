<script setup lang="ts">
import { computed } from "vue";
import type { CicloEtapa } from "~/composables/academico_oferta/useOfertaCiclos";
import { formatDate } from "~/utils/date";

const props = defineProps<{
    savedCicloId: string | null;
    etapas: CicloEtapa[];
    loadingEtapas: boolean;
    etapasError: string | null;
    savingEtapa: boolean;
    togglingEtapaId: string | null;
    editingEtapaId: string | null;
    formEtapa: {
        nome: string;
        descricao: string;
        data_inicio: string;
        data_fim: string;
        ordem: number;
        ativo: boolean;
    };
}>();

defineEmits<{
    saveEtapa: [];
    resetEtapa: [];
    editEtapa: [etapa: CicloEtapa];
    toggleEtapaAtivo: [etapa: CicloEtapa];
    retryFetch: [];
    goToTab: [tab: "geral" | "programacao"];
}>();

const opcoesStatus = [
    { value: "true", label: "ATIVA" },
    { value: "false", label: "INATIVA" },
];

const statusModel = computed({
    get: () => (props.formEtapa.ativo ? "true" : "false"),
    set: (v: string) => {
        props.formEtapa.ativo = v === "true";
    },
});

const datasInvalidas = computed(() => {
    if (!props.formEtapa.data_inicio || !props.formEtapa.data_fim) return false;
    return props.formEtapa.data_inicio > props.formEtapa.data_fim;
});

const ordemInvalida = computed(() => {
    const n = Number(props.formEtapa.ordem);
    return Number.isNaN(n) || n < 0;
});

const canSubmit = computed(() => {
    return (
        props.formEtapa.nome.trim().length > 0 &&
        Boolean(props.formEtapa.data_inicio) &&
        Boolean(props.formEtapa.data_fim) &&
        !datasInvalidas.value &&
        !ordemInvalida.value &&
        !props.savingEtapa
    );
});

const resumoContagem = computed(() => {
    const total = props.etapas.length;
    const ativas = props.etapas.filter((e) => e.ativo).length;
    const inativas = total - ativas;
    if (total === 0) return "0 ETAPAS";
    if (inativas === 0) return `${ativas} ATIVA${ativas > 1 ? "S" : ""}`;
    return `${ativas} ATIVA${ativas !== 1 ? "S" : ""} · ${inativas} INATIVA${inativas !== 1 ? "S" : ""}`;
});
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Estado: ciclo ainda não salvo -->
        <div v-if="!savedCicloId" class="ed-empty-box">
            <Icon
                name="ph:flag-banner-bold"
                class="w-8 h-8 mb-2.5"
                style="color: var(--ed-outline)"
            />
            <p class="text-sm font-semibold">Salve o ciclo primeiro</p>
            <p
                class="text-xs mt-1.5 max-w-md leading-relaxed"
                style="color: var(--ed-on-surface-variant)"
            >
                Etapas são janelas opcionais dentro do ciclo (como 1º Bimestre ou
                2º Bimestre) e são distintas dos períodos de aula. Conclua o
                cadastro e grave o ciclo para gerenciar etapas.
            </p>
            <div class="flex flex-wrap items-center justify-center gap-2 mt-4">
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2 text-xs inline-flex items-center gap-1.5"
                    @click="$emit('goToTab', 'geral')"
                >
                    <Icon name="ph:arrow-left-bold" class="w-3.5 h-3.5" />
                    <span>Dados Iniciais</span>
                </button>
                <button
                    type="button"
                    class="ed-btn-primary px-4 py-2 text-xs inline-flex items-center gap-1.5"
                    @click="$emit('goToTab', 'programacao')"
                >
                    <Icon name="ph:calendar-check-bold" class="w-3.5 h-3.5" />
                    <span>Ir para Programação</span>
                </button>
            </div>
        </div>

        <!-- Ciclo salvo: gestão independente de etapas -->
        <div v-else class="flex flex-col gap-5 min-w-0">
            <!-- Nota de independência e conceito -->
            <div class="ed-info-strip">
                <Icon
                    name="ph:info-bold"
                    class="w-4 h-4 shrink-0 mt-0.5"
                    style="color: var(--ed-secondary)"
                />
                <p
                    class="text-xs leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Etapas são janelas opcionais do ciclo (ex.: bimestres ou
                    fases avaliativas), diferentes dos períodos de aula. Cada
                    etapa é gravada de forma independente do botão de calendário
                    no rodapé.
                </p>
            </div>

            <!-- 01 / Formulário de Etapa -->
            <section class="ed-subpanel">
                <div class="flex items-center justify-between gap-2 flex-wrap">
                    <div class="flex items-center gap-2">
                        <span class="ed-step-num ed-label-sm tabular-nums">01</span>
                        <h4
                            class="ed-label-md uppercase"
                            style="color: var(--ed-on-surface)"
                        >
                            {{ editingEtapaId ? "EDITAR ETAPA" : "NOVA ETAPA DO CICLO" }}
                        </h4>
                    </div>
                    <span
                        v-if="editingEtapaId"
                        class="ed-badge ed-badge--accent ed-label-sm uppercase"
                    >
                        EM EDIÇÃO
                    </span>
                </div>

                <div class="grid grid-cols-1 sm:grid-cols-12 gap-3.5">
                    <label class="ed-field-group sm:col-span-9">
                        <span class="ed-field-label ed-label-sm uppercase">
                            NOME DA ETAPA *
                        </span>
                        <input
                            v-model="formEtapa.nome"
                            type="text"
                            placeholder="Ex: 1º Bimestre, Etapa 1..."
                            class="ed-input"
                        />
                    </label>

                    <label class="ed-field-group sm:col-span-3">
                        <span class="ed-field-label ed-label-sm uppercase">
                            ORDEM
                        </span>
                        <input
                            v-model.number="formEtapa.ordem"
                            type="number"
                            min="0"
                            step="1"
                            class="ed-input tabular-nums text-center"
                        />
                    </label>
                </div>

                <div
                    class="grid grid-cols-1 gap-3.5"
                    :class="editingEtapaId ? 'sm:grid-cols-3' : 'sm:grid-cols-2'"
                >
                    <label class="ed-field-group">
                        <span class="ed-field-label ed-label-sm uppercase">
                            DATA DE INÍCIO *
                        </span>
                        <input
                            v-model="formEtapa.data_inicio"
                            type="date"
                            class="ed-input tabular-nums"
                        />
                    </label>

                    <label class="ed-field-group">
                        <span class="ed-field-label ed-label-sm uppercase">
                            DATA DE FIM *
                        </span>
                        <input
                            v-model="formEtapa.data_fim"
                            type="date"
                            class="ed-input tabular-nums"
                        />
                    </label>

                    <div v-if="editingEtapaId" class="ed-field-group">
                        <span class="ed-field-label ed-label-sm uppercase">
                            STATUS
                        </span>
                        <EdDropdown
                            v-model="statusModel"
                            :options="opcoesStatus"
                            aria-label="Status da etapa"
                            variant="outlined"
                        />
                    </div>
                </div>

                <div
                    v-if="datasInvalidas"
                    class="ed-error-banner text-xs font-medium flex items-center gap-2"
                >
                    <Icon name="ph:warning-circle-bold" class="w-4 h-4 shrink-0" />
                    <span>A data de início não pode ser posterior à data de fim.</span>
                </div>

                <div
                    v-else-if="ordemInvalida"
                    class="ed-error-banner text-xs font-medium flex items-center gap-2"
                >
                    <Icon name="ph:warning-circle-bold" class="w-4 h-4 shrink-0" />
                    <span>A ordem deve ser um número inteiro maior ou igual a zero.</span>
                </div>

                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DESCRIÇÃO (OPCIONAL)
                    </span>
                    <textarea
                        v-model="formEtapa.descricao"
                        rows="2"
                        placeholder="Objetivo ou observações sobre esta etapa..."
                        class="ed-input ed-textarea ed-etapa-textarea"
                    />
                </label>

                <div class="flex flex-wrap items-center justify-end gap-2 pt-1">
                    <button
                        v-if="editingEtapaId"
                        type="button"
                        class="ed-btn-secondary px-4 py-2 text-xs sm:text-sm"
                        :disabled="savingEtapa"
                        @click="$emit('resetEtapa')"
                    >
                        Cancelar edição
                    </button>
                    <button
                        type="button"
                        class="ed-btn-primary px-4 py-2 text-xs sm:text-sm inline-flex items-center gap-2"
                        :disabled="!canSubmit"
                        @click="$emit('saveEtapa')"
                    >
                        <span v-if="savingEtapa" class="ed-btn-spinner" />
                        <Icon
                            v-else
                            :name="editingEtapaId ? 'ph:check-bold' : 'ph:plus-bold'"
                            class="w-3.5 h-3.5"
                        />
                        <span>
                            {{
                                savingEtapa
                                    ? "Salvando..."
                                    : editingEtapaId
                                      ? "Atualizar Etapa"
                                      : "Adicionar Etapa"
                            }}
                        </span>
                    </button>
                </div>
            </section>

            <!-- 02 / Lista de Etapas -->
            <section class="flex flex-col gap-3 min-w-0">
                <div class="flex items-center justify-between gap-2 flex-wrap">
                    <div class="flex items-center gap-2">
                        <span
                            class="ed-step-num ed-step-num--muted ed-label-sm tabular-nums"
                        >
                            02
                        </span>
                        <h4
                            class="ed-label-md uppercase"
                            style="color: var(--ed-on-surface)"
                        >
                            ETAPAS CADASTRADAS
                        </h4>
                    </div>

                    <div class="flex items-center gap-2">
                        <span
                            class="ed-count-badge ed-label-sm uppercase tabular-nums"
                        >
                            {{ resumoContagem }}
                        </span>
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Recarregar etapas"
                            aria-label="Recarregar etapas"
                            :disabled="loadingEtapas"
                            @click="$emit('retryFetch')"
                        >
                            <Icon
                                name="ph:arrows-clockwise-bold"
                                class="w-3.5 h-3.5"
                                :class="{ 'animate-spin': loadingEtapas }"
                            />
                        </button>
                    </div>
                </div>

                <!-- Erro ao carregar -->
                <div
                    v-if="etapasError"
                    class="ed-error-banner flex flex-col sm:flex-row sm:items-center justify-between gap-3"
                >
                    <div class="flex items-start gap-2 min-w-0">
                        <Icon
                            name="ph:warning-circle-bold"
                            class="w-4 h-4 shrink-0 mt-0.5"
                        />
                        <div class="min-w-0">
                            <p class="text-xs font-semibold">
                                Não foi possível carregar as etapas
                            </p>
                            <p class="text-xs opacity-90 break-words mt-0.5">
                                {{ etapasError }}
                            </p>
                        </div>
                    </div>
                    <button
                        type="button"
                        class="ed-btn-secondary px-3 py-1.5 text-xs shrink-0 self-start sm:self-center"
                        @click="$emit('retryFetch')"
                    >
                        Tentar novamente
                    </button>
                </div>

                <!-- Loading -->
                <div
                    v-else-if="loadingEtapas"
                    class="py-8 flex flex-col items-center justify-center gap-2.5"
                >
                    <div class="ed-spinner" />
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Carregando etapas...
                    </span>
                </div>

                <!-- Empty -->
                <div
                    v-else-if="etapas.length === 0"
                    class="ed-empty-box ed-empty-box--sm"
                >
                    <p
                        class="text-xs font-medium"
                        style="color: var(--ed-on-surface)"
                    >
                        Nenhuma etapa cadastrada para este ciclo.
                    </p>
                    <p
                        class="text-xs mt-1"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        As etapas são opcionais — adicione acima se desejar dividir
                        o ciclo em fases.
                    </p>
                </div>

                <!-- Lista -->
                <div v-else class="flex flex-col gap-2">
                    <article
                        v-for="etapa in etapas"
                        :key="etapa.id"
                        class="ed-etapa-row"
                        :class="{
                            'ed-etapa-row--inactive': !etapa.ativo,
                            'ed-etapa-row--editing': editingEtapaId === etapa.id,
                        }"
                    >
                        <div class="flex flex-col gap-1.5 min-w-0 flex-1">
                            <div class="flex items-center gap-2 flex-wrap">
                                <span
                                    class="ed-ordem-pill ed-label-sm tabular-nums"
                                >
                                    #{{ etapa.ordem }}
                                </span>
                                <h5 class="text-sm font-semibold truncate">
                                    {{ etapa.nome }}
                                </h5>
                                <EdStatusPill
                                    :label="etapa.ativo ? 'ATIVA' : 'INATIVA'"
                                    :variant="etapa.ativo ? 'success' : 'neutral'"
                                    :dot="etapa.ativo"
                                />
                            </div>

                            <div
                                class="flex items-center gap-1.5 ed-label-sm tabular-nums"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                <Icon
                                    name="ph:calendar-blank-bold"
                                    class="w-3.5 h-3.5 shrink-0"
                                />
                                <span>{{ formatDate(etapa.data_inicio) }}</span>
                                <Icon
                                    name="ph:arrow-right-bold"
                                    class="w-3 h-3 shrink-0"
                                    style="color: var(--ed-outline)"
                                />
                                <span>{{ formatDate(etapa.data_fim) }}</span>
                            </div>

                            <p
                                v-if="etapa.descricao"
                                class="text-xs leading-snug break-words"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ etapa.descricao }}
                            </p>
                        </div>

                        <div class="flex items-center gap-1.5 shrink-0">
                            <button
                                type="button"
                                class="ed-mini-btn"
                                title="Editar etapa"
                                aria-label="Editar etapa"
                                :disabled="togglingEtapaId === etapa.id"
                                @click="$emit('editEtapa', etapa)"
                            >
                                <Icon
                                    name="ph:pencil-simple-bold"
                                    class="w-3.5 h-3.5"
                                />
                            </button>

                            <button
                                type="button"
                                class="ed-mini-btn"
                                :class="
                                    etapa.ativo
                                        ? 'ed-mini-btn--danger'
                                        : 'ed-mini-btn--success'
                                "
                                :title="
                                    etapa.ativo
                                        ? 'Desativar etapa'
                                        : 'Reativar etapa'
                                "
                                :aria-label="
                                    etapa.ativo
                                        ? 'Desativar etapa'
                                        : 'Reativar etapa'
                                "
                                :disabled="togglingEtapaId === etapa.id"
                                @click="$emit('toggleEtapaAtivo', etapa)"
                            >
                                <span
                                    v-if="togglingEtapaId === etapa.id"
                                    class="ed-btn-spinner"
                                />
                                <Icon
                                    v-else
                                    :name="
                                        etapa.ativo
                                            ? 'ph:prohibit-bold'
                                            : 'ph:arrow-counter-clockwise-bold'
                                    "
                                    class="w-3.5 h-3.5"
                                />
                            </button>
                        </div>
                    </article>
                </div>
            </section>
        </div>
    </div>
</template>

<style scoped>
.ed-info-strip {
    display: flex;
    align-items: flex-start;
    gap: 10px;
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-step-num {
    width: 26px;
    height: 26px;
    border-radius: 2px;
    flex-shrink: 0;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border: 1px solid var(--ed-outline-variant);
    display: inline-flex;
    align-items: center;
    justify-content: center;
}

.ed-step-num--muted {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
}

.ed-subpanel {
    display: flex;
    flex-direction: column;
    gap: 14px;
    padding: 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-field-group {
    display: flex;
    flex-direction: column;
    gap: 6px;
    min-width: 0;
}

.ed-field-label {
    color: var(--ed-on-surface-variant);
}

.ed-etapa-textarea {
    min-height: 72px;
}

.ed-badge {
    padding: 3px 8px;
    border-radius: 2px;
    white-space: nowrap;
}

.ed-badge--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-count-badge {
    padding: 3px 8px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    white-space: nowrap;
}

.ed-empty-box {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 40px 24px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    text-align: center;
}

.ed-empty-box--sm {
    padding: 24px 16px;
}

.ed-error-banner {
    padding: 12px 14px;
    border-radius: 4px;
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    border: 1px solid var(--ed-error);
}

.ed-etapa-row {
    display: flex;
    align-items: flex-start;
    justify-content: space-between;
    gap: 12px;
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    border-left: 3px solid var(--ed-secondary);
    background-color: var(--ed-card-bg);
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-etapa-row:hover {
    border-color: var(--ed-border-strong);
    border-left-color: var(--ed-secondary);
}

.ed-etapa-row--inactive {
    border-left-color: var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    opacity: 0.78;
}

.ed-etapa-row--inactive:hover {
    border-left-color: var(--ed-outline);
}

.ed-etapa-row--editing {
    border-color: var(--ed-secondary);
    border-left-color: var(--ed-secondary);
    background-color: var(--ed-surface-low);
}

.ed-ordem-pill {
    padding: 2px 6px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    white-space: nowrap;
}

.ed-mini-btn {
    width: 30px;
    height: 30px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface-variant);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    transition:
        border-color 100ms ease-out,
        color 100ms ease-out,
        background-color 100ms ease-out;
}

.ed-mini-btn:disabled {
    opacity: 0.5;
    cursor: not-allowed;
}

.ed-mini-btn:hover:not(:disabled) {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-mini-btn--danger:hover:not(:disabled) {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
}

.ed-mini-btn--success:hover:not(:disabled) {
    border-color: var(--ed-success);
    color: var(--ed-success);
    background-color: var(--ed-success-container);
}

.ed-btn-spinner {
    width: 13px;
    height: 13px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edEtapaSpin 0.8s linear infinite;
}

@keyframes edEtapaSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
