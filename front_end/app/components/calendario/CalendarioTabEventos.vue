<script setup lang="ts">
import { computed, ref } from "vue";

const props = defineProps<{ ctx: any; idEntidade: any }>();
const emit = defineEmits<{
    (e: "mutated"): void;
}>();

const deleting = ref(false);

const timelineMonths = computed(() => props.ctx.timelineMonths?.value || []);
const monthKeys = computed(() => timelineMonths.value.map((m: any) => m.key));
const allExpanded = computed(
    () =>
        monthKeys.value.length > 0 &&
        monthKeys.value.every((k: string) => props.ctx.expandedMonths.value[k]),
);

function isOddMonth(key: string) {
    const parts = key.split("-");
    return parseInt(parts[1] || "0") % 2 !== 0;
}

function getDay(s: string) {
    return s ? new Date(s).getUTCDate() : "-";
}

function getWeekDay(s: string) {
    return s
        ? new Intl.DateTimeFormat("pt-BR", {
              weekday: "short",
              timeZone: "UTC",
          })
              .format(new Date(s))
              .toUpperCase()
              .slice(0, 3)
        : "-";
}

function formatDate(s: string) {
    return s ? s.split("-").reverse().join("/") : "-";
}

function handleSaved() {
    props.ctx.handleSaved();
    emit("mutated");
}

async function handleConfirmDelete() {
    deleting.value = true;
    try {
        await props.ctx.deleteEvento();
        emit("mutated");
    } finally {
        deleting.value = false;
    }
}
</script>

