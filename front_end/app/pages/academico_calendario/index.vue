<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import CalendarioDashboardSidebar from "~/components/calendario/CalendarioDashboardSidebar.vue";
import { useCalendarioCore } from "~/composables/calendario/useCalendarioCore";
import { useCalendarioFeriados } from "~/composables/calendario/useCalendarioFeriados";
import { useCalendarioEventos } from "~/composables/calendario/useCalendarioEventos";
import { useCalendarioCalendario } from "~/composables/calendario/useCalendarioCalendario";
import { useCalendarioDashboard } from "~/composables/calendario/useCalendarioDashboard";
import { useToast } from "~/composables/useToast";

definePageMeta({ layout: false });

const tabs = [
    { key: "feriados", label: "Feriados" },
    { key: "eventos", label: "Eventos" },
    { key: "calendario", label: "Calendário" },
];
const route = useRoute();
const router = useRouter();
const initialTab =
    typeof route.query.tab === "string" &&
    tabs.some((t) => t.key === route.query.tab)
        ? route.query.tab
        : "feriados";
const activeTab = ref(initialTab);

function setActiveTab(k: string) {
    activeTab.value = k;
    router.replace({ query: { ...route.query, tab: k } });
}

const core = useCalendarioCore();
const idEntidade = computed(() => core.getEntidadeAtivaId());
const toast = useToast();

const currentYear = new Date().getUTCFullYear();
const selectedYear = ref(currentYear);
const availableYears = computed(() => [
    currentYear - 1,
    currentYear,
    currentYear + 1,
    currentYear + 2,
]);

const mobileYearOptions = computed(() =>
    availableYears.value.map((y) => ({
        value: String(y),
        label: `ANO ${y}`,
    })),
);

function onMobileYearChange(val: string) {
    const parsed = Number(val);
    if (!Number.isNaN(parsed) && parsed > 0) {
        selectedYear.value = parsed;
    }
}

// ── Composables ─────────────────────────────────────────
const feriadosCtx = useCalendarioFeriados({
    getEntidadeAtivaId: core.getEntidadeAtivaId,
    toast,
    selectedYear: () => selectedYear.value,
});
const eventosCtx = useCalendarioEventos({
    getEntidadeAtivaId: core.getEntidadeAtivaId,
    toast,
    selectedYear: () => selectedYear.value,
});
const calendarioCtx = useCalendarioCalendario({
    getEntidadeAtivaId: core.getEntidadeAtivaId,
    garantirEntidade: core.garantirEntidade,
    toast,
});
const dashboard = useCalendarioDashboard(core);

function refreshDashboard() {
    return dashboard.fetchDashboard({
        ano: selectedYear.value,
        idPrograma: calendarioCtx.selectedProgramaId.value,
    });
}

async function loadTab(tab: string) {
    if (tab === "feriados") await feriadosCtx.fetchFeriados();
    else if (tab === "eventos") await eventosCtx.fetchEventos();
    else if (tab === "calendario") await calendarioCtx.fetchProgramas();
}

// ── Init / Watch ────────────────────────────────────────
onMounted(async () => {
    const q = typeof route.query.tab === "string" ? route.query.tab : null;
    if (q && tabs.some((t) => t.key === q)) activeTab.value = q;
    try {
        await core.garantirEntidade();
    } catch {
        // BFFs resolvem entidade via sessão quando aplicável
    }
    void refreshDashboard();
    await loadTab(activeTab.value);
});

watch(
    () => route.query.tab,
    (q) => {
        if (typeof q === "string" && tabs.some((t) => t.key === q)) {
            activeTab.value = q;
        }
    },
);

watch(activeTab, (val) => {
    void loadTab(val);
});

watch(selectedYear, () => {
    if (activeTab.value === "feriados") void feriadosCtx.fetchFeriados();
    else if (activeTab.value === "eventos") void eventosCtx.fetchEventos();
    void refreshDashboard();
});

watch(
    () => calendarioCtx.selectedProgramaId.value,
    () => {
        void refreshDashboard();
    },
);
</script>

<template>
    <NuxtLayout name="base-02">
        <template #header-tabs>
            <EdTabs
                :modelValue="activeTab"
                :options="tabs"
                ariaLabel="Seções do calendário acadêmico"
                @update:modelValue="setActiveTab"
            />
        </template>

        <template #default>
            <!-- Barra de ano e ação primária sempre visível no workspace principal (desktop e mobile) -->
            <div
                v-if="activeTab !== 'calendario'"
                class="flex flex-wrap items-center justify-between gap-3 pb-3 border-b shrink-0"
                style="border-color: var(--ed-outline-variant)"
            >
                <div class="flex items-center gap-3 flex-wrap">
                    <div class="w-36 shrink-0">
                        <EdDropdown
                            :modelValue="String(selectedYear)"
                            :options="mobileYearOptions"
                            ariaLabel="Selecionar ano de referência"
                            variant="outlined"
                            @update:modelValue="onMobileYearChange"
                        />
                    </div>
                    <span
                        class="ed-label-sm uppercase tabular-nums hidden sm:inline"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{
                            activeTab === "feriados"
                                ? `${feriadosCtx.feriados.value.length} FERIADO(S)`
                                : `${eventosCtx.eventos.value.length} EVENTO(S)`
                        }}
                    </span>
                </div>

                <button
                    v-if="activeTab === 'feriados'"
                    type="button"
                    class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                    @click="feriadosCtx.openNovo()"
                >
                    <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                    <span>Novo Feriado</span>
                </button>
                <button
                    v-else-if="activeTab === 'eventos'"
                    type="button"
                    class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                    @click="eventosCtx.openNovo()"
                >
                    <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                    <span>Novo Evento</span>
                </button>
            </div>

            <!-- Área principal rolável interna no desktop -->
            <div class="ed-calendario-workspace ed-scrollbar">
                <CalendarioTabFeriados
                    v-if="activeTab === 'feriados'"
                    :ctx="feriadosCtx"
                    :idEntidade="idEntidade"
                    @mutated="refreshDashboard"
                />
                <CalendarioTabEventos
                    v-if="activeTab === 'eventos'"
                    :ctx="eventosCtx"
                    :idEntidade="idEntidade"
                    @mutated="refreshDashboard"
                />
                <CalendarioTabCalendario
                    v-if="activeTab === 'calendario'"
                    :ctx="calendarioCtx"
                    :idEntidade="idEntidade"
                    @mutated="refreshDashboard"
                />
            </div>
        </template>

        <template #sidebar>
            <CalendarioDashboardSidebar
                :dashboard="dashboard"
                :selectedYear="selectedYear"
            />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-calendario-workspace {
    display: flex;
    flex-direction: column;
    flex: 1 1 0%;
    min-width: 0;
    min-height: 0;
    padding-right: 2px;
}

@media (min-width: 1024px) {
    .ed-calendario-workspace {
        overflow-y: auto;
    }
}
</style>
