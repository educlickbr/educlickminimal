<script setup lang="ts">
import { onMounted, ref } from "vue";
import { useCalendarioSalas } from "~/composables/calendario-salas/useCalendarioSalas";
import { useToast } from "~/composables/useToast";

const props = defineProps<{
    idEntidade: string;
}>();

const emit = defineEmits<{
    (e: "refresh"): void;
}>();

const { fetchHorariosLista, saveHorario, deleteHorario } = useCalendarioSalas();
const { showToast } = useToast();

const horarios = ref<any[]>([]);
const isLoading = ref(false);
const showModal = ref(false);
const editingHorario = ref<any>(null);
const formIndice = ref(1);
const formTurno = ref("Matutino");
const formHoraIni = ref("07:30");
const formHoraFim = ref("08:20");
const formIsIntervalo = ref(false);
const isSaving = ref(false);

const showConfirmDelete = ref(false);
const horarioToDelete = ref<any>(null);
const isDeleting = ref(false);

const turnoOptions = [
    { value: "Matutino", label: "Matutino" },
    { value: "Vespertino", label: "Vespertino" },
    { value: "Noturno", label: "Noturno" },
];

const loadHorarios = async () => {
    isLoading.value = true;
    try {
        horarios.value = (await fetchHorariosLista(props.idEntidade)) || [];
    } catch (e: any) {
        showToast("Erro ao carregar horários: " + e.message, { type: "error" });
    } finally {
        isLoading.value = false;
    }
};

const openNew = () => {
    editingHorario.value = null;
    formIndice.value = horarios.value.length + 1;
    formTurno.value = "Matutino";
    formHoraIni.value = "07:30";
    formHoraFim.value = "08:20";
    formIsIntervalo.value = false;
    showModal.value = true;
};

const openEdit = (h: any) => {
    editingHorario.value = h;
    formIndice.value = Number(h.indice || 1);
    formTurno.value = h.nome_turno || "Matutino";
    formHoraIni.value = h.hora_ini?.substring(0, 5) || "07:30";
    formHoraFim.value = h.hora_fim?.substring(0, 5) || "08:20";
    formIsIntervalo.value = Boolean(h.is_intervalo);
    showModal.value = true;
};

const save = async () => {
    if (!formHoraIni.value || !formHoraFim.value) return;
    isSaving.value = true;
    try {
        await saveHorario({
            id: editingHorario.value?.id || null,
            id_entidade: props.idEntidade,
            indice: Number(formIndice.value) || 1,
            nome_turno: formTurno.value,
            hora_ini: formHoraIni.value,
            hora_fim: formHoraFim.value,
            is_intervalo: formIsIntervalo.value,
        });
        showModal.value = false;
        await loadHorarios();
        emit("refresh");
        showToast(
            editingHorario.value
                ? "Horário atualizado com sucesso"
                : "Horário cadastrado com sucesso",
            { type: "success" },
        );
    } catch (e: any) {
        showToast("Erro ao salvar horário: " + e.message, { type: "error" });
    } finally {
        isSaving.value = false;
    }
};

const requestDelete = (h: any) => {
    horarioToDelete.value = h;
    showConfirmDelete.value = true;
};

const confirmDelete = async () => {
    if (!horarioToDelete.value?.id) return;
    isDeleting.value = true;
    try {
        await deleteHorario(horarioToDelete.value.id);
        showConfirmDelete.value = false;
        horarioToDelete.value = null;
        await loadHorarios();
        emit("refresh");
        showToast("Horário excluído com sucesso", { type: "info" });
    } catch (e: any) {
        showToast("Erro ao excluir horário: " + e.message, { type: "error" });
    } finally {
        isDeleting.value = false;
    }
};

defineExpose({ openNew });

