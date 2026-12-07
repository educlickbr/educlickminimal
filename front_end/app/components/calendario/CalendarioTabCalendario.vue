<script setup lang="ts">
import { computed, ref } from "vue";

const props = defineProps<{ ctx: any; idEntidade?: any }>();
const emit = defineEmits<{
    (e: "mutated"): void;
}>();

const confirmLoading = ref(false);

const viewModeOptions = [
    { key: "mensal", label: "MENSAL" },
    { key: "semanal", label: "SEMANAL" },
];

const programasSelectOptions = computed(() =>
    (props.ctx.programas.value || []).map((p: any) => ({
        value: String(p.id),
        label: p.ano_semestre
            ? `${p.descricao} (${p.ano_semestre})`
            : String(p.descricao || ""),
    })),
);

function handleProgramaSelect(val: string) {
    props.ctx.selectedProgramaId.value = val || null;
    props.ctx.onProgramaChange();
}

function hasFeriado(dateStr: string): boolean {
    return (props.ctx.eventsMap.value[dateStr] || []).some(
        (e: any) => e._tipo === "feriado",
    );
}

function isDropTarget(dateStr: string): boolean {
    return (
        props.ctx.dragTargetDate.value === dateStr &&
        Boolean(props.ctx.draggingItem.value)
    );
}

async function handleDrop(dateStr: string) {
    const dragging = props.ctx.draggingItem.value;
    const willMutate = Boolean(
        dragging && dragging.data !== dateStr && !hasFeriado(dateStr),
    );
    await props.ctx.onDrop(dateStr);
    if (willMutate) {
        emit("mutated");
    }
}

async function handleAulaSaved() {
    await props.ctx.fetchCalendarEvents();
    emit("mutated");
}

async function handleConfirmAction() {
    confirmLoading.value = true;
    try {
        await props.ctx.confirmConfig.value.onConfirm?.();
        props.ctx.showConfirm.value = false;
        emit("mutated");
    } finally {
        confirmLoading.value = false;
    }
}

function popoverHorizontalClass(colIdx: number): string {
    if (colIdx === 0) return "left-0";
    if (colIdx === 6) return "right-0";
    return "left-1/2 -translate-x-1/2";
}

function aulaCardClass(status?: string): string {
    if (status === "cancelada") return "ed-aula-card--cancelada";
    if (status === "reagendada") return "ed-aula-card--reagendada";
    return "ed-aula-card--normal";
}
</script>

