<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import { startOfWeek, addWeeks, subWeeks, format, addDays } from "date-fns";
import { useCalendarioSalas } from "~/composables/calendario-salas/useCalendarioSalas";
import { useSalasDashboard } from "~/composables/calendario-salas/useSalasDashboard";
import { useCalendarioCore } from "~/composables/calendario/useCalendarioCore";
import { useToast } from "~/composables/useToast";
import CalendarioGrid from "~/components/calendario-salas/CalendarioGrid.vue";
import CalendarioSalasTabSalas from "~/components/calendario-salas/CalendarioSalasTabSalas.vue";
import CalendarioSalasTabHorarios from "~/components/calendario-salas/CalendarioSalasTabHorarios.vue";
import CalendarioReservaModal from "~/components/calendario-salas/ModalReservaSala.vue";
import SalasDashboardSidebar from "~/components/calendario-salas/SalasDashboardSidebar.vue";

definePageMeta({
    layout: false,
});

const { showToast } = useToast();
const { garantirEntidade } = useCalendarioCore();
const idEntidade = ref("");
const isEntityReady = ref(false);
const entityError = ref<string | null>(null);

const {
    horarios,
    reservas,
    isLoadingHorarios,
    isLoadingReservas,
    availableSalas,
    fetchHorarios,
    fetchReservas,
    getReservaForSlot,
} = useCalendarioSalas();

const dashboard = useSalasDashboard();

// ── Tabs ──
const tabs = [
    { key: "salas", label: "Salas" },
    { key: "horarios", label: "Horários" },
    { key: "calendario", label: "Calendário" },
];
const activeTab = ref("salas");

function setActiveTab(tab: string) {
    activeTab.value = tab;
}

// ── UI State ──
const currentDate = ref(new Date());
const selectedSala = ref<string>("all");
const dateInput = ref<HTMLInputElement | null>(null);

const weekDays = computed(() => {
    const start = startOfWeek(currentDate.value, { weekStartsOn: 1 });
    return Array.from({ length: 7 }).map((_, i) => addDays(start, i));
});

const weekRange = computed(() => {
    const start = weekDays.value[0]
        ? format(weekDays.value[0], "yyyy-MM-dd")
        : "";
    const end = weekDays.value[6]
        ? format(weekDays.value[6], "yyyy-MM-dd")
        : "";
    return `${start}|${end}`;
});

const salaDropdownOptions = computed(() => [
    { value: "all", label: "Todas as Salas" },
    ...availableSalas.value.map((s: string) => ({ value: s, label: s })),
]);

const filteredHorarios = computed(() => {
    if (selectedSala.value === "all") return horarios.value;
    return horarios.value.filter(
        (h: any) => h.sala_nome === selectedSala.value,
    );
});

// ── Modal State ──
const showReservationModal = ref(false);
const selectedSlot = ref<any>(null);
const selectedDay = ref(new Date());
const selectedExistingReserva = ref<any>(null);

// ── Handlers ──
const navigateWeek = (direction: "prev" | "next" | "today") => {
    if (direction === "today") currentDate.value = new Date();
    else if (direction === "next")
        currentDate.value = addWeeks(currentDate.value, 1);
    else currentDate.value = subWeeks(currentDate.value, 1);
};

const openDatePicker = () => {
    const input = dateInput.value;
    if (!input) return;
    if (typeof input.showPicker === "function") {
        input.showPicker();
    } else {
        input.click();
    }
};

const handleDateInput = (event: Event) => {
    const val = (event.target as HTMLInputElement).value;
    if (!val) return;
    const parsed = new Date(`${val}T12:00:00`);
    if (!Number.isNaN(parsed.getTime())) {
        currentDate.value = parsed;
    }
};

const handleCellClick = (slot: any, day: Date) => {
    const reserva = getReservaForSlot(slot.slot_key, day);

    selectedSlot.value = slot;
    selectedDay.value = day;
    selectedExistingReserva.value = reserva || null;
    showReservationModal.value = true;
};

const fetchDashboardWrapper = () => {
    const start = weekDays.value[0]
        ? format(weekDays.value[0], "yyyy-MM-dd")
        : undefined;
    const end = weekDays.value[6]
        ? format(weekDays.value[6], "yyyy-MM-dd")
        : undefined;
    void dashboard.fetchDashboard(start, end);
};

const fetchReservasWrapper = () => {
    if (!idEntidade.value || !weekDays.value.length) return;
    const start = format(weekDays.value[0]!, "yyyy-MM-dd");
    const end = format(weekDays.value[6]!, "yyyy-MM-dd");

    fetchReservas(idEntidade.value, start, end).catch((e: any) => {
        showToast("Erro ao carregar reservas: " + e.message, { type: "error" });
    });
};

