<script setup lang="ts">
import { computed, watch } from "vue";
import {
    useCalendarioSalaReserva,
    type CalendarioSalaReservaEmit,
    type CalendarioSalaReservaProps,
} from "~/composables/calendario-salas/useCalendarioSalaReserva";

const props = defineProps<{
    modelValue: boolean;
    slotData: any;
    day: Date;
    existingReserva?: any;
    allHorarios: any[];
    allReservas: any[];
    idEntidade: string;
}>();

const emit = defineEmits<{
    (e: "update:modelValue", value: boolean): void;
    (e: "refresh"): void;
}>();

const {
    isLoading,
    isSaving,
    mode,
    tipo,
    eventoModo,
    selectedEventoId,
    eventoNome,
    eventosDisponiveis,
    selectedAulaId,
    aulasDisponiveis,
    isLoadingAulas,
    observacoes,
    scope,
    compatAula,
    compatLabel,
    isPeriodoDisabled,
    isDiaDisabled,
    save,
    showConfirmDelete,
    deleteScope,
    handleDeleteClick,
    handleDeleteScopeClick,
    grupoSlotsCount,
    canPeriodo,
    canDia,
    confirmRemove,
    close,
    dayFormatted,
} = useCalendarioSalaReserva(
    props as CalendarioSalaReservaProps,
    emit as CalendarioSalaReservaEmit,
);

const tipoOptions = [
    { key: "evento", label: "Evento" },
    { key: "aula", label: "Aula" },
];

const eventoModoOptions = [
    { key: "existente", label: "Evento existente" },
    { key: "rapido", label: "Criar rápido" },
];

const selectedEventoIdModel = computed({
    get: () => selectedEventoId.value || "",
    set: (val: string) => {
        selectedEventoId.value = val || null;
    },
});

const eventosDropdownOptions = computed(() =>
    eventosDisponiveis.value.map((e: any) => ({
        value: String(e.id),
        label: e.nome_evento || "Evento",
    })),
);

function compatPillVariant(aula: any): "success" | "warning" | "danger" {
    const status = compatAula(aula);
    if (status === "ok") return "success";
    if (status === "partial") return "warning";
    return "danger";
}

function handleModalClose() {
    showConfirmDelete.value = false;
    close();
}

