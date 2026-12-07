<script setup lang="ts">
import { computed, ref } from "vue";
import { isSameDay, format } from "date-fns";
import { ptBR } from "date-fns/locale";
import { formatInTimeZone } from "date-fns-tz";
import { useAppStore } from "~~/stores/app";

const props = defineProps<{
    horarios: any[];
    weekDays: Date[];
    reservas: any[];
    isLoading: boolean;
}>();

const emit = defineEmits<{
    (e: "cell-click", slot: any, day: Date): void;
}>();

const store = useAppStore();
const themeAttr = computed(() => (store.isDark ? "dark" : "light"));

const hoveredInfo = ref<any>(null);
const hoveredSlotCor = ref<string>("");
const tooltipPos = ref({ x: 0, y: 0 });

const getReservaForSlot = (slotKey: string, day: Date) => {
    const targetDate = formatInTimeZone(day, "America/Sao_Paulo", "yyyy-MM-dd");
    return props.reservas.find(
        (r: any) => r.slot_key === slotKey && r.data === targetDate,
    );
};

const handleMouseEnter = (event: MouseEvent, slot: any, day: Date) => {
    const reserva = getReservaForSlot(slot.slot_key, day);
    if (!reserva) return;
    hoveredInfo.value = reserva;
    hoveredSlotCor.value = slot.sala_cor || "";
    const target = event.currentTarget as HTMLElement;
    const rect = target.getBoundingClientRect();

    const tooltipWidth = 288;
    const spaceRight = window.innerWidth - rect.right;
    const x =
        spaceRight >= tooltipWidth + 16
            ? rect.right + 10
            : Math.max(12, rect.left - tooltipWidth - 10);
    const y = Math.min(rect.top, Math.max(12, window.innerHeight - 220));
    tooltipPos.value = { x, y };
};

const handleMouseLeave = () => {
    hoveredInfo.value = null;
    hoveredSlotCor.value = "";
};

const handleCellClick = (slot: any, day: Date) => {
    if (!slot.is_intervalo) {
        emit("cell-click", slot, day);
    }
};

const getTipoLabel = (tipo: string) => (tipo === "aula" ? "Aula" : "Evento");

const getReservaCardStyle = (reserva: any, slot: any) => {
    const salaCor = slot.sala_cor || "#8b5cf6";
    if (reserva?.tipo === "aula") {
        return {
            backgroundColor: "var(--ed-surface-low)",
            borderColor: "var(--ed-outline-variant)",
            borderLeftColor: "var(--ed-border-strong)",
        };
    }
    return {
        backgroundColor: `color-mix(in srgb, ${salaCor} 14%, var(--ed-card-bg))`,
        borderColor: `color-mix(in srgb, ${salaCor} 36%, var(--ed-outline-variant))`,
        borderLeftColor: salaCor,
    };
};

const getTipoBadgeStyle = (reserva: any, slot: any) => {
    const salaCor = slot.sala_cor || "#8b5cf6";
    if (reserva?.tipo === "aula") {
        return {
            backgroundColor: "var(--ed-surface-container)",
            borderColor: "var(--ed-outline-variant)",
            color: "var(--ed-on-surface-variant)",
        };
    }
    return {
        backgroundColor: `color-mix(in srgb, ${salaCor} 22%, var(--ed-surface-low))`,
        borderColor: `color-mix(in srgb, ${salaCor} 45%, var(--ed-outline-variant))`,
        color: "var(--ed-on-surface)",
    };
};

const getReservaTitle = (reserva: any) => {
    if (reserva?.tipo === "aula") {
        return reserva?.aula_titulo || "Aula";
    }
    return (
        reserva?.evento_nome ||
        reserva?.evento_descricao ||
        "Evento"
    );
};
</script>