const handleStructureRefresh = async () => {
    if (!idEntidade.value) return;
    try {
        await fetchHorarios(idEntidade.value);
        if (
            selectedSala.value !== "all" &&
            !availableSalas.value.includes(selectedSala.value)
        ) {
            selectedSala.value = "all";
        }
    } catch (e: any) {
        showToast("Erro ao atualizar horários: " + e.message, {
            type: "error",
        });
    }
    fetchDashboardWrapper();
    if (activeTab.value === "calendario") {
        fetchReservasWrapper();
    }
};

const handleReservaRefresh = () => {
    fetchReservasWrapper();
    fetchDashboardWrapper();
};

// ── Lifecycle ──
onMounted(async () => {
    try {
        idEntidade.value = await garantirEntidade();
        isEntityReady.value = true;
        fetchDashboardWrapper();
        await fetchHorarios(idEntidade.value);
    } catch (e: any) {
        if (!isEntityReady.value) {
            entityError.value =
                e?.message || "Não foi possível carregar a entidade.";
        }
        showToast("Erro ao carregar horários: " + e.message, { type: "error" });
    }
    if (activeTab.value === "calendario" && isEntityReady.value) {
        fetchReservasWrapper();
    }
});

watch(weekRange, () => {
    if (!isEntityReady.value) return;
    fetchDashboardWrapper();
    if (activeTab.value === "calendario") {
        fetchReservasWrapper();
    }
});

watch(activeTab, (tab) => {
    if (tab === "calendario" && isEntityReady.value && horarios.value.length > 0) {
        fetchReservasWrapper();
    }
});
</script>

<template>
    <NuxtLayout name="base-02">
        <template #header-tabs>
            <EdTabs
                :modelValue="activeTab"
                :options="tabs"
                ariaLabel="Seções do calendário de salas"
                @update:modelValue="setActiveTab"
            />
        </template>

        <template #default>
            <!-- Loading Entidade -->
            <div
                v-if="!isEntityReady && !entityError"
                class="flex-1 flex flex-col items-center justify-center gap-3 py-20"
            >
                <div class="ed-spinner" />
                <p
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Carregando entidade...
                </p>
            </div>

            <!-- Erro Entidade -->
            <div
                v-else-if="entityError"
                class="ed-empty-box flex-1 justify-center"
            >
                <Icon
                    name="ph:warning-circle-bold"
                    class="w-10 h-10 mb-3"
                    style="color: var(--ed-error)"
                />
                <p class="text-base font-semibold">
                    Não foi possível iniciar o módulo
                </p>
                <p
                    class="ed-label-sm uppercase mt-1"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ entityError }}
                </p>
            </div>

            <template v-else>
                <!-- ═══ ABA: SALAS ═══ -->
                <div
                    v-if="activeTab === 'salas'"
                    class="ed-salas-workspace ed-scrollbar"
                >
                    <CalendarioSalasTabSalas
                        :idEntidade="idEntidade"
                        @refresh="handleStructureRefresh"
                    />
                </div>

                <!-- ═══ ABA: HORÁRIOS ═══ -->
                <div
                    v-else-if="activeTab === 'horarios'"
                    class="ed-salas-workspace ed-scrollbar"
                >
                    <CalendarioSalasTabHorarios
                        :idEntidade="idEntidade"
                        @refresh="handleStructureRefresh"
                    />
                </div>

                <!-- ═══ ABA: CALENDÁRIO ═══ -->
                <template v-else-if="activeTab === 'calendario'">
                    <!-- Barra superior editorial compacta -->
                    <section
                        aria-label="Controles da agenda semanal"
                        class="ed-cal-toolbar shrink-0"
                    >
                        <div class="ed-cal-controls">
                            <!-- Filtro de Sala -->
                            <div class="ed-cal-filter-cell">
                                <EdDropdown
                                    v-model="selectedSala"
                                    :options="salaDropdownOptions"
                                    placeholder="Todas as Salas"
                                    ariaLabel="Filtrar por sala"
                                    variant="inline"
                                />
                            </div>

                            <!-- Seletor de Data -->
                            <div class="ed-cal-date-cell relative">
                                <input
                                    ref="dateInput"
                                    type="date"
                                    :value="format(currentDate, 'yyyy-MM-dd')"
                                    class="sr-only"
                                    aria-label="Escolher data"
                                    @input="handleDateInput"
                                />
                                <button
                                    type="button"
                                    class="ed-date-btn ed-label-md uppercase tabular-nums"
                                    @click="openDatePicker"
                                >
                                    <Icon
                                        name="ph:calendar-blank-bold"
                                        class="w-4 h-4 shrink-0"
                                        style="color: var(--ed-secondary)"
                                    />
                                    <span>
                                        {{ format(currentDate, "dd/MM/yyyy") }}
                                    </span>
                                </button>
                            </div>

                            <!-- Navegação Semanal -->
                            <div class="ed-week-nav">
                                <button
                                    type="button"
                                    class="ed-week-nav-btn"
                                    title="Semana anterior"
                                    aria-label="Semana anterior"
                                    @click="navigateWeek('prev')"
                                >
                                    <Icon
                                        name="ph:caret-left-bold"
                                        class="w-4 h-4"
                                    />
                                </button>
                                <button
                                    type="button"
                                    class="ed-week-nav-today ed-label-sm uppercase"
                                    @click="navigateWeek('today')"
                                >
                                    Hoje
                                </button>
                                <button
                                    type="button"
                                    class="ed-week-nav-btn"
                                    title="Próxima semana"
                                    aria-label="Próxima semana"
                                    @click="navigateWeek('next')"
                                >
                                    <Icon
                                        name="ph:caret-right-bold"
                                        class="w-4 h-4"
                                    />
                                </button>
                            </div>
                        </div>

                        <div
                            v-if="weekDays.length === 7"
                            class="hidden xl:flex items-center gap-2 px-4 ed-label-sm uppercase tabular-nums shrink-0"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            <span>SEMANA</span>
                            <span style="color: var(--ed-on-surface)">
                                {{ format(weekDays[0]!, "dd/MM") }} —
                                {{ format(weekDays[6]!, "dd/MM") }}
                            </span>
                        </div>
                    </section>

                    <!-- Grid -->
                    <CalendarioGrid
                        v-if="!isLoadingHorarios"
                        :horarios="filteredHorarios"
                        :week-days="weekDays"
                        :reservas="reservas"
                        :is-loading="isLoadingReservas"
                        @cell-click="handleCellClick"
                    />
                    <div
                        v-else
                        class="flex-1 flex flex-col items-center justify-center gap-3 py-16"
                    >
                        <div class="ed-spinner" />
                        <p
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Carregando salas...
                        </p>
                    </div>
                </template>

                <!-- Modal Reserva (dentro do NuxtLayout para herdar .ed-shell e --ed-*) -->
                <CalendarioReservaModal
                    v-model="showReservationModal"
                    :slotData="selectedSlot"
                    :day="selectedDay"
                    :existingReserva="selectedExistingReserva"
                    :allHorarios="horarios"
                    :allReservas="reservas"
                    :idEntidade="idEntidade"
                    @refresh="handleReservaRefresh"
                />
            </template>
        </template>

        <template #sidebar>
            <SalasDashboardSidebar :dashboard="dashboard" />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-salas-workspace {
    display: flex;
    flex-direction: column;
    flex: 1 1 0%;
    min-width: 0;
    min-height: 0;
    overflow-y: auto;
    padding-right: 2px;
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

.ed-cal-toolbar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    position: relative;
    z-index: 25;
}