watch(
    () => props.modelValue,
    (open) => {
        if (!open) {
            showConfirmDelete.value = false;
        }
    },
);
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        :title="
            mode === 'create'
                ? 'Nova Reserva'
                : showConfirmDelete
                  ? 'Excluir Reserva'
                  : 'Editar Reserva'
        "
        eyebrow="CALENDÁRIO DE SALAS • RESERVA"
        :eyebrowTone="showConfirmDelete ? 'error' : 'secondary'"
        :subtitle="`${slotData?.sala_nome || 'Sala'} — ${dayFormatted}`"
        size="md"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="emit('update:modelValue', $event)"
        @close="handleModalClose"
    >
        <!-- Painel de Edição (criação ou edição) -->
        <div v-show="!showConfirmDelete" class="flex flex-col gap-5">
            <!-- 01 / Tipo de Reserva -->
            <section class="flex flex-col gap-3">
                <div class="ed-section-head">
                    <h3 class="ed-label-md uppercase">01 / TIPO DE RESERVA</h3>
                </div>

                <EdTabs
                    :modelValue="tipo"
                    :options="tipoOptions"
                    compact
                    ariaLabel="Tipo de reserva"
                    @update:modelValue="tipo = $event as 'aula' | 'evento'"
                />
            </section>

            <!-- 02 / EVENTO -->
            <section v-if="tipo === 'evento'" class="flex flex-col gap-3">
                <div class="ed-section-head">
                    <h3 class="ed-label-md uppercase">02 / EVENTO</h3>
                </div>

                <EdTabs
                    :modelValue="eventoModo"
                    :options="eventoModoOptions"
                    compact
                    ariaLabel="Modo de seleção de evento"
                    @update:modelValue="
                        eventoModo = $event as 'existente' | 'rapido'
                    "
                />

                <div v-if="eventoModo === 'existente'" class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        SELECIONAR EVENTO *
                    </span>

                    <div
                        v-if="isLoading"
                        class="flex items-center gap-2 py-2.5 text-xs"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        <div class="ed-spinner-sm" />
                        <span>Carregando eventos...</span>
                    </div>

                    <EdDropdown
                        v-else
                        v-model="selectedEventoIdModel"
                        :options="eventosDropdownOptions"
                        placeholder="Selecione um evento..."
                        ariaLabel="Selecionar evento"
                        variant="outlined"
                    />

                    <p
                        v-if="!isLoading && eventosDisponiveis.length === 0"
                        class="text-xs mt-1"
                        style="color: var(--ed-outline)"
                    >
                        Nenhum evento nesta data.
                    </p>
                </div>

                <label v-else class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        NOME DO EVENTO *
                    </span>
                    <input
                        v-model="eventoNome"
                        type="text"
                        required
                        placeholder="Ex: Palestra, Reunião..."
                        class="ed-input"
                    />
                </label>
            </section>

            <!-- 02 / AULA -->
            <section v-else class="flex flex-col gap-3">
                <div class="ed-section-head">
                    <h3 class="ed-label-md uppercase">
                        02 / AULAS DE {{ dayFormatted }}
                    </h3>
                </div>

                <div
                    v-if="isLoadingAulas"
                    class="flex items-center gap-2 py-4 text-xs"
                    style="color: var(--ed-on-surface-variant)"
                >
                    <div class="ed-spinner-sm" />
                    <span>Carregando aulas...</span>
                </div>

                <p
                    v-else-if="aulasDisponiveis.length === 0"
                    class="text-xs py-2"
                    style="color: var(--ed-outline)"
                >
                    Nenhuma aula disponível nesta data.
                </p>

                <div
                    v-else
                    class="flex flex-col gap-2 max-h-52 overflow-y-auto ed-scrollbar pr-0.5"
                >
                    <label
                        v-for="aula in aulasDisponiveis"
                        :key="aula.id"
                        class="ed-radio-card"
                        :class="{
                            'ed-radio-card--selected': selectedAulaId === aula.id,
                        }"
                    >
                        <input
                            v-model="selectedAulaId"
                            type="radio"
                            :value="aula.id"
                            class="ed-radio mt-1 shrink-0"
                        />
                        <div class="flex-1 min-w-0 flex flex-col gap-1">
                            <div class="flex items-center justify-between gap-2">
                                <span
                                    class="text-sm font-semibold truncate"
                                    style="color: var(--ed-on-surface)"
                                >
                                    {{ aula.observacao || "Aula" }}
                                </span>
                                <EdStatusPill
                                    :label="compatLabel(compatAula(aula))"
                                    :variant="compatPillVariant(aula)"
                                    :dot="false"
                                />
                            </div>
                            <div
                                class="flex items-center gap-2 text-xs flex-wrap"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                <span class="ed-label-sm tabular-nums">
                                    {{ aula.hora_ini?.substring(0, 5) }} —
                                    {{ aula.hora_fim?.substring(0, 5) }}
                                </span>
                                <span v-if="aula.programa_nome">•</span>
                                <span
                                    v-if="aula.programa_nome"
                                    class="truncate"
                                >
                                    {{ aula.programa_nome }}
                                </span>
                            </div>
                            <div
                                v-if="aula.docente_nome"
                                class="text-xs"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                Prof: {{ aula.docente_nome }}
                            </div>
                        </div>
                    </label>
                </div>
            </section>

            <!-- 03 / Observações -->
            <section class="flex flex-col gap-3">
                <div class="ed-section-head">
                    <h3 class="ed-label-md uppercase">03 / DETALHES</h3>
                </div>

                <label class="ed-field-group">
                    <span
                        class="ed-field-label ed-label-sm uppercase flex items-center gap-2"
                    >
                        <span>OBSERVAÇÕES</span>
                        <span class="ed-opt-tag">OPCIONAL</span>
                    </span>
                    <textarea
                        v-model="observacoes"
                        rows="2"
                        placeholder="Observações..."
                        class="ed-input ed-textarea"
                    />
                </label>
            </section>

            <!-- 04 / Escopo (só na criação) -->
            <section v-if="mode === 'create'" class="flex flex-col gap-3">
                <div class="ed-section-head">
                    <h3 class="ed-label-md uppercase">04 / ESCOPO DA RESERVA</h3>
                </div>

                <div class="flex flex-col gap-2">
                    <label
                        class="ed-radio-card"
                        :class="{
                            'ed-radio-card--selected': scope === 'horario',
                        }"
                    >
                        <input
                            v-model="scope"
                            type="radio"
                            value="horario"
                            class="ed-radio mt-0.5 shrink-0"
                        />
                        <div class="flex flex-col gap-0.5 min-w-0">
                            <span class="text-sm font-semibold">
                                Apenas este horário
                            </span>
                            <span
                                class="ed-label-sm tabular-nums"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ slotData?.horario_total }}
                            </span>
                        </div>
                    </label>

                    <label
                        class="ed-radio-card"
                        :class="{
                            'ed-radio-card--selected': scope === 'periodo',
                            'ed-radio-card--disabled': isPeriodoDisabled,
                        }"
                    >
                        <input
                            v-model="scope"
                            type="radio"
                            value="periodo"
                            class="ed-radio mt-0.5 shrink-0"
                            :disabled="isPeriodoDisabled"
                        />
                        <div class="flex flex-col gap-0.5 min-w-0">
                            <span class="text-sm font-semibold">
                                Período inteiro
                            </span>
                            <span
                                class="text-xs"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ slotData?.turno_nome }} nesta sala
                                <template v-if="isPeriodoDisabled">
                                    · há conflito neste período
                                </template>
                            </span>
                        </div>
                    </label>

                    <label
                        class="ed-radio-card"
                        :class="{
                            'ed-radio-card--selected': scope === 'dia',
                            'ed-radio-card--disabled': isDiaDisabled,
                        }"
                    >
                        <input
                            v-model="scope"
                            type="radio"
                            value="dia"
                            class="ed-radio mt-0.5 shrink-0"
                            :disabled="isDiaDisabled"
                        />
                        <div class="flex flex-col gap-0.5 min-w-0">
                            <span class="text-sm font-semibold">
                                Dia inteiro
                            </span>
                            <span
                                class="text-xs"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                Todos horários desta sala
                                <template v-if="isDiaDisabled">
                                    · há conflito neste dia
                                </template>
                            </span>
                        </div>
                    </label>
                </div>
            </section>

            <!-- Botão Excluir (modo edição) -->
            <div v-if="mode === 'edit' && existingReserva" class="pt-1">
                <button
                    type="button"
                    class="ed-delete-trigger ed-label-sm uppercase w-full inline-flex items-center justify-center gap-2"
                    @click="handleDeleteClick"
                >
                    <Icon name="ph:trash-bold" class="w-4 h-4" />
                    <span>Excluir esta reserva</span>
                </button>
            </div>
        </div>

        <!-- Painel de Exclusão (com escopo) -->
        <div
            v-show="showConfirmDelete"
            class="flex flex-col items-center justify-center gap-5 py-3"
        >
            <div class="ed-delete-icon">
                <Icon name="ph:trash-bold" class="w-6 h-6" />
            </div>

            <div class="text-center flex flex-col gap-1">
                <p class="text-base font-semibold">
                    Excluir {{ grupoSlotsCount }} reserva(s)?
                </p>
                <p
                    class="text-xs"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{
                        deleteScope === "horario"
                            ? "Exclui apenas este horário"
                            : deleteScope === "periodo"
                              ? "Exclui todos horários do " + slotData?.turno_nome
                              : "Exclui todos horários do dia"
                    }}
                </p>
            </div>

            <div class="ed-del-scope-box w-full">
                <button
                    v-for="opt in [
                        { id: 'horario', label: '1 horário', enabled: true },
                        { id: 'periodo', label: 'Período', enabled: canPeriodo },
                        { id: 'dia', label: 'Dia inteiro', enabled: canDia },
                    ]"
                    :key="opt.id"
                    type="button"
                    class="ed-del-scope-btn ed-label-sm uppercase"
                    :class="{
                        'ed-del-scope-btn--active': deleteScope === opt.id,
                        'ed-del-scope-btn--disabled': !opt.enabled,
                    }"
                    :disabled="!opt.enabled"
                    @click="
                        handleDeleteScopeClick(
                            opt.id as 'horario' | 'periodo' | 'dia',
                            opt.enabled,
                        )
                    "
                >
                    {{ opt.label }}
                </button>
            </div>
        </div>

        <template #footer>
            <div class="flex items-center justify-end gap-2.5 w-full">
                <template v-if="!showConfirmDelete">
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        :disabled="isSaving"
                        @click="handleModalClose"
                    >
                        Cancelar
                    </button>
                    <button
                        type="button"
                        class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                        :disabled="isSaving"
                        @click="save"
                    >
                        <span v-if="isSaving" class="ed-btn-spinner" />
                        <span>{{ isSaving ? "Salvando..." : "Salvar" }}</span>
                    </button>
                </template>
                <template v-else>
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        :disabled="isSaving"
                        @click="showConfirmDelete = false"
                    >
                        Voltar
                    </button>
                    <button
                        type="button"
                        class="ed-btn-danger px-5 py-2 inline-flex items-center gap-2"
                        :disabled="isSaving"
                        @click="confirmRemove"
                    >
                        <span v-if="isSaving" class="ed-btn-spinner" />
                        <span>
                            {{
                                isSaving
                                    ? "Excluindo..."
                                    : "Confirmar Exclusão"
                            }}
                        </span>
                    </button>
                </template>
            </div>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-section-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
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
    font-size: 9px;
    line-height: 14px;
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