<template>
    <div class="ed-grid-container flex-1 min-h-0 overflow-auto ed-scrollbar relative">
        <!-- Date Headers Sticky -->
        <div class="ed-grid-row ed-grid-header">
            <div class="ed-grid-corner ed-label-sm uppercase">
                Sala / Horário
            </div>
            <div
                v-for="day in weekDays"
                :key="day.toString()"
                class="ed-grid-day-head"
                :class="{ 'ed-grid-day-head--today': isSameDay(day, new Date()) }"
            >
                <div
                    class="ed-label-sm uppercase mb-1"
                    :style="{
                        color: isSameDay(day, new Date())
                            ? 'var(--ed-on-secondary-container)'
                            : 'var(--ed-on-surface-variant)',
                    }"
                >
                    {{ format(day, "EEE", { locale: ptBR }) }}
                </div>
                <div
                    class="ed-day-number tabular-nums"
                    :style="{
                        color: isSameDay(day, new Date())
                            ? 'var(--ed-secondary)'
                            : 'var(--ed-on-surface)',
                    }"
                >
                    {{ format(day, "dd/MM") }}
                </div>
            </div>
        </div>

        <!-- Loading State -->
        <div
            v-if="isLoading && !horarios.length"
            class="flex flex-col items-center justify-center gap-3 py-20"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando grade...
            </span>
        </div>

        <!-- Empty State -->
        <div
            v-else-if="!horarios.length"
            class="flex flex-col items-center justify-center gap-2 py-20 px-6 text-center"
        >
            <Icon
                name="ph:calendar-blank-bold"
                class="w-9 h-9 mb-1"
                style="color: var(--ed-outline)"
            />
            <p class="text-sm font-semibold">
                Nenhum horário disponível na grade
            </p>
            <p
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Cadastre salas e horários nas abas anteriores ou ajuste o filtro
            </p>
        </div>

        <!-- Grid Rows -->
        <template v-else>
            <div
                v-for="slot in horarios"
                :key="slot.slot_key"
                class="ed-grid-row ed-grid-body-row"
            >
                <!-- Left Header Sticky: Sala + Horário -->
                <div
                    class="ed-grid-sticky-slot"
                    :style="{
                        borderLeft: `4px solid ${slot.sala_cor || 'var(--ed-secondary)'}`,
                    }"
                >
                    <span
                        class="text-sm font-semibold mb-1 truncate"
                        style="color: var(--ed-on-surface)"
                    >
                        {{ slot.sala_nome }}
                    </span>
                    <span
                        class="ed-label-sm tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ slot.horario_total }}
                    </span>
                </div>

                <!-- Day Cells -->
                <div
                    v-for="day in weekDays"
                    :key="slot.slot_key + day.toString()"
                    class="ed-grid-cell-wrap"
                >
                    <button
                        type="button"
                        class="ed-grid-cell-btn group"
                        :class="
                            slot.is_intervalo
                                ? 'ed-grid-cell-btn--intervalo'
                                : 'ed-grid-cell-btn--clickable'
                        "
                        @click="handleCellClick(slot, day)"
                        @mouseenter="handleMouseEnter($event, slot, day)"
                        @mouseleave="handleMouseLeave"
                    >
                        <template v-if="getReservaForSlot(slot.slot_key, day)">
                            <div
                                class="ed-reserva-card"
                                :style="
                                    getReservaCardStyle(
                                        getReservaForSlot(slot.slot_key, day),
                                        slot,
                                    )
                                "
                            >
                                <div class="flex items-center gap-1.5 mb-1">
                                    <span
                                        class="ed-reserva-type ed-label-sm uppercase"
                                        :style="
                                            getTipoBadgeStyle(
                                                getReservaForSlot(
                                                    slot.slot_key,
                                                    day,
                                                ),
                                                slot,
                                            )
                                        "
                                    >
                                        {{
                                            getTipoLabel(
                                                getReservaForSlot(
                                                    slot.slot_key,
                                                    day,
                                                )?.tipo,
                                            )
                                        }}
                                    </span>
                                </div>
                                <span
                                    class="text-xs font-semibold w-full line-clamp-2 text-left leading-snug"
                                    style="color: var(--ed-on-surface)"
                                >
                                    {{
                                        getReservaTitle(
                                            getReservaForSlot(
                                                slot.slot_key,
                                                day,
                                            ),
                                        )
                                    }}
                                </span>
                                <span
                                    v-if="
                                        getReservaForSlot(slot.slot_key, day)
                                            ?.observacoes
                                    "
                                    class="text-[11px] text-left w-full truncate mt-0.5"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    {{
                                        getReservaForSlot(slot.slot_key, day)
                                            ?.observacoes
                                    }}
                                </span>
                            </div>
                        </template>

                        <template v-else-if="slot.is_intervalo">
                            <span
                                class="ed-intervalo-pill ed-label-sm uppercase"
                            >
                                Intervalo
                            </span>
                        </template>

                        <template v-else>
                            <span
                                class="ed-empty-plus ed-label-md opacity-0 group-hover:opacity-100 transition-opacity"
                            >
                                +
                            </span>
                        </template>
                    </button>
                </div>
            </div>
        </template>
    </div>

    <!-- Tooltip (com .ed-shell + data-ed-theme para resolver --ed-* fora da árvore principal) -->
    <Teleport to="body">
        <div
            v-if="hoveredInfo"
            class="ed-shell ed-grid-tooltip fixed z-50 p-4 w-72 pointer-events-none"
            :data-ed-theme="themeAttr"
            :style="{ top: `${tooltipPos.y}px`, left: `${tooltipPos.x}px` }"
        >
            <div
                class="flex items-center gap-2 mb-2.5 pb-2 border-b"
                style="border-color: var(--ed-outline-variant)"
            >
                <span
                    class="w-1.5 h-4 rounded-sm shrink-0"
                    :style="{
                        backgroundColor:
                            hoveredInfo.tipo === 'aula'
                                ? 'var(--ed-border-strong)'
                                : hoveredSlotCor || 'var(--ed-secondary)',
                    }"
                />
                <span
                    class="ed-label-sm uppercase font-semibold"
                    style="color: var(--ed-secondary)"
                >
                    {{ getTipoLabel(hoveredInfo.tipo) }}
                </span>
            </div>

            <h4
                class="text-sm font-semibold mb-2 leading-snug"
                style="color: var(--ed-on-surface)"
            >
                {{ getReservaTitle(hoveredInfo) }}
            </h4>

            <div
                v-if="hoveredInfo.docente_nome"
                class="flex items-center gap-1.5 mb-1.5"
            >
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Prof:
                </span>
                <span class="text-xs" style="color: var(--ed-on-surface)">
                    {{ hoveredInfo.docente_nome }}
                </span>
            </div>

            <div
                v-if="hoveredInfo.observacoes"
                class="ed-tooltip-obs text-xs leading-relaxed mt-2"
            >
                {{ hoveredInfo.observacoes }}
            </div>
        </div>
    </Teleport>