<template>
    <div class="flex flex-col gap-5 pb-4">
        <!-- Program Selector + Controls -->
        <div
            class="ed-filter-bar flex flex-col md:flex-row md:items-end justify-between gap-4 shrink-0"
        >
            <div class="flex-1 min-w-0 flex flex-col gap-1.5">
                <label
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    OFERTA / PROGRAMA
                </label>
                <EdDropdown
                    :modelValue="ctx.selectedProgramaId.value || ''"
                    :options="programasSelectOptions"
                    placeholder="— SELECIONE UM PROGRAMA / OFERTA —"
                    ariaLabel="Oferta / Programa"
                    variant="outlined"
                    @update:modelValue="handleProgramaSelect"
                />
            </div>

            <div
                v-if="ctx.selectedProgramaId.value"
                class="flex items-center gap-2.5 shrink-0 flex-wrap"
            >
                <button
                    type="button"
                    class="ed-btn-secondary px-3.5 py-2 ed-label-sm uppercase"
                    @click="ctx.goToToday"
                >
                    Hoje
                </button>
                <EdTabs
                    :modelValue="ctx.viewMode.value"
                    :options="viewModeOptions"
                    compact
                    ariaLabel="Modo de visualização do calendário"
                    @update:modelValue="
                        (v) => (ctx.viewMode.value = v as 'mensal' | 'semanal')
                    "
                />
            </div>
        </div>

        <!-- Loading Programas -->
        <div
            v-if="ctx.loadingProgramas.value"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando programas...
            </span>
        </div>

        <!-- Empty Programas -->
        <div
            v-else-if="ctx.programas.value.length === 0"
            class="ed-empty-box mt-2"
        >
            <Icon
                name="ph:folder-simple-dashed-duotone"
                class="w-10 h-10 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhum programa encontrado</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Vá para a aba de Ofertas para criar seu primeiro programa.
            </p>
        </div>

        <!-- Nenhum Programa Selecionado -->
        <div
            v-else-if="!ctx.selectedProgramaId.value"
            class="ed-empty-box mt-2"
        >
            <Icon
                name="ph:calendar-dots-duotone"
                class="w-10 h-10 mb-3"
                style="color: var(--ed-secondary)"
            />
            <p class="text-base font-semibold">Selecione um programa acima</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                O calendário consolidado de aulas será exibido aqui.
            </p>
        </div>

        <!-- Loading Calendário -->
        <div
            v-else-if="ctx.loading.value"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando calendário...
            </span>
        </div>

        <!-- Empty Encontros -->
        <div
            v-else-if="ctx.calendarEvents.value.length === 0"
            class="ed-empty-box mt-2"
        >
            <Icon
                name="ph:calendar-blank-duotone"
                class="w-10 h-10 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhum encontro agendado</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Este programa ainda não tem ciclos com calendário gerado.
            </p>
        </div>

        <!-- MENSAL -->
        <div v-else-if="ctx.viewMode.value === 'mensal'" class="w-full min-w-0">
            <div class="flex items-center justify-between mb-4 gap-3">
                <button
                    type="button"
                    aria-label="Mês anterior"
                    class="ed-icon-btn"
                    @click="ctx.prevMonth()"
                >
                    <Icon name="ph:caret-left-bold" class="w-4 h-4" />
                </button>
                <h3 class="ed-font-headline text-base sm:text-lg uppercase tracking-wide">
                    {{ ctx.calMonthLabel.value }}
                </h3>
                <button
                    type="button"
                    aria-label="Próximo mês"
                    class="ed-icon-btn"
                    @click="ctx.nextMonth()"
                >
                    <Icon name="ph:caret-right-bold" class="w-4 h-4" />
                </button>
            </div>

            <div class="ed-cal-scroll overflow-x-auto ed-scrollbar pb-2">
                <div class="ed-cal-frame min-w-[680px]">
                    <div class="ed-cal-head-row grid grid-cols-7">
                        <div
                            v-for="d in ctx.CAL_DAYS"
                            :key="d"
                            class="ed-cal-head-cell py-2.5 text-center"
                        >
                            <span
                                class="ed-label-sm uppercase"
                                style="
                                    font-size: 10px;
                                    color: var(--ed-on-surface-variant);
                                "
                            >
                                {{ d }}
                            </span>
                        </div>
                    </div>

                    <div
                        v-for="(week, wi) in ctx.calMonthGrid.value"
                        :key="wi"
                        class="grid grid-cols-7 relative hover:z-30"
                        :class="{
                            'ed-cal-week-border':
                                Number(wi) < ctx.calMonthGrid.value.length - 1,
                        }"
                    >
                        <div
                            v-for="(cell, di) in week"
                            :key="cell.dateStr"
                            class="ed-cal-cell min-h-[116px] p-2 flex flex-col gap-1.5 relative hover:z-40"
                            :class="[
                                !cell.isCurrentMonth ? 'opacity-45' : '',
                                cell.isToday ? 'ed-cal-cell--today' : '',
                                isDropTarget(cell.dateStr)
                                    ? hasFeriado(cell.dateStr)
                                        ? 'ed-cal-cell--drop-blocked'
                                        : 'ed-cal-cell--drop-ok'
                                    : '',
                            ]"
                            @dragover.prevent="
                                ctx.dragTargetDate.value = cell.dateStr
                            "
                            @dragleave="ctx.dragTargetDate.value = null"
                            @drop.prevent="handleDrop(cell.dateStr)"
                        >
                            <div class="flex justify-end mb-0.5">
                                <span
                                    class="ed-day-num ed-label-sm tabular-nums"
                                    :class="{
                                        'ed-day-num--today': cell.isToday,
                                    }"
                                >
                                    {{ cell.day }}
                                </span>
                            </div>

                            <template v-for="item in cell.events" :key="item.id">
                                <!-- Aula (Draggable) -->
                                <div
                                    v-if="item._tipo === 'aula'"
                                    draggable="true"
                                    class="ed-aula-card group"
                                    :class="[
                                        aulaCardClass(item.status),
                                        ctx.draggingItem.value?.id === item.id
                                            ? 'opacity-40 scale-95'
                                            : '',
                                    ]"
                                    @dragstart="ctx.onDragStart(item)"
                                    @dragend="ctx.onDragEnd"
                                    @click="ctx.openAulaModal(item)"
                                >
                                    <div class="ed-aula-stripe" />

                                    <div class="pl-2.5 pr-1.5 py-1.5 flex flex-col gap-0.5 overflow-hidden">
                                        <div class="flex items-center justify-between gap-1">
                                            <div class="flex items-center gap-1 min-w-0">
                                                <Icon
                                                    name="ph:clock-bold"
                                                    class="w-2.5 h-2.5 shrink-0 opacity-75"
                                                />
                                                <span
                                                    class="ed-aula-time tabular-nums"
                                                    :class="{
                                                        'line-through':
                                                            item.status ===
                                                            'cancelada',
                                                    }"
                                                >
                                                    {{ item.hora_ini }}–{{ item.hora_fim }}
                                                </span>
                                            </div>
                                            <div class="flex items-center gap-0.5 shrink-0">
                                                <span
                                                    v-if="item.sub_turma"
                                                    class="ed-micro-badge ed-micro-badge--accent"
                                                >
                                                    T.{{ item.sub_turma }}
                                                </span>
                                                <span
                                                    v-if="item.status === 'cancelada'"
                                                    class="ed-micro-badge ed-micro-badge--neutral"
                                                >
                                                    Canc.
                                                </span>
                                                <span
                                                    v-if="item.status === 'reagendada'"
                                                    class="ed-micro-badge ed-micro-badge--success"
                                                >
                                                    Rep.
                                                </span>
                                            </div>
                                        </div>

                                        <p
                                            class="text-[11px] font-semibold leading-tight line-clamp-2"
                                            :class="{
                                                'line-through opacity-75':
                                                    item.status === 'cancelada',
                                            }"
                                        >
                                            {{ item.nome_componente || item.ciclo_desc }}
                                        </p>

                                        <div
                                            v-if="item.nome_docente"
                                            class="flex items-center gap-1 mt-0.5 min-w-0"
                                        >
                                            <Icon
                                                name="ph:user-bold"
                                                class="w-2.5 h-2.5 shrink-0 opacity-65"
                                            />
                                            <span
                                                class="text-[9px] font-medium truncate"
                                                style="color: var(--ed-on-surface-variant)"
                                            >
                                                {{ item.nome_docente }}
                                            </span>
                                        </div>
                                    </div>

                                    <!-- Popover Flutuante no Hover -->
                                    <div
                                        class="ed-cal-popover pointer-events-none opacity-0 group-hover:opacity-100"
                                        :class="[
                                            Number(wi) === 0
                                                ? 'top-[calc(100%+6px)]'
                                                : 'bottom-[calc(100%+6px)]',
                                            popoverHorizontalClass(Number(di)),
                                        ]"
                                    >
                                        <div class="ed-cal-popover-head">
                                            <span
                                                class="ed-label-sm uppercase tabular-nums font-semibold flex items-center gap-1"
                                                style="color: var(--ed-secondary)"
                                            >
                                                <Icon name="ph:clock-bold" class="w-3 h-3" />
                                                {{ item.hora_ini }} – {{ item.hora_fim }}
                                            </span>
                                            <EdStatusPill
                                                :label="item.status || 'agendada'"
                                                :variant="
                                                    item.status === 'cancelada'
                                                        ? 'danger'
                                                        : item.status === 'reagendada'
                                                          ? 'success'
                                                          : 'neutral'
                                                "
                                            />
                                        </div>

                                        <div class="flex flex-col gap-0.5">
                                            <span
                                                class="ed-label-sm uppercase"
                                                style="font-size: 9px; color: var(--ed-on-surface-variant)"
                                            >
                                                COMPONENTE
                                            </span>
                                            <p class="font-semibold text-xs leading-snug">
                                                {{ item.nome_componente || item.ciclo_desc }}
                                            </p>
                                        </div>

                                        <div v-if="item.nome_docente" class="flex flex-col gap-0.5">
                                            <span
                                                class="ed-label-sm uppercase"
                                                style="font-size: 9px; color: var(--ed-on-surface-variant)"
                                            >
                                                PROFESSOR
                                            </span>
                                            <p class="text-[11px] font-medium flex items-center gap-1 flex-wrap">
                                                <Icon name="ph:user-bold" class="w-3 h-3 shrink-0" />
                                                <span>{{ item.nome_docente }}</span>
                                                <span
                                                    v-if="item.is_docente_override"
                                                    class="ed-micro-badge ed-micro-badge--warning"
                                                >
                                                    Substituto
                                                </span>
                                            </p>
                                        </div>

                                        <div
                                            v-if="item.sub_turma"
                                            class="ed-label-sm uppercase"
                                            style="color: var(--ed-secondary); font-size: 10px"
                                        >
                                            Turma {{ item.sub_turma }}
                                        </div>

                                        <div
                                            v-if="item.observacao"
                                            class="flex flex-col gap-0.5 pt-1.5 border-t"
                                            style="border-color: var(--ed-outline-variant)"
                                        >
                                            <span
                                                class="ed-label-sm uppercase"
                                                style="font-size: 9px; color: var(--ed-on-surface-variant)"
                                            >
                                                PLANO / OBS
                                            </span>
                                            <p
                                                class="text-[10px] italic line-clamp-2"
                                                style="color: var(--ed-on-surface-variant)"
                                            >
                                                "{{ item.observacao }}"
                                            </p>
                                        </div>

                                        <div
                                            class="mt-0.5 pt-1.5 border-t flex items-center justify-between ed-label-sm uppercase"
                                            style="
                                                border-color: var(--ed-outline-variant);
                                                font-size: 9px;
                                                color: var(--ed-secondary);
                                            "
                                        >
                                            <span>Clique para editar</span>
                                            <span
                                                v-if="item.status === 'reagendada'"
                                                style="color: var(--ed-success)"
                                            >
                                                Reposição
                                            </span>
                                        </div>
                                    </div>
                                </div>

                                <!-- Feriado -->
                                <div
                                    v-else-if="item._tipo === 'feriado'"
                                    class="ed-cal-feriado"
                                >
                                    <div class="ed-cal-feriado-stripe" />
                                    <div class="flex items-center gap-1.5 min-w-0">
                                        <Icon
                                            name="ph:map-pin-bold"
                                            class="w-3 h-3 shrink-0"
                                        />
                                        <p class="text-[10px] font-semibold leading-tight truncate">
                                            {{ item.nome }}
                                        </p>
                                    </div>
                                </div>

                                <!-- Evento -->
                                <div
                                    v-else-if="item._tipo === 'evento'"
                                    class="ed-cal-evento"
                                >
                                    <div class="ed-cal-evento-stripe" />
                                    <div class="flex items-center gap-1.5 min-w-0">
                                        <Icon
                                            name="ph:calendar-blank-bold"
                                            class="w-3 h-3 shrink-0"
                                        />
                                        <p class="text-[10px] font-semibold leading-tight truncate">
                                            {{ item.nome_evento }}
                                        </p>
                                    </div>
                                </div>
                            </template>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- SEMANAL -->
        <div v-else class="w-full min-w-0">
            <div class="flex items-center justify-between mb-4 gap-3">
                <button
                    type="button"
                    aria-label="Semana anterior"
                    class="ed-icon-btn"
                    @click="ctx.prevWeek()"
                >
                    <Icon name="ph:caret-left-bold" class="w-4 h-4" />
                </button>
                <h3 class="ed-font-headline text-base sm:text-lg uppercase tracking-wide">
                    {{ ctx.calWeekLabel.value }}
                </h3>
                <button
                    type="button"
                    aria-label="Próxima semana"
                    class="ed-icon-btn"
                    @click="ctx.nextWeek()"
                >
                    <Icon name="ph:caret-right-bold" class="w-4 h-4" />
                </button>
            </div>

            <div class="ed-cal-scroll overflow-x-auto ed-scrollbar pb-2">
                <div class="ed-cal-frame min-w-[680px]">
                    <div class="ed-cal-head-row grid grid-cols-7">
                        <div
                            v-for="day in ctx.calWeekDays.value"
                            :key="day.dateStr"
                            class="ed-cal-head-cell py-3 text-center"
                            :class="{ 'ed-cal-cell--today': day.isToday }"
                        >
                            <p
                                class="ed-label-sm uppercase"
                                :style="{
                                    fontSize: '10px',
                                    color: day.isToday
                                        ? 'var(--ed-secondary)'
                                        : 'var(--ed-on-surface-variant)',
                                }"
                            >
                                {{ day.label }}
                            </p>
                            <span
                                class="mt-1 mx-auto ed-day-num ed-label-md tabular-nums"
                                :class="{ 'ed-day-num--today': day.isToday }"
                            >
                                {{ day.dayNum }}
                            </span>
                        </div>
                    </div>

                    <div class="grid grid-cols-7">
                        <div
                            v-for="(day, di) in ctx.calWeekDays.value"
                            :key="day.dateStr + '_events'"
                            class="ed-cal-cell min-h-[260px] p-2 flex flex-col gap-2 relative hover:z-40"
                            :class="[
                                day.isToday ? 'ed-cal-cell--today' : '',
                                isDropTarget(day.dateStr)
                                    ? hasFeriado(day.dateStr)
                                        ? 'ed-cal-cell--drop-blocked'
                                        : 'ed-cal-cell--drop-ok'
                                    : '',
                            ]"
                            @dragover.prevent="
                                ctx.dragTargetDate.value = day.dateStr
                            "
                            @dragleave="ctx.dragTargetDate.value = null"
                            @drop.prevent="handleDrop(day.dateStr)"
                        >
                            <div
                                v-if="day.events.length === 0"
                                class="flex-1 flex items-center justify-center"
                            >
                                <span
                                    class="text-xs font-medium"
                                    style="color: var(--ed-outline)"
                                >
                                    —
                                </span>
                            </div>

                            <template
                                v-for="(item, idx) in day.events"
                                :key="item.id"
                            >
                                <!-- Aula (Draggable) -->
                                <div
                                    v-if="item._tipo === 'aula'"
                                    draggable="true"
                                    class="ed-aula-card group"
                                    :class="[
                                        aulaCardClass(item.status),
                                        ctx.draggingItem.value?.id === item.id
                                            ? 'opacity-40 scale-95'
                                            : '',
                                    ]"
                                    @dragstart="ctx.onDragStart(item)"
                                    @dragend="ctx.onDragEnd"
                                    @click="ctx.openAulaModal(item)"
                                >
                                    <div class="ed-aula-stripe" />

                                    <div class="pl-3 pr-2 py-2 flex flex-col gap-1 overflow-hidden">
                                        <div class="flex items-center justify-between gap-1">
                                            <div class="flex items-center gap-1 min-w-0">
                                                <Icon
                                                    name="ph:clock-bold"
                                                    class="w-3 h-3 shrink-0 opacity-75"
                                                />
                                                <span
                                                    class="ed-aula-time tabular-nums"
                                                    :class="{
                                                        'line-through':
                                                            item.status ===
                                                            'cancelada',
                                                    }"
                                                >
                                                    {{ item.hora_ini }} – {{ item.hora_fim }}
                                                </span>
                                            </div>
                                            <div class="flex items-center gap-1 shrink-0">
                                                <span
                                                    v-if="item.sub_turma"
                                                    class="ed-micro-badge ed-micro-badge--accent"
                                                >
                                                    Turma {{ item.sub_turma }}
                                                </span>
                                                <span
                                                    v-if="item.status === 'cancelada'"
                                                    class="ed-micro-badge ed-micro-badge--neutral"
                                                >
                                                    Canc.
                                                </span>
                                                <span
                                                    v-if="item.status === 'reagendada'"
                                                    :title="`Reposição de ${ctx.getOrigemDataText(item.id_aula_origem)}`"
                                                    class="ed-micro-badge ed-micro-badge--success cursor-help"
                                                >
                                                    Rep.
                                                </span>
                                            </div>
                                        </div>

                                        <p
                                            class="text-xs font-semibold leading-snug line-clamp-2"
                                            :class="{
                                                'line-through opacity-75':
                                                    item.status === 'cancelada',
                                            }"
                                        >
                                            {{ item.nome_componente || item.ciclo_desc }}
                                        </p>

                                        <div
                                            v-if="item.nome_docente"
                                            class="flex items-center gap-1.5 mt-0.5 min-w-0"
                                        >
                                            <Icon
                                                name="ph:user-bold"
                                                class="w-3 h-3 shrink-0 opacity-65"
                                            />
                                            <span
                                                class="text-[10px] font-medium truncate"
                                                style="color: var(--ed-on-surface-variant)"
                                            >
                                                {{ item.nome_docente }}
                                            </span>
                                        </div>
                                    </div>

                                    <!-- Popover Flutuante no Hover -->
                                    <div
                                        class="ed-cal-popover pointer-events-none opacity-0 group-hover:opacity-100"
                                        :class="[
                                            idx === 0
                                                ? 'top-[calc(100%+6px)]'
                                                : 'bottom-[calc(100%+6px)]',
                                            popoverHorizontalClass(Number(di)),
                                        ]"
                                    >
                                        <div class="ed-cal-popover-head">
                                            <span
                                                class="ed-label-sm uppercase tabular-nums font-semibold flex items-center gap-1"
                                                style="color: var(--ed-secondary)"
                                            >
                                                <Icon name="ph:clock-bold" class="w-3.5 h-3.5" />
                                                {{ item.hora_ini }} – {{ item.hora_fim }}
                                            </span>
                                            <EdStatusPill
                                                :label="item.status || 'agendada'"
                                                :variant="
                                                    item.status === 'cancelada'
                                                        ? 'danger'
                                                        : item.status === 'reagendada'
                                                          ? 'success'
                                                          : 'neutral'
                                                "
                                            />
                                        </div>

                                        <div class="flex flex-col gap-0.5">
                                            <span
                                                class="ed-label-sm uppercase"
                                                style="font-size: 9px; color: var(--ed-on-surface-variant)"
                                            >
                                                COMPONENTE
                                            </span>
                                            <p class="font-semibold text-xs leading-snug">
                                                {{ item.nome_componente || item.ciclo_desc }}
                                            </p>
                                        </div>

                                        <div v-if="item.nome_docente" class="flex flex-col gap-0.5">
                                            <span
                                                class="ed-label-sm uppercase"
                                                style="font-size: 9px; color: var(--ed-on-surface-variant)"
                                            >
                                                PROFESSOR
                                            </span>
                                            <p class="text-[11px] font-medium flex items-center gap-1 flex-wrap">
                                                <Icon name="ph:user-bold" class="w-3.5 h-3.5 shrink-0" />
                                                <span>{{ item.nome_docente }}</span>
                                                <span
                                                    v-if="item.is_docente_override"
                                                    class="ed-micro-badge ed-micro-badge--warning"
                                                >
                                                    Substituto
                                                </span>
                                            </p>
                                        </div>

                                        <div
                                            v-if="item.sub_turma"
                                            class="ed-label-sm uppercase"
                                            style="color: var(--ed-secondary); font-size: 10px"
                                        >
                                            Turma {{ item.sub_turma }}
                                        </div>

                                        <div
                                            v-if="item.observacao"
                                            class="flex flex-col gap-0.5 pt-1.5 border-t"
                                            style="border-color: var(--ed-outline-variant)"
                                        >
                                            <span
                                                class="ed-label-sm uppercase"
                                                style="font-size: 9px; color: var(--ed-on-surface-variant)"
                                            >
                                                PLANO / OBS
                                            </span>
                                            <p
                                                class="text-[10px] italic line-clamp-3"
                                                style="color: var(--ed-on-surface-variant)"
                                            >
                                                "{{ item.observacao }}"
                                            </p>
                                        </div>

                                        <div
                                            class="mt-0.5 pt-1.5 border-t flex items-center justify-between ed-label-sm uppercase"
                                            style="
                                                border-color: var(--ed-outline-variant);
                                                font-size: 9px;
                                                color: var(--ed-secondary);
                                            "
                                        >
                                            <span>Clique para editar</span>
                                            <span
                                                v-if="item.status === 'reagendada'"
                                                style="color: var(--ed-success)"
                                            >
                                                Reposição
                                            </span>
                                        </div>
                                    </div>
                                </div>

                                <!-- Feriado -->
                                <div
                                    v-else-if="item._tipo === 'feriado'"
                                    class="ed-cal-feriado ed-cal-feriado--lg"
                                >
                                    <div class="ed-cal-feriado-stripe" />
                                    <div class="flex items-center gap-1.5 min-w-0">
                                        <Icon
                                            name="ph:map-pin-bold"
                                            class="w-3.5 h-3.5 shrink-0"
                                        />
                                        <p class="text-[11px] font-semibold leading-tight truncate">
                                            {{ item.nome }}
                                        </p>
                                    </div>
                                </div>

                                <!-- Evento -->
                                <div
                                    v-else-if="item._tipo === 'evento'"
                                    class="ed-cal-evento ed-cal-evento--lg"
                                >
                                    <div class="ed-cal-evento-stripe" />
                                    <div class="flex items-center gap-1.5 min-w-0">
                                        <Icon
                                            name="ph:calendar-blank-bold"
                                            class="w-3.5 h-3.5 shrink-0"
                                        />
                                        <p class="text-[11px] font-semibold leading-tight truncate">
                                            {{ item.nome_evento }}
                                        </p>
                                    </div>
                                </div>
                            </template>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <CalendarioModalAula
            v-if="ctx.showAulaModal.value"
            v-model="ctx.showAulaModal.value"
            :aulaData="ctx.selectedAulaData.value"
            :idEntidade="idEntidade"
            :componentes="ctx.aulaOpcoes.value.componentes"
            :docentes="ctx.aulaOpcoes.value.docentes"
            :atribuicoes="ctx.aulaOpcoes.value.atribuicoes"
            :loadingOpcoes="ctx.loadingAulaOpcoes.value"
            :onSaveDetails="ctx.atualizarDetalhesAula"
            :onDividirAula="ctx.dividirAula"
            :onCancelarAula="ctx.handleCancelarAula"
            @saved="handleAulaSaved"
        />

        <!-- Confirmação Editorial (ex: Cancelar Aula) -->
        <EdModal
            :modelValue="ctx.showConfirm.value"
            :title="ctx.confirmConfig.value.title"
            eyebrow="AÇÃO IRREVERSÍVEL • CONFIRMAÇÃO"
            :eyebrowTone="
                ctx.confirmConfig.value.type === 'danger' ? 'error' : 'secondary'
            "
            size="sm"
            closeButtonClass="ds-modal-close-btn"
            @update:modelValue="ctx.showConfirm.value = $event"
        >
            <div
                class="ed-confirm-box"
                :class="
                    ctx.confirmConfig.value.type === 'warning'
                        ? 'ed-confirm-box--warning'
                        : 'ed-confirm-box--danger'
                "
            >
                <Icon
                    name="ph:warning-circle-bold"
                    class="w-5 h-5 shrink-0 mt-0.5"
                />
                <div class="flex flex-col gap-1 min-w-0">
                    <span class="ed-label-sm uppercase font-semibold">
                        {{
                            ctx.confirmConfig.value.type === "warning"
                                ? "ATENÇÃO"
                                : "CONFIRMAR AÇÃO"
                        }}
                    </span>
                    <p class="text-sm leading-relaxed break-words">
                        {{ ctx.confirmConfig.value.message }}
                    </p>
                </div>
            </div>

            <template #footer>
                <div class="flex items-center justify-end gap-2.5 w-full">
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        :disabled="confirmLoading"
                        @click="ctx.showConfirm.value = false"
                    >
                        Cancelar
                    </button>
                    <button
                        type="button"
                        class="ed-btn-danger px-5 py-2 inline-flex items-center gap-2"
                        :disabled="confirmLoading"
                        @click="handleConfirmAction"
                    >
                        <span v-if="confirmLoading" class="ed-btn-spinner" />
                        <span>
                            {{ confirmLoading ? "Aguarde..." : "Confirmar" }}
                        </span>
                    </button>
                </div>
            </template>
        </EdModal>
    </div>
