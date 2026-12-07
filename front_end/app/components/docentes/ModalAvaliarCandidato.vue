<script setup lang="ts">
import { computed, ref } from "vue";

const props = defineProps<{
    modelValue: boolean;
    inscricao: any;
    onAvaliar: (id: string, status: string) => Promise<boolean>;
}>();

const emit = defineEmits<{
    (e: "update:modelValue", v: boolean): void;
}>();

const saving = ref(false);
const error = ref("");

const STATUS_OPTIONS: Array<{
    id: string;
    label: string;
    icon: string;
    variant: "warning" | "success" | "danger" | "neutral";
}> = [
    {
        id: "aguardando",
        label: "Aguardando",
        icon: "ph:circle-bold",
        variant: "warning",
    },
    {
        id: "aprovado",
        label: "Aprovar",
        icon: "ph:check-circle-bold",
        variant: "success",
    },
    {
        id: "recusado",
        label: "Recusar",
        icon: "ph:x-circle-bold",
        variant: "danger",
    },
    {
        id: "suplente",
        label: "Suplente",
        icon: "ph:clock-clockwise-bold",
        variant: "neutral",
    },
];

const statusAtual = computed(() => {
    return (
        STATUS_OPTIONS.find((s) => s.id === props.inscricao?.status) || {
            id: props.inscricao?.status || "",
            label: props.inscricao?.status || "—",
            variant: "neutral" as const,
        }
    );
});

async function handleAvaliar(status: string) {
    saving.value = true;
    error.value = "";
    const ok = await props.onAvaliar(props.inscricao.id, status);
    saving.value = false;
    if (ok) {
        emit("update:modelValue", false);
    } else {
        error.value = "Erro ao avaliar inscrição.";
    }
}

function formatDate(d: string) {
    if (!d) return "—";
    return new Date(d).toLocaleDateString("pt-BR");
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        title="Avaliar Candidato"
        eyebrow="PROCESSO SELETIVO"
        :subtitle="inscricao?.nome_completo || '—'"
        size="sm"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="emit('update:modelValue', $event)"
    >
        <template #eyebrow-extra>
            <EdStatusPill
                v-if="inscricao?.status"
                :label="statusAtual.label"
                :variant="statusAtual.variant"
            />
        </template>

        <!-- 01 / Dados do Candidato -->
        <section class="flex flex-col gap-3">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">01 / DADOS DO CANDIDATO</h3>
            </div>

            <div class="ed-candidate-box">
                <div class="ed-avatar">
                    {{
                        (inscricao?.nome_completo || "?")[0].toUpperCase()
                    }}
                </div>
                <div class="flex flex-col gap-0.5 min-w-0 flex-1">
                    <span class="text-sm font-semibold truncate">
                        {{ inscricao?.nome_completo || "—" }}
                    </span>
                    <span
                        class="text-xs truncate"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ inscricao?.email || "—" }}
                    </span>
                    <span
                        class="ed-label-sm uppercase tabular-nums mt-0.5"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Inscrito em {{ formatDate(inscricao?.criado_em) }}
                    </span>
                </div>
            </div>
        </section>

        <!-- 02 / Avaliação -->
        <section class="flex flex-col gap-3">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">02 / AVALIAÇÃO</h3>
            </div>

            <div class="flex items-center gap-2 flex-wrap">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Status atual:
                </span>
                <EdStatusPill
                    :label="statusAtual.label"
                    :variant="statusAtual.variant"
                />
            </div>

            <div class="flex flex-col gap-2">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Alterar para:
                </span>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                    <button
                        v-for="opt in STATUS_OPTIONS"
                        :key="opt.id"
                        type="button"
                        class="ed-decision-btn ed-label-sm uppercase"
                        :class="[
                            inscricao?.status === opt.id
                                ? `ed-decision-btn--${opt.variant}`
                                : '',
                        ]"
                        :disabled="saving || inscricao?.status === opt.id"
                        @click="handleAvaliar(opt.id)"
                    >
                        <Icon :name="opt.icon" class="w-4 h-4 shrink-0" />
                        <span>{{ opt.label }}</span>
                    </button>
                </div>
            </div>
        </section>

        <div v-if="error" class="ed-alert-error ed-label-sm">
            {{ error }}
        </div>

        <template #footer>
            <div class="flex items-center justify-end w-full">
                <button
                    type="button"
                    class="ed-btn-secondary px-5 py-2"
                    :disabled="saving"
                    @click="emit('update:modelValue', false)"
                >
                    Fechar
                </button>
            </div>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-section-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding-bottom: 8px;
    border-bottom: 1px solid var(--ed-outline-variant);
    color: var(--ed-secondary);
}

.ed-candidate-box {
    display: flex;
    align-items: center;
    gap: 14px;
    padding: 14px 16px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
}

.ed-avatar {
    width: 44px;
    height: 44px;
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

.ed-decision-btn {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    padding: 11px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out,
        color 100ms ease-out;
}

.ed-decision-btn:hover:not(:disabled) {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-decision-btn:disabled {
    cursor: not-allowed;
}

.ed-decision-btn--warning {
    border-color: var(--ed-warning);
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.ed-decision-btn--success {
    border-color: var(--ed-success);
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}

.ed-decision-btn--danger {
    border-color: var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.ed-decision-btn--neutral {
    border-color: var(--ed-border-strong);
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
}

.ed-alert-error {
    padding: 10px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}
</style>
