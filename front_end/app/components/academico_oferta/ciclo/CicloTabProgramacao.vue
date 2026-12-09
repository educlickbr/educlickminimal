<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
    diasSemana: any[];
    formSemana: { dia_sem: number | null; hora_ini: string; hora_fim: string };
    DOW_OPTIONS: { val: number; label: string }[];
    diasExtras: any[];
    formExtra: {
        data: string;
        hora_ini: string;
        hora_fim: string;
        observacoes: string;
    };
    simulacaoData: any;
    loadingSimulacao: boolean;
    dataIni: string;
    formatCarga: (minutos: any) => string;
    formatDateShort: (dateStr: string) => string;
    getDowLabel: (val: number) => string;
    getAulaNumber: (dia: any, index: number | string) => number;
}>();

defineEmits<{
    addDiaSemana: [];
    removeDiaSemana: [index: number];
    simularCalendario: [];
    addDiaExtra: [];
    removeDiaExtra: [index: number];
}>();

const opcoesDow = computed(() => [
    { value: "", label: "SELECIONE O DIA" },
    ...props.DOW_OPTIONS.map((d) => ({
        value: String(d.val),
        label: d.label,
    })),
]);

const diaSemModel = computed({
    get: () =>
        props.formSemana.dia_sem === null
            ? ""
            : String(props.formSemana.dia_sem),
    set: (v: string) => {
        props.formSemana.dia_sem = v === "" ? null : Number(v);
    },
});

const encontrosCount = computed(
    () =>
        props.simulacaoData?.dias_gerados?.filter((d: any) =>
            ["regular", "extra"].includes(d.tipo),
        ).length || 0,
);
</script>