</template>

<style scoped>
.ed-filter-bar {
    padding: 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
}

.ed-empty-box {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 56px 24px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    text-align: center;
}

.ed-cal-frame {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

.ed-cal-head-row {
    background-color: var(--ed-surface-low);
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-cal-head-cell {
    border-right: 1px solid var(--ed-outline-variant);
}

.ed-cal-head-cell:last-child {
    border-right: none;
}

.ed-cal-week-border {
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-cal-cell {
    border-right: 1px solid var(--ed-outline-variant);
    transition: background-color 120ms ease-out;
}

.ed-cal-cell:last-child {
    border-right: none;
}

.ed-cal-cell--today {
    background-color: color-mix(
        in srgb,
        var(--ed-secondary) 7%,
        var(--ed-card-bg)
    );
}

.ed-cal-cell--drop-ok {
    background-color: var(--ed-secondary-container);
    outline: 2px solid var(--ed-secondary);
    outline-offset: -2px;
}

.ed-cal-cell--drop-blocked {
    background-color: var(--ed-error-container);
    outline: 2px solid var(--ed-error);
    outline-offset: -2px;
}

.ed-day-num {
    width: 24px;
    height: 24px;
    border-radius: 2px;
    display: flex;
    align-items: center;
    justify-content: center;
    font-weight: 700;
    color: var(--ed-on-surface);
}

.ed-day-num--today {
    background-color: var(--ed-secondary);
    color: var(--ed-on-secondary);
}

.ed-aula-card {
    position: relative;
    border-radius: 4px;
    display: flex;
    flex-direction: column;
    cursor: pointer;
    user-select: none;
    transition:
        transform 120ms ease-out,
        border-color 120ms ease-out;
}

.ed-aula-card:hover {
    transform: translateY(-1px);
    z-index: 50;
}

.ed-aula-stripe {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    border-radius: 4px 0 0 4px;
}

.ed-aula-card--normal {
    background-color: var(--ed-secondary-container);
    border: 1px solid color-mix(in srgb, var(--ed-secondary) 32%, var(--ed-outline-variant));
    color: var(--ed-on-surface);
}
.ed-aula-card--normal .ed-aula-stripe {
    background-color: var(--ed-secondary);
}
.ed-aula-card--normal .ed-aula-time {
    color: var(--ed-secondary);
}
.ed-aula-card--normal:hover {
    border-color: var(--ed-secondary);
}

.ed-aula-card--reagendada {
    background-color: var(--ed-success-container);
    border: 1px solid color-mix(in srgb, var(--ed-success) 35%, var(--ed-outline-variant));
    color: var(--ed-on-success-container);
}
.ed-aula-card--reagendada .ed-aula-stripe {
    background-color: var(--ed-success);
}
.ed-aula-card--reagendada .ed-aula-time {
    color: var(--ed-success);
}
.ed-aula-card--reagendada:hover {
    border-color: var(--ed-success);
}

.ed-aula-card--cancelada {
    background-color: var(--ed-surface-low);
    border: 1px dashed var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}
.ed-aula-card--cancelada .ed-aula-stripe {
    background-color: var(--ed-outline);
}
.ed-aula-card--cancelada .ed-aula-time {
    color: var(--ed-outline);
}

.ed-aula-time {
    font-family: var(--ed-font-mono);
    font-size: 10px;
    line-height: 12px;
    font-weight: 600;
}

.ed-micro-badge {
    padding: 1px 4px;
    border-radius: 2px;
    font-family: var(--ed-font-mono);
    font-size: 8px;
    line-height: 11px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.04em;
}

.ed-micro-badge--accent {
    background-color: var(--ed-surface-lowest);
    color: var(--ed-secondary);
    border: 1px solid var(--ed-secondary);
}

.ed-micro-badge--success {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
    border: 1px solid var(--ed-success);
}

.ed-micro-badge--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border: 1px solid var(--ed-warning);
}

.ed-micro-badge--neutral {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
    border: 1px solid var(--ed-outline-variant);
}

.ed-cal-feriado {
    position: relative;
    border-radius: 4px;
    overflow: hidden;
    background-color: var(--ed-error-container);
    border: 1px solid color-mix(in srgb, var(--ed-error) 38%, var(--ed-outline-variant));
    color: var(--ed-on-error-container);
    padding: 5px 8px 5px 11px;
}

.ed-cal-feriado--lg {
    padding: 7px 10px 7px 13px;
}

.ed-cal-feriado-stripe {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-error);
}

.ed-cal-evento {
    position: relative;
    border-radius: 4px;
    overflow: hidden;
    background-color: var(--ed-warning-container);
    border: 1px solid color-mix(in srgb, var(--ed-warning) 38%, var(--ed-outline-variant));
    color: var(--ed-on-warning-container);
    padding: 5px 8px 5px 11px;
}

.ed-cal-evento--lg {
    padding: 7px 10px 7px 13px;
}

.ed-cal-evento-stripe {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-warning);
}

.ed-cal-popover {
    position: absolute;
    z-index: 100;
    width: 260px;
    padding: 12px;
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-border-strong);
    color: var(--ed-on-surface);
    box-shadow: 0 12px 28px rgba(0, 0, 0, 0.18);
    display: flex;
    flex-direction: column;
    gap: 8px;
    transition: opacity 150ms ease-out;
}

.ed-cal-popover-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    padding-bottom: 6px;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-confirm-box {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    padding: 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
}

.ed-confirm-box--danger {
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    border-color: var(--ed-error);
}

.ed-confirm-box--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border-color: var(--ed-warning);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edConfirmCalSpin 0.8s linear infinite;
}

@keyframes edConfirmCalSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