.ed-cal-controls {
    display: flex;
    flex-wrap: wrap;
    align-items: stretch;
    flex: 1;
    min-width: 0;
}

.ed-cal-filter-cell {
    width: 100%;
    border-bottom: 1px solid var(--ed-outline-variant);
}

@media (min-width: 768px) {
    .ed-cal-filter-cell {
        width: 240px;
        border-bottom: none;
        border-right: 1px solid var(--ed-outline-variant);
    }
}

.ed-cal-date-cell {
    flex: 1 1 auto;
    border-right: 1px solid var(--ed-outline-variant);
}

@media (min-width: 768px) {
    .ed-cal-date-cell {
        flex: 0 0 auto;
    }
}

.ed-date-btn {
    width: 100%;
    height: 100%;
    min-height: 40px;
    padding: 8px 14px;
    border: none;
    background: transparent;
    color: var(--ed-on-surface);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    cursor: pointer;
    transition: background-color 100ms ease-out;
}

.ed-date-btn:hover {
    background-color: var(--ed-surface-low);
}

.ed-week-nav {
    display: inline-flex;
    align-items: stretch;
    min-height: 40px;
}

@media (min-width: 768px) {
    .ed-week-nav {
        border-right: 1px solid var(--ed-outline-variant);
    }
}

.ed-week-nav-btn {
    padding: 0 12px;
    border: none;
    background: transparent;
    color: var(--ed-on-surface-variant);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    transition: background-color 100ms ease-out, color 100ms ease-out;
}

.ed-week-nav-btn:hover {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
}

.ed-week-nav-today {
    padding: 0 14px;
    border: none;
    border-left: 1px solid var(--ed-outline-variant);
    border-right: 1px solid var(--ed-outline-variant);
    background: transparent;
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: background-color 100ms ease-out;
}

.ed-week-nav-today:hover {
    background-color: var(--ed-surface-container);
}
</style>