<template>
    <div class="flex flex-col gap-6 min-w-0">
        <!-- ① Grade Semanal -->
        <section class="flex flex-col gap-3">
            <div class="flex items-start justify-between gap-3 flex-wrap">
                <div class="flex items-start gap-2.5">
                    <span class="ed-step-num ed-label-sm tabular-nums">01</span>
                    <div>
                        <h4
                            class="ed-label-md uppercase"
                            style="color: var(--ed-on-surface)"
                        >
                            GRADE SEMANAL REGULAR
                        </h4>
                        <p
                            class="text-xs mt-0.5"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Defina os dias e horários fixos de aula
                        </p>
                    </div>
                </div>
                <span
                    v-if="diasSemana.length > 0"
                    class="ed-badge ed-badge--accent ed-label-sm uppercase tabular-nums"
                >
                    {{ diasSemana.length }} DIA{{
                        diasSemana.length > 1 ? "S" : ""
                    }}
                </span>
            </div>

            <div class="ed-subpanel">
                <div
                    class="grid grid-cols-1 sm:grid-cols-12 gap-3 items-end"
                >
                    <div class="ed-field-group sm:col-span-5">
                        <span class="ed-field-label ed-label-sm uppercase">
                            DIA DA SEMANA
                        </span>
                        <EdDropdown
                            v-model="diaSemModel"
                            :options="opcoesDow"
                            aria-label="Dia da semana"
                            variant="outlined"
                        />
                    </div>

                    <label class="ed-field-group sm:col-span-2">
                        <span class="ed-field-label ed-label-sm uppercase">
                            INÍCIO
                        </span>
                        <input
                            v-model="formSemana.hora_ini"
                            type="time"
                            class="ed-input tabular-nums"
                        />
                    </label>

                    <label class="ed-field-group sm:col-span-2">
                        <span class="ed-field-label ed-label-sm uppercase">
                            FIM
                        </span>
                        <input
                            v-model="formSemana.hora_fim"
                            type="time"
                            class="ed-input tabular-nums"
                        />
                    </label>

                    <div class="sm:col-span-3 flex justify-end sm:justify-stretch">
                        <button
                            type="button"
                            class="ed-btn-primary w-full px-4 py-2.5 inline-flex items-center justify-center gap-1.5"
                            @click="$emit('addDiaSemana')"
                        >
                            <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                            <span>Adicionar</span>
                        </button>
                    </div>
                </div>

                <!-- Chips de dias -->
                <div
                    v-if="diasSemana.length > 0"
                    class="flex flex-wrap gap-2 pt-3 border-t"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div
                        v-for="(d, idx) in diasSemana"
                        :key="idx"
                        class="ed-chip ed-chip--accent"
                    >
                        <span class="ed-label-sm uppercase font-semibold">
                            {{ getDowLabel(d.dia_sem).substring(0, 3) }}
                        </span>
                        <span
                            class="ed-label-sm tabular-nums"
                            style="color: var(--ed-on-surface)"
                        >
                            {{ d.hora_ini }} – {{ d.hora_fim }}
                        </span>
                        <button
                            type="button"
                            class="ed-chip-remove"
                            aria-label="Remover dia"
                            @click="$emit('removeDiaSemana', idx)"
                        >
                            <Icon name="ph:x-bold" class="w-3 h-3" />
                        </button>
                    </div>
                </div>
            </div>
        </section>

        <!-- ② Verificação de Carga -->
        <section class="flex flex-col gap-3">
            <div class="flex items-start justify-between gap-3 flex-wrap">
                <div class="flex items-start gap-2.5">
                    <span class="ed-step-num ed-label-sm tabular-nums">02</span>
                    <div>
                        <h4
                            class="ed-label-md uppercase"
                            style="color: var(--ed-on-surface)"
                        >
                            VERIFICAÇÃO DE CARGA HORÁRIA
                        </h4>
                        <p
                            class="text-xs mt-0.5"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            O calendário só pode ser gravado se o saldo for zero
                        </p>
                    </div>
                </div>

                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2 inline-flex items-center gap-2 shrink-0"
                    :disabled="loadingSimulacao || diasSemana.length === 0"
                    @click="$emit('simularCalendario')"
                >
                    <Icon
                        name="ph:arrows-clockwise-bold"
                        class="w-3.5 h-3.5"
                        :class="{ 'animate-spin': loadingSimulacao }"
                    />
                    <span>
                        {{
                            loadingSimulacao
                                ? "Calculando..."
                                : "Simular Cronograma"
                        }}
                    </span>
                </button>
            </div>

            <!-- Resultados -->
            <div
                v-if="simulacaoData?.success"
                class="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3"
            >
                <div class="ed-sim-stat">
                    <span class="ed-field-label ed-label-sm uppercase">
                        ENCONTROS
                    </span>
                    <span class="ed-font-headline text-2xl tabular-nums">
                        {{ encontrosCount }}
                    </span>
                </div>

                <div class="ed-sim-stat">
                    <span class="ed-field-label ed-label-sm uppercase">
                        INÍCIO
                    </span>
                    <span class="ed-label-md tabular-nums">
                        {{ formatDateShort(dataIni) }}
                    </span>
                </div>

                <div class="ed-sim-stat">
                    <span class="ed-field-label ed-label-sm uppercase">
                        FIM PREVISTO
                    </span>
                    <span class="ed-label-md tabular-nums">
                        {{ formatDateShort(simulacaoData.data_fim) }}
                    </span>
                </div>

                <div
                    class="ed-sim-status col-span-2 sm:col-span-3 lg:col-span-2"
                    :class="
                        simulacaoData.saldo_minutos === 0
                            ? 'ed-sim-status--ok'
                            : 'ed-sim-status--warning'
                    "
                >
                    <Icon
                        :name="
                            simulacaoData.saldo_minutos === 0
                                ? 'ph:check-circle-bold'
                                : 'ph:warning-circle-bold'
                        "
                        class="w-5 h-5 shrink-0"
                    />
                    <div class="min-w-0">
                        <span class="ed-label-sm uppercase block opacity-80">
                            STATUS DA CARGA
                        </span>
                        <span class="text-sm font-semibold tabular-nums">
                            {{
                                simulacaoData.saldo_minutos === 0
                                    ? "Grade Completa"
                                    : simulacaoData.saldo_minutos > 0
                                      ? `Falta ${formatCarga(simulacaoData.saldo_minutos)}`
                                      : `Excede ${formatCarga(Math.abs(simulacaoData.saldo_minutos))}`
                            }}
                        </span>
                    </div>
                </div>
            </div>

            <div
                v-if="simulacaoData && !simulacaoData.success"
                class="ed-error-banner text-xs font-medium"
            >
                Erro: {{ simulacaoData.message }}
            </div>
        </section>

        <!-- ③ Dias Extras -->
        <section v-if="simulacaoData" class="flex flex-col gap-3">
            <div class="flex items-start justify-between gap-3 flex-wrap">
                <div class="flex items-start gap-2.5">
                    <span
                        class="ed-step-num ed-step-num--warning ed-label-sm tabular-nums"
                    >
                        03
                    </span>
                    <div>
                        <h4
                            class="ed-label-md uppercase"
                            style="color: var(--ed-on-surface)"
                        >
                            AJUSTES DE REPOSIÇÃO / INCLUSÕES EXTRAS
                        </h4>
                        <p
                            class="text-xs mt-0.5"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Adicione datas avulsas para fechar a carga horária
                        </p>
                    </div>
                </div>
                <span
                    v-if="diasExtras.length > 0"
                    class="ed-badge ed-badge--warning ed-label-sm uppercase tabular-nums"
                >
                    {{ diasExtras.length }} INCLUS{{
                        diasExtras.length > 1 ? "ÕES" : "ÃO"
                    }}
                </span>
            </div>

            <div class="ed-subpanel">
                <div
                    class="grid grid-cols-1 sm:grid-cols-12 gap-3 items-end"
                >
                    <label class="ed-field-group sm:col-span-3">
                        <span class="ed-field-label ed-label-sm uppercase">
                            DATA
                        </span>
                        <input
                            v-model="formExtra.data"
                            type="date"
                            class="ed-input tabular-nums"
                        />
                    </label>

                    <label class="ed-field-group sm:col-span-2">
                        <span class="ed-field-label ed-label-sm uppercase">
                            INÍCIO
                        </span>
                        <input
                            v-model="formExtra.hora_ini"
                            type="time"
                            class="ed-input tabular-nums"
                        />
                    </label>

                    <label class="ed-field-group sm:col-span-2">
                        <span class="ed-field-label ed-label-sm uppercase">
                            FIM
                        </span>
                        <input
                            v-model="formExtra.hora_fim"
                            type="time"
                            class="ed-input tabular-nums"
                        />
                    </label>

                    <label class="ed-field-group sm:col-span-3">
                        <span class="ed-field-label ed-label-sm uppercase">
                            MOTIVO
                        </span>
                        <input
                            v-model="formExtra.observacoes"
                            type="text"
                            placeholder="Ex: Reposição feriado"
                            class="ed-input"
                        />
                    </label>

                    <div class="sm:col-span-2 flex justify-end sm:justify-stretch">
                        <button
                            type="button"
                            class="ed-btn-primary w-full px-3 py-2.5 inline-flex items-center justify-center gap-1.5"
                            @click="$emit('addDiaExtra')"
                        >
                            <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                            <span>Incluir</span>
                        </button>
                    </div>
                </div>

                <div
                    v-if="diasExtras.length > 0"
                    class="flex flex-wrap gap-2 pt-3 border-t"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div
                        v-for="(d, idx) in diasExtras"
                        :key="idx"
                        class="ed-chip ed-chip--warning"
                    >
                        <span class="ed-label-sm uppercase font-semibold tabular-nums">
                            {{ formatDateShort(d.data) }}
                        </span>
                        <span
                            class="ed-label-sm tabular-nums"
                            style="color: var(--ed-on-surface)"
                        >
                            {{ d.hora_ini }} – {{ d.hora_fim }}
                        </span>
                        <button
                            type="button"
                            class="ed-chip-remove"
                            aria-label="Remover dia extra"
                            @click="$emit('removeDiaExtra', idx)"
                        >
                            <Icon name="ph:x-bold" class="w-3 h-3" />
                        </button>
                    </div>
                </div>
            </div>
        </section>

        <!-- ④ Cronograma Detalhado -->
        <section v-if="simulacaoData?.success" class="flex flex-col gap-3">
            <div class="flex items-start gap-2.5">
                <span class="ed-step-num ed-step-num--muted ed-label-sm tabular-nums">
                    04
                </span>
                <div>
                    <h4
                        class="ed-label-md uppercase"
                        style="color: var(--ed-on-surface)"
                    >
                        CRONOGRAMA DETALHADO GERADO
                    </h4>
                    <p
                        class="text-xs mt-0.5"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Visualização de todos os encontros e suspensões
                    </p>
                </div>
            </div>

            <div class="ed-schedule ed-scrollbar">
                <div
                    v-for="(dia, i) in simulacaoData.dias_gerados || []"
                    :key="i"
                    class="ed-schedule-row"
                    :class="`ed-schedule-row--${dia.tipo}`"
                >
                    <div class="ed-sch-num ed-label-sm tabular-nums">
                        <span v-if="['regular', 'extra'].includes(dia.tipo)">
                            #{{ getAulaNumber(dia, i) }}
                        </span>
                    </div>

                    <div class="ed-sch-date">
                        <span class="text-xs font-semibold tabular-nums block">
                            {{ formatDateShort(dia.data) }}
                        </span>
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant); font-size: 10px"
                        >
                            {{
                                getDowLabel(
                                    new Date(dia.data + "T12:00:00").getUTCDay(),
                                ).substring(0, 3)
                            }}
                        </span>
                    </div>

                    <span
                        class="ed-badge ed-label-sm uppercase shrink-0"
                        :class="`ed-sch-type--${dia.tipo}`"
                    >
                        {{ dia.tipo }}
                    </span>

                    <span
                        class="flex-1 min-w-0 text-xs truncate"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ dia.observacao }}
                    </span>

                    <div class="shrink-0 text-right">
                        <template v-if="dia.hora_ini && dia.hora_fim">
                            <span class="text-xs font-semibold tabular-nums block">
                                {{ dia.hora_ini }} – {{ dia.hora_fim }}
                            </span>
                            <span
                                class="ed-label-sm tabular-nums"
                                style="color: var(--ed-on-surface-variant); font-size: 10px"
                            >
                                {{ formatCarga(dia.duracao_minutos) }}
                            </span>
                        </template>
                        <span
                            v-else
                            class="text-xs italic"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Suspenso
                        </span>
                    </div>
                </div>
            </div>
        </section>
    </div>