<template>
    <div class="flex flex-col gap-6 pb-4">
        <div
            v-if="ctx.loading.value"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando eventos...
            </span>
        </div>

        <div v-else class="relative pl-7 md:pl-0">
            <div class="flex justify-end mb-4">
                <button
                    type="button"
                    class="ed-btn-secondary px-3 py-1.5 inline-flex items-center gap-2 ed-label-sm uppercase"
                    @click="ctx.toggleAllMonths(monthKeys)"
                >
                    <Icon
                        name="ph:arrows-out-line-vertical-duotone"
                        class="w-4 h-4"
                    />
                    <span>{{ allExpanded ? "Recolher" : "Expandir" }}</span>
                </button>
            </div>

            <!-- Vertical Timeline Line -->
            <div class="ed-timeline-line" aria-hidden="true" />

            <div class="flex flex-col gap-8 relative z-10">
                <div
                    v-for="month in timelineMonths"
                    :key="month.key"
                    class="group relative flex flex-col"
                    :class="{
                        'opacity-65 hover:opacity-100 transition-opacity':
                            month.events.length === 0 &&
                            !ctx.expandedMonths.value[month.key] &&
                            !month.isCurrent,
                    }"
                >
                    <!-- Timeline Node -->
                    <button
                        type="button"
                        title="Adicionar Evento neste mês"
                        aria-label="Adicionar Evento neste mês"
                        class="ed-timeline-node"
                        :class="{
                            'ed-timeline-node--filled': month.events.length > 0,
                            'ed-timeline-node--current': month.isCurrent,
                        }"
                        @click.stop="ctx.openNovo(`${month.key}-01`)"
                    >
                        <Icon name="ph:plus-bold" class="w-2.5 h-2.5" />
                    </button>

                    <!-- Month Header Card -->
                    <div
                        class="w-full md:w-[calc(50%-2rem)] mb-2 md:mb-0 transition-all duration-200 relative select-none"
                        :class="[
                            isOddMonth(month.key)
                                ? 'md:mr-auto text-left'
                                : 'md:ml-auto text-left',
                        ]"
                    >
                        <div
                            class="hidden md:block ed-timeline-branch"
                            :class="
                                isOddMonth(month.key)
                                    ? '-right-[2rem]'
                                    : '-left-[2rem]'
                            "
                        />

                        <div
                            class="ed-month-header"
                            @click="ctx.toggleMonth(month.key)"
                        >
                            <div class="flex items-center gap-3 flex-1 min-w-0">
                                <div class="flex flex-col min-w-0">
                                    <h3
                                        class="ed-font-headline text-xl capitalize leading-tight truncate"
                                        :style="{
                                            color: month.isCurrent
                                                ? 'var(--ed-secondary)'
                                                : 'var(--ed-on-surface)',
                                        }"
                                    >
                                        {{ month.monthName }}
                                    </h3>
                                    <span
                                        class="ed-label-sm uppercase tabular-nums"
                                        style="color: var(--ed-on-surface-variant)"
                                    >
                                        {{ month.year }}
                                    </span>
                                </div>
                                <span
                                    v-if="month.events.length > 0"
                                    class="ed-month-count ed-label-sm tabular-nums"
                                    :class="{
                                        'ed-month-count--current':
                                            month.isCurrent,
                                    }"
                                >
                                    {{ month.events.length }}
                                </span>
                            </div>
                            <Icon
                                :name="
                                    ctx.expandedMonths.value[month.key]
                                        ? 'ph:caret-up-bold'
                                        : 'ph:caret-down-bold'
                                "
                                class="w-4 h-4 shrink-0 transition-transform duration-200"
                                style="color: var(--ed-outline)"
                            />
                        </div>
                    </div>

                    <!-- Events List (v-show preserva os 12 meses no DOM para E2E) -->
                    <div
                        v-show="ctx.expandedMonths.value[month.key]"
                        class="flex flex-col gap-3 mt-2 w-full md:w-[calc(50%-2rem)]"
                        :class="[
                            isOddMonth(month.key) ? 'md:mr-auto' : 'md:ml-auto',
                        ]"
                    >
                        <div
                            v-if="month.events.length === 0"
                            class="w-full p-3 text-xs italic text-center md:text-left"
                            style="color: var(--ed-outline)"
                        >
                            Nenhum evento neste mês — use o + para adicionar
                        </div>
                        <div
                            v-for="evt in month.events"
                            :key="evt.uniqueKey"
                            class="ed-timeline-card group/card"
                        >
                            <div class="ed-timeline-card-accent" />
                            <div
                                class="hidden md:block ed-timeline-branch-card"
                                :class="
                                    isOddMonth(month.key)
                                        ? '-right-[2rem]'
                                        : '-left-[2rem]'
                                "
                            />
                            <div class="flex items-center gap-3.5 w-full relative z-10 min-w-0">
                                <div class="ed-date-badge">
                                    <span
                                        class="ed-label-sm uppercase"
                                        style="
                                            font-size: 9px;
                                            line-height: 11px;
                                            color: var(--ed-on-surface-variant);
                                        "
                                    >
                                        {{ getWeekDay(evt.displayDate) }}
                                    </span>
                                    <span
                                        class="ed-font-headline text-lg leading-none mt-0.5 tabular-nums"
                                        style="color: var(--ed-secondary)"
                                    >
                                        {{ getDay(evt.displayDate) }}
                                    </span>
                                </div>

                                <div class="flex-1 min-w-0">
                                    <h4 class="text-sm font-semibold truncate">
                                        {{ evt.displayName }}
                                    </h4>
                                    <div class="flex flex-wrap items-center gap-2 mt-1">
                                        <span
                                            v-if="!evt.isFirstDay"
                                            class="ed-label-sm uppercase italic"
                                            style="
                                                font-size: 9px;
                                                color: var(--ed-outline);
                                            "
                                        >
                                            Continuação
                                        </span>
                                        <span
                                            v-if="evt.isFirstDay"
                                            class="ed-range-pill ed-label-sm tabular-nums"
                                        >
                                            {{ formatDate(evt.data_inicio) }} →
                                            {{ formatDate(evt.data_fim) }}
                                        </span>
                                        <span
                                            v-if="evt.sobrescrever_calendario"
                                            class="ed-override-pill ed-label-sm uppercase"
                                        >
                                            Sobrepõe aulas
                                        </span>
                                    </div>
                                </div>

                                <div
                                    class="flex items-center gap-1.5 opacity-100 md:opacity-0 md:group-hover/card:opacity-100 focus-within:opacity-100 transition-opacity shrink-0"
                                >
                                    <button
                                        type="button"
                                        title="Editar evento"
                                        aria-label="Editar evento"
                                        class="ed-mini-btn"
                                        @click="ctx.openEditar(evt)"
                                    >
                                        <Icon
                                            name="ph:pencil-simple-bold"
                                            class="w-3.5 h-3.5"
                                        />
                                    </button>
                                    <button
                                        type="button"
                                        title="Excluir evento"
                                        aria-label="Excluir evento"
                                        class="ed-mini-btn ed-mini-btn--danger"
                                        @click="ctx.confirmDelete(evt)"
                                    >
                                        <Icon
                                            name="ph:trash-bold"
                                            class="w-3.5 h-3.5"
                                        />
                                    </button>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <CalendarioModalEvento
            v-if="ctx.showModal.value"
            v-model="ctx.showModal.value"
            :isEdit="ctx.isEdit.value"
            :initialData="ctx.editData.value"
            :idEntidade="idEntidade"
            :onSave="ctx.saveEvento"
            @saved="handleSaved"
        />

        <!-- Confirmação de Exclusão Editorial -->
        <EdModal
            :modelValue="ctx.showConfirm.value"
            title="Excluir Evento"
            eyebrow="AÇÃO IRREVERSÍVEL • CONFIRMAÇÃO"
            eyebrowTone="error"
            size="sm"
            closeButtonClass="ds-modal-close-btn"
            @update:modelValue="ctx.showConfirm.value = $event"
        >
            <div class="ed-confirm-box">
                <Icon
                    name="ph:warning-circle-bold"
                    class="w-5 h-5 shrink-0 mt-0.5"
                />
                <div class="flex flex-col gap-1 min-w-0">
                    <span class="ed-label-sm uppercase font-semibold">
                        CONFIRMAR EXCLUSÃO
                    </span>
                    <p class="text-sm leading-relaxed break-words">
                        {{
                            ctx.confirmTarget.value
                                ? `Excluir ${ctx.confirmTarget.value.nome_evento}?`
                                : ""
                        }}
                    </p>
                </div>
            </div>

            <template #footer>
                <div class="flex items-center justify-end gap-2.5 w-full">
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        :disabled="deleting"
                        @click="ctx.showConfirm.value = false"
                    >
                        Cancelar
                    </button>
                    <button
                        type="button"
                        class="ed-btn-danger px-5 py-2 inline-flex items-center gap-2"
                        :disabled="deleting"
                        @click="handleConfirmDelete"
                    >
                        <span v-if="deleting" class="ed-btn-spinner" />
                        <span>{{ deleting ? "Excluindo..." : "Excluir" }}</span>
                    </button>
                </div>
            </template>
        </EdModal>
    </div>