onMounted(loadHorarios);
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Toolbar / Section Header -->
        <div
            class="flex items-center justify-between gap-3 pb-3 border-b flex-wrap"
            style="border-color: var(--ed-outline-variant)"
        >
            <div class="flex items-center gap-3 flex-wrap">
                <span
                    class="ed-label-md uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Grade de Horários
                </span>
                <span
                    class="ed-label-sm uppercase tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{
                        isLoading
                            ? "CARREGANDO..."
                            : `${horarios.length} HORÁRIO(S)`
                    }}
                </span>
            </div>

            <button
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="openNew"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Novo Horário</span>
            </button>
        </div>

        <!-- Info Banner -->
        <div
            class="ed-info-banner flex items-center justify-between gap-3 flex-wrap"
        >
            <div class="flex items-center gap-2.5 min-w-0">
                <Icon
                    name="ph:info-bold"
                    class="w-4 h-4 shrink-0"
                    style="color: var(--ed-secondary)"
                />
                <p
                    class="text-xs leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Horários globais valem para <strong>todas</strong> as salas.
                </p>
            </div>
        </div>

        <!-- Loading -->
        <div
            v-if="isLoading"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando horários...
            </span>
        </div>

        <!-- Empty -->
        <div v-else-if="horarios.length === 0" class="ed-empty-box">
            <Icon
                name="ph:clock-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhum horário cadastrado</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Configure os horários e intervalos da grade semanal
            </p>
            <button
                type="button"
                class="ed-btn-primary mt-5 inline-flex items-center gap-2 px-5 py-2.5"
                @click="openNew"
            >
                <Icon name="ph:plus-bold" class="w-4 h-4" />
                <span>Criar Primeiro Horário</span>
            </button>
        </div>

        <!-- Grid -->
        <div v-else class="grid grid-cols-1 md:grid-cols-2 gap-4">
            <article
                v-for="h in horarios"
                :key="h.id"
                class="ed-horario-card"
                @click="openEdit(h)"
            >
                <div class="flex items-center justify-between gap-3">
                    <div class="flex items-center gap-3 min-w-0 flex-1">
                        <div
                            class="ed-horario-badge tabular-nums"
                            :class="{
                                'ed-horario-badge--intervalo': h.is_intervalo,
                            }"
                        >
                            {{ h.indice }}
                        </div>

                        <div class="flex flex-col gap-1 min-w-0 flex-1">
                            <div class="flex items-center gap-2 flex-wrap">
                                <h3 class="text-base font-semibold leading-snug">
                                    {{ h.nome_turno }}
                                </h3>
                                <EdStatusPill
                                    v-if="h.is_intervalo"
                                    label="Intervalo"
                                    variant="warning"
                                />
                                <span
                                    class="ed-slot-pill ed-label-sm uppercase tabular-nums"
                                >
                                    slot #{{ h.indice }}
                                </span>
                            </div>
                            <p
                                class="ed-label-sm tabular-nums"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ h.hora_ini?.substring(0, 5) }} —
                                {{ h.hora_fim?.substring(0, 5) }}
                            </p>
                        </div>
                    </div>

                    <div class="flex items-center gap-1.5 shrink-0" @click.stop>
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Editar"
                            aria-label="Editar horário"
                            @click="openEdit(h)"
                        >
                            <Icon
                                name="ph:pencil-simple-bold"
                                class="w-3.5 h-3.5"
                            />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn ed-mini-btn--danger"
                            title="Excluir"
                            aria-label="Excluir horário"
                            @click="requestDelete(h)"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </div>
            </article>
        </div>

        <!-- Modal Criar / Editar Horário -->
        <EdModal
            :modelValue="showModal"
            :title="editingHorario ? 'Editar Horário' : 'Novo Horário'"
            eyebrow="CALENDÁRIO DE SALAS • HORÁRIOS"
            subtitle="Grade de turnos e horários"
            size="md"
            closeButtonClass="ds-modal-close-btn"
            @update:modelValue="showModal = $event"
        >
            <form
                id="form-horario"
                class="flex flex-col gap-5"
                @submit.prevent="save"
            >
                <section class="flex flex-col gap-3">
                    <div class="ed-section-head">
                        <h3 class="ed-label-md uppercase">01 / TURNO E ORDEM</h3>
                    </div>

                    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                        <label class="ed-field-group">
                            <span class="ed-field-label ed-label-sm uppercase">
                                ÍNDICE *
                            </span>
                            <input
                                v-model.number="formIndice"
                                type="number"
                                min="1"
                                required
                                class="ed-input tabular-nums"
                            />
                        </label>

                        <div class="ed-field-group">
                            <span class="ed-field-label ed-label-sm uppercase">
                                TURNO *
                            </span>
                            <EdDropdown
                                v-model="formTurno"
                                :options="turnoOptions"
                                ariaLabel="Turno"
                                variant="outlined"
                            />
                        </div>
                    </div>
                </section>

                <section class="flex flex-col gap-3">
                    <div class="ed-section-head">
                        <h3 class="ed-label-md uppercase">
                            02 / JANELA E TIPO DE SLOT
                        </h3>
                    </div>

                    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                        <label class="ed-field-group">
                            <span class="ed-field-label ed-label-sm uppercase">
                                HORA INÍCIO *
                            </span>
                            <input
                                v-model="formHoraIni"
                                type="time"
                                required
                                class="ed-input tabular-nums"
                            />
                        </label>

                        <label class="ed-field-group">
                            <span class="ed-field-label ed-label-sm uppercase">
                                HORA FIM *
                            </span>
                            <input
                                v-model="formHoraFim"
                                type="time"
                                required
                                class="ed-input tabular-nums"
                            />
                        </label>
                    </div>

                    <label
                        class="ed-check-card"
                        :class="{ 'ed-check-card--active': formIsIntervalo }"
                    >
                        <input
                            v-model="formIsIntervalo"
                            type="checkbox"
                            class="ed-checkbox shrink-0"
                        />
                        <div class="flex flex-col gap-0.5 min-w-0">
                            <span class="text-sm font-semibold">
                                É intervalo
                            </span>
                            <span class="ed-check-hint text-xs leading-relaxed">
                                Almoço, jantar, pausa — não gera células clicáveis
                                no grid
                            </span>
                        </div>
                    </label>
                </section>
            </form>

            <template #footer>
                <div class="flex items-center justify-end gap-2.5 w-full">
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        :disabled="isSaving"
                        @click="showModal = false"
                    >
                        Cancelar
                    </button>
                    <button
                        type="submit"
                        form="form-horario"
                        class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                        :disabled="isSaving || !formHoraIni || !formHoraFim"
                    >
                        <span v-if="isSaving" class="ed-btn-spinner" />
                        <span>{{ isSaving ? "Salvando..." : "Salvar" }}</span>
                    </button>
                </div>
            </template>
        </EdModal>

        <!-- Modal Confirmação Exclusão -->
        <EdModal
            :modelValue="showConfirmDelete"
            title="Excluir Horário"
            eyebrow="AÇÃO IRREVERSÍVEL • CONFIRMAÇÃO"
            eyebrowTone="error"
            size="sm"
            closeButtonClass="ds-modal-close-btn"
            @update:modelValue="showConfirmDelete = $event"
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
                        Tem certeza que deseja excluir o horário
                        <strong>
                            {{ horarioToDelete?.nome_turno }} ({{
                                horarioToDelete?.hora_ini?.substring(0, 5)
                            }}
                            — {{ horarioToDelete?.hora_fim?.substring(0, 5) }})
                        </strong>
                        ?
                    </p>
                </div>
            </div>

            <template #footer>
                <div class="flex items-center justify-end gap-2.5 w-full">
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        :disabled="isDeleting"
                        @click="showConfirmDelete = false"
                    >
                        Cancelar
                    </button>
                    <button
                        type="button"
                        class="ed-btn-danger px-5 py-2 inline-flex items-center gap-2"
                        :disabled="isDeleting"
                        @click="confirmDelete"
                    >
                        <span v-if="isDeleting" class="ed-btn-spinner" />
                        <span>{{ isDeleting ? "Excluindo..." : "Excluir" }}</span>
                    </button>
                </div>
            </template>
        </EdModal>
    </div>
</template>

<style scoped>
.ed-info-banner {
    padding: 12px 16px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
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

.ed-horario-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 16px 18px;
    min-width: 0;
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-horario-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-horario-badge {
    width: 40px;
    height: 40px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    font-family: var(--ed-font-display);
    font-weight: 700;
    font-size: 16px;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-horario-badge--intervalo {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border-color: var(--ed-warning);
}

.ed-slot-pill {
    padding: 2px 7px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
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
    transition: border-color 100ms ease-out, color 100ms ease-out,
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

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}

.ed-check-card {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-check-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-check-card--active {
    border-color: var(--ed-warning);
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.ed-check-hint {
    color: var(--ed-on-surface-variant);
}

.ed-check-card--active .ed-check-hint {
    color: var(--ed-on-warning-container);
    opacity: 0.9;
}

.ed-checkbox {
    margin-top: 2px;
    width: 16px;
    height: 16px;
    accent-color: var(--ed-secondary);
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
    animation: edHorSpin 0.8s linear infinite;
}

@keyframes edHorSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
