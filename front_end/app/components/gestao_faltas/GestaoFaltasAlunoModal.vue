<script setup lang="ts">
import { computed, reactive, ref, watch } from "vue";

const props = defineProps<{
    modelValue: boolean;
    type: "justificativa" | "atestado";
    submitting: boolean;
}>();

const emit = defineEmits<{
    (event: "update:modelValue", value: boolean): void;
    (event: "save", payload: { tipo: "justificativa" | "atestado"; modalidade_atestado: "dias" | "horas"; data_inicio: string; data_fim?: string; hora_inicio?: string; hora_fim?: string; motivo: string }): void;
}>();

const form = reactive({ modalidade: "dias" as "dias" | "horas", dataInicio: "", dataFim: "", horaInicio: "", horaFim: "", motivo: "" });
const localError = ref("");

const isAtestado = computed(() => props.type === "atestado");
const title = computed(() => isAtestado.value ? "Enviar atestado" : "Enviar justificativa");
const placeholder = computed(() => isAtestado.value ? "Descreva o atestado e o período de afastamento..." : "Explique o motivo da sua ausência...");

watch(() => props.modelValue, (open) => {
    if (!open) return;
    form.modalidade = "dias";
    form.dataInicio = "";
    form.dataFim = "";
    form.horaInicio = "";
    form.horaFim = "";
    form.motivo = "";
    localError.value = "";
});

function fechar() {
    if (!props.submitting) emit("update:modelValue", false);
}

function salvar() {
    localError.value = "";
    if (!form.dataInicio || !form.motivo.trim()) {
        localError.value = "Informe a data e o motivo.";
        return;
    }
    if (isAtestado.value && form.modalidade === "dias" && form.dataFim && form.dataFim < form.dataInicio) {
        localError.value = "A data final não pode ser anterior à inicial.";
        return;
    }
    if (isAtestado.value && form.modalidade === "horas" && (!form.horaInicio || !form.horaFim || form.horaFim <= form.horaInicio)) {
        localError.value = "Informe um intervalo de horas válido.";
        return;
    }
    emit("save", {
        tipo: props.type,
        modalidade_atestado: isAtestado.value ? form.modalidade : "dias",
        data_inicio: form.dataInicio,
        data_fim: form.modalidade === "dias" ? (form.dataFim || form.dataInicio) : form.dataInicio,
        hora_inicio: form.horaInicio || undefined,
        hora_fim: form.horaFim || undefined,
        motivo: form.motivo,
    });
}
</script>

<template>
    <EdModal
        :model-value="props.modelValue"
        eyebrow="GESTÃO DE FALTAS · PORTAL DO ALUNO"
        :title="title"
        :subtitle="isAtestado ? 'O pedido será encaminhado para análise da secretaria.' : 'Envie o motivo da sua ausência para análise.'"
        size="sm"
        @update:model-value="emit('update:modelValue', $event)"
        @close="fechar"
    >
        <div v-if="isAtestado" class="gestao-modal-type-row">
            <button type="button" :class="{ active: form.modalidade === 'dias' }" @click="form.modalidade = 'dias'">Dia(s)</button>
            <button type="button" :class="{ active: form.modalidade === 'horas' }" @click="form.modalidade = 'horas'">Horas</button>
        </div>
        <div class="gestao-modal-grid">
            <label class="gestao-modal-field">
                <span class="ed-label-sm uppercase">Data inicial *</span>
                <input v-model="form.dataInicio" class="ed-input" type="date" />
            </label>
            <label v-if="form.modalidade === 'dias'" class="gestao-modal-field">
                <span class="ed-label-sm uppercase">Data final</span>
                <input v-model="form.dataFim" class="ed-input" type="date" />
            </label>
            <label v-if="form.modalidade === 'horas'" class="gestao-modal-field">
                <span class="ed-label-sm uppercase">De *</span>
                <input v-model="form.horaInicio" class="ed-input" type="time" />
            </label>
            <label v-if="form.modalidade === 'horas'" class="gestao-modal-field">
                <span class="ed-label-sm uppercase">Até *</span>
                <input v-model="form.horaFim" class="ed-input" type="time" />
            </label>
        </div>
        <label class="gestao-modal-field">
            <span class="ed-label-sm uppercase">Motivo *</span>
            <textarea v-model="form.motivo" class="ed-input ed-textarea" rows="5" :placeholder="placeholder" />
        </label>
        <p v-if="localError" class="gestao-modal-error" role="alert">{{ localError }}</p>
        <p class="gestao-modal-hint">Anexos e documentos poderão ser adicionados na próxima etapa do portal.</p>
        <template #footer>
            <button type="button" class="ed-btn-secondary px-4 py-2.5" :disabled="props.submitting" @click="fechar">Cancelar</button>
            <button type="button" class="ed-btn-primary px-4 py-2.5" :disabled="props.submitting || !form.dataInicio || !form.motivo.trim()" @click="salvar">
                {{ props.submitting ? "Enviando..." : "Enviar solicitação" }}
            </button>
        </template>
    </EdModal>
</template>

<style scoped>
.gestao-modal-type-row { display: flex; gap: 4px; padding: 4px; border: 1px solid var(--ed-outline-variant); background: var(--ed-surface-low); }
.gestao-modal-type-row button { flex: 1; padding: 8px; border: 0; color: var(--ed-on-surface-variant); background: transparent; font: 500 12px var(--ed-font-mono); text-transform: uppercase; cursor: pointer; }
.gestao-modal-type-row button.active { background: var(--ed-primary); color: var(--ed-on-primary); }
.gestao-modal-grid { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px; }
.gestao-modal-field { display: flex; flex-direction: column; gap: 7px; }
.gestao-modal-error { color: var(--ed-error); font-size: 12px; }
.gestao-modal-hint { color: var(--ed-on-surface-variant); font-size: 11px; line-height: 1.45; }
@media (max-width: 480px) { .gestao-modal-grid { grid-template-columns: 1fr; } }
</style>