</template>

<style scoped>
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

.ed-step-num--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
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
}

.ed-field-label {
    color: var(--ed-on-surface-variant);
}

.ed-input {
    width: 100%;
    padding: 9px 10px;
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

.ed-badge {
    padding: 3px 8px;
    border-radius: 2px;
    white-space: nowrap;
}

.ed-badge--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-badge--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.ed-chip {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    padding: 5px 10px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
}

.ed-chip--accent {
    color: var(--ed-secondary);
}

.ed-chip--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.ed-chip-remove {
    background: none;
    border: none;
    padding: 2px;
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    display: inline-flex;
    align-items: center;
    justify-content: center;
}

.ed-chip-remove:hover {
    color: var(--ed-error);
}

.ed-sim-stat {
    display: flex;
    flex-direction: column;
    justify-content: center;
    align-items: center;
    gap: 4px;
    padding: 14px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    text-align: center;
}

.ed-sim-status {
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 14px 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
}

.ed-sim-status--ok {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
    border-color: var(--ed-success);
}

.ed-sim-status--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border-color: var(--ed-warning);
}

.ed-error-banner {
    padding: 12px 14px;
    border-radius: 4px;
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    border: 1px solid var(--ed-error);
}

.ed-schedule {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    max-height: 320px;
    overflow-y: auto;
}

.ed-schedule-row {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    gap: 10px;
    padding: 10px 14px;
    border-left: 3px solid transparent;
    transition: background-color 100ms ease-out;
}

@media (min-width: 640px) {
    .ed-schedule-row {
        flex-wrap: nowrap;
    }
}

.ed-schedule-row:not(:last-child) {
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-schedule-row:hover {
    background-color: var(--ed-surface-low);
}

.ed-schedule-row--regular {
    border-left-color: var(--ed-secondary);
}

.ed-schedule-row--extra {
    border-left-color: var(--ed-warning);
}

.ed-schedule-row--feriado {
    border-left-color: var(--ed-error);
    background-color: var(--ed-error-container);
}

.ed-schedule-row--evento {
    border-left-color: var(--ed-warning);
    background-color: var(--ed-warning-container);
}

.ed-sch-num {
    width: 30px;
    flex-shrink: 0;
    color: var(--ed-on-surface-variant);
}

.ed-sch-date {
    width: 72px;
    flex-shrink: 0;
}

.ed-sch-type--regular {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-sch-type--extra {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.ed-sch-type--feriado {
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    border: 1px solid var(--ed-error);
}

.ed-sch-type--evento {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border: 1px solid var(--ed-warning);
}
</style>