</template>

<style scoped>
.ed-grid-container {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    min-height: 360px;
    max-height: 72vh;
}

@media (min-width: 1024px) {
    .ed-grid-container {
        max-height: none;
    }
}

.ed-grid-row {
    display: grid;
    grid-template-columns: 140px repeat(7, minmax(136px, 1fr));
}

@media (min-width: 768px) {
    .ed-grid-row {
        grid-template-columns: 200px repeat(7, minmax(140px, 1fr));
    }
}

.ed-grid-header {
    position: sticky;
    top: 0;
    z-index: 20;
    background-color: var(--ed-surface-low);
    border-bottom: 1px solid var(--ed-border-strong);
}

.ed-grid-corner {
    position: sticky;
    left: 0;
    z-index: 30;
    padding: 14px 12px;
    display: flex;
    flex-direction: column;
    justify-content: center;
    align-items: center;
    text-align: center;
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    border-right: 1px solid var(--ed-border-strong);
}

.ed-grid-day-head {
    padding: 12px 10px;
    text-align: center;
    border-right: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-grid-day-head:last-child {
    border-right: none;
}

.ed-grid-day-head--today {
    background-color: var(--ed-secondary-container);
}

.ed-day-number {
    font-family: var(--ed-font-display);
    font-size: 20px;
    line-height: 24px;
    font-weight: 700;
}

.ed-grid-body-row {
    border-bottom: 1px solid var(--ed-outline-variant);
    transition: background-color 100ms ease-out;
}

.ed-grid-body-row:last-child {
    border-bottom: none;
}

.ed-grid-body-row:hover {
    background-color: var(--ed-surface-low);
}

.ed-grid-sticky-slot {
    position: sticky;
    left: 0;
    z-index: 10;
    background-color: var(--ed-card-bg);
    border-right: 1px solid var(--ed-outline-variant);
    padding: 14px 14px;
    display: flex;
    flex-direction: column;
    justify-content: center;
    min-width: 0;
}

.ed-grid-cell-wrap {
    border-right: 1px solid var(--ed-outline-variant);
    padding: 4px;
    min-height: 84px;
    position: relative;
}

.ed-grid-cell-wrap:last-child {
    border-right: none;
}

.ed-grid-cell-btn {
    width: 100%;
    min-height: 80px;
    height: 100%;
    border-radius: 4px;
    border: none;
    background: transparent;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 4px;
    position: relative;
    transition: background-color 100ms ease-out;
}

.ed-grid-cell-btn--clickable {
    cursor: pointer;
}

.ed-grid-cell-btn--clickable:hover {
    background-color: var(--ed-surface-container);
}

.ed-grid-cell-btn--intervalo {
    cursor: default;
    background-color: var(--ed-surface-low);
}

.ed-reserva-card {
    position: absolute;
    inset: 2px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    border-left-width: 4px;
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    justify-content: center;
    padding: 6px 10px;
    overflow: hidden;
    text-align: left;
}

.ed-reserva-type {
    padding: 1px 6px;
    border-radius: 2px;
    border: 1px solid transparent;
    font-size: 9px;
    line-height: 13px;
}

.ed-intervalo-pill {
    padding: 3px 8px;
    border-radius: 2px;
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    font-size: 10px;
}

.ed-empty-plus {
    color: var(--ed-on-surface-variant);
}

.ed-grid-tooltip {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-border-strong);
    border-radius: 4px;
    box-shadow: 0 12px 30px rgba(0, 0, 0, 0.2);
}

.ed-tooltip-obs {
    padding: 8px 10px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
}
</style>