.ed-radio-card {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-radio-card:hover:not(.ed-radio-card--disabled) {
    border-color: var(--ed-on-surface);
    background-color: var(--ed-surface-low);
}

.ed-radio-card--selected {
    border-color: var(--ed-border-strong);
    background-color: var(--ed-secondary-container);
}

.ed-radio-card--disabled {
    opacity: 0.45;
    cursor: not-allowed;
}

.ed-radio {
    width: 16px;
    height: 16px;
    accent-color: var(--ed-secondary);
}

.ed-delete-trigger {
    padding: 10px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    cursor: pointer;
    transition: opacity 100ms ease-out;
}

.ed-delete-trigger:hover {
    opacity: 0.9;
}

.ed-delete-icon {
    width: 48px;
    height: 48px;
    border-radius: 4px;
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-del-scope-box {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    gap: 4px;
    padding: 4px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-del-scope-btn {
    padding: 8px 10px;
    border-radius: 2px;
    border: 1px solid transparent;
    background: transparent;
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    text-align: center;
    transition: background-color 100ms ease-out, color 100ms ease-out,
        border-color 100ms ease-out;
}

.ed-del-scope-btn:hover:not(:disabled):not(.ed-del-scope-btn--active) {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
}

.ed-del-scope-btn--active {
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    border-color: var(--ed-error);
}

.ed-del-scope-btn--disabled {
    opacity: 0.35;
    cursor: not-allowed;
}

.ed-spinner-sm {
    width: 16px;
    height: 16px;
    border-radius: 9999px;
    border: 2px solid var(--ed-outline-variant);
    border-top-color: var(--ed-secondary);
    animation: edResSpin 0.8s linear infinite;
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edResSpin 0.8s linear infinite;
}

@keyframes edResSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