</template>

<style scoped>
.ed-timeline-line {
    position: absolute;
    left: 10px;
    top: 44px;
    bottom: 0;
    width: 1px;
    background: linear-gradient(
        to bottom,
        transparent,
        var(--ed-outline-variant) 36px,
        var(--ed-secondary) 50%,
        var(--ed-outline-variant) calc(100% - 36px),
        transparent
    );
    z-index: 0;
}

@media (min-width: 768px) {
    .ed-timeline-line {
        left: 50%;
    }
}

.ed-timeline-node {
    position: absolute;
    left: -28px;
    top: 20px;
    width: 22px;
    height: 22px;
    border-radius: 9999px;
    display: flex;
    align-items: center;
    justify-content: center;
    background-color: var(--ed-surface-lowest);
    border: 2px solid var(--ed-outline-variant);
    color: var(--ed-outline);
    cursor: pointer;
    z-index: 20;
    transition:
        transform 150ms ease-out,
        background-color 150ms ease-out,
        border-color 150ms ease-out,
        color 150ms ease-out;
}

@media (min-width: 768px) {
    .ed-timeline-node {
        left: 50%;
        margin-left: -11px;
    }
}

.ed-timeline-node--filled {
    background-color: var(--ed-primary);
    border-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ed-timeline-node--current {
    background-color: var(--ed-secondary);
    border-color: var(--ed-secondary);
    color: var(--ed-on-secondary);
    box-shadow: 0 0 0 3px var(--ed-secondary-container);
    transform: scale(1.08);
}

.ed-timeline-node:hover {
    background-color: var(--ed-secondary);
    border-color: var(--ed-secondary);
    color: var(--ed-on-secondary);
    transform: scale(1.18);
}

.ed-timeline-branch {
    position: absolute;
    top: 1.85rem;
    width: 2rem;
    height: 1px;
    background-color: var(--ed-outline-variant);
    z-index: 0;
}

.ed-timeline-branch-card {
    position: absolute;
    top: 50%;
    width: 2rem;
    height: 1px;
    background-color: var(--ed-outline-variant);
    z-index: 0;
}

.ed-month-header {
    padding: 10px 14px;
    border-radius: 4px;
    border: 1px solid transparent;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    cursor: pointer;
    position: relative;
    z-index: 10;
    transition:
        background-color 120ms ease-out,
        border-color 120ms ease-out;
}

.ed-month-header:hover {
    background-color: var(--ed-surface-low);
    border-color: var(--ed-outline-variant);
}

.ed-month-count {
    padding: 2px 7px;
    border-radius: 2px;
    background-color: var(--ed-surface-container);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-month-count--current {
    background-color: var(--ed-secondary-container);
    border-color: var(--ed-secondary);
    color: var(--ed-on-secondary-container);
}

.ed-timeline-card {
    position: relative;
    display: flex;
    align-items: center;
    padding: 12px 14px;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    transition:
        border-color 120ms ease-out,
        background-color 120ms ease-out,
        transform 120ms ease-out;
}

.ed-timeline-card:hover {
    border-color: var(--ed-on-surface);
    transform: translateY(-1px);
}

.ed-timeline-card-accent {
    position: absolute;
    left: 0;
    top: 18%;
    bottom: 18%;
    width: 3px;
    border-radius: 0 2px 2px 0;
    background-color: var(--ed-secondary);
    opacity: 0;
    transition: opacity 120ms ease-out;
}

.ed-timeline-card:hover .ed-timeline-card-accent {
    opacity: 1;
}

.ed-date-badge {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    min-width: 3.3rem;
    padding: 7px 6px;
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    flex-shrink: 0;
}

.ed-range-pill {
    padding: 2px 7px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
    font-size: 10px;
}

.ed-override-pill {
    padding: 2px 7px;
    border-radius: 2px;
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border: 1px solid color-mix(in srgb, var(--ed-warning) 35%, transparent);
    font-size: 10px;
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

.ed-mini-btn:hover {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-mini-btn--danger:hover {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
}

.ed-confirm-box {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    padding: 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edConfirmEvtSpin 0.8s linear infinite;
}

@keyframes edConfirmEvtSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
