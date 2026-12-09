<script setup lang="ts">
import { computed } from "vue";
import type { GestaoFaltasPeriodo } from "~/composables/gestao_faltas/useGestaoFaltasAluno";

const props = defineProps<{
    modelValue: boolean;
    dataAula: string | null;
    periodo: GestaoFaltasPeriodo | null;
    formatDate: (value: string | null | undefined) => string;
    statusLabel: (value: string | null | undefined) => string;
    statusVariant: (value: string | null | undefined) => "success" | "warning" | "danger" | "neutral";
}>();

const emit = defineEmits<{ (event: "update:modelValue", value: boolean): void }>();

const observacaoAdministrativa = computed(() =>
    props.periodo?.observacao || props.periodo?.solicitacao?.observacao_admin || "",
);
</script>

<template>
    <EdModal
        :model-value="props.modelValue"
        :eyebrow="`DIÁRIO DE CLASSE · P${props.periodo?.periodo || '—'}`"
        title="Detalhes da frequência"
        :subtitle="props.dataAula ? props.formatDate(props.dataAula) : ''"
        size="sm"
        @update:model-value="emit('update:modelValue', $event)"
    >
        <div v-if="props.periodo" class="gestao-observacao-stack">
            <div class="gestao-observacao-status">
                <span class="ed-label-sm uppercase">STATUS LANÇADO</span>
                <EdStatusPill
                    :label="props.statusLabel(props.periodo.status)"
                    :variant="props.statusVariant(props.periodo.status)"
                />
            </div>

            <section class="gestao-observacao-section">
                <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">OBSERVAÇÃO ADMINISTRATIVA</span>
                <p v-if="observacaoAdministrativa" class="gestao-observacao-text">{{ observacaoAdministrativa }}</p>
                <p v-else class="gestao-observacao-empty">Não há observação administrativa registrada para este lançamento.</p>
            </section>

            <section v-if="props.periodo.solicitacao?.motivo" class="gestao-observacao-section">
                <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">MOTIVO ENVIADO PELO ALUNO</span>
                <p class="gestao-observacao-text">{{ props.periodo.solicitacao.motivo }}</p>
            </section>
        </div>

        <template #footer>
            <button type="button" class="ed-btn-secondary px-4 py-2.5" @click="emit('update:modelValue', false)">Fechar</button>
        </template>
    </EdModal>
</template>

<style scoped>
.gestao-observacao-stack { display: flex; flex-direction: column; gap: 18px; }
.gestao-observacao-status { display: flex; align-items: center; justify-content: space-between; gap: 12px; padding-bottom: 14px; border-bottom: 1px solid var(--ed-outline-variant); }
.gestao-observacao-section { display: flex; flex-direction: column; gap: 8px; }
.gestao-observacao-text, .gestao-observacao-empty { padding: 12px; border: 1px solid var(--ed-outline-variant); background: var(--ed-surface-low); color: var(--ed-on-surface); font-size: 13px; line-height: 1.55; white-space: pre-wrap; }
.gestao-observacao-empty { color: var(--ed-on-surface-variant); }
</style>
