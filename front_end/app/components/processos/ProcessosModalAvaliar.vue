<script setup lang="ts">
import { computed } from "vue";
import type { ProcessosAvaliacaoContext } from "~/composables/processos/useProcessosAvaliacao";

const props = defineProps<{ ctx: ProcessosAvaliacaoContext }>();
const {
    modelValue,
    inscricaoData,
    loading,
    statusDados,
    statusDocumentacao,
    statusCandidatura,
    fechar,
    toggleStatus,
} = props.ctx;

const STATUS_LABEL: Record<string, string> = {
    pendente: "Pendente",
    aprovado: "Aprovado",
    reprovado: "Reprovado",
};

const modalSubtitle = computed(
    () =>
        `${inscricaoData.value?.nome_completo || "—"} · ${inscricaoData.value?.nome_display || "—"}`,
);

function statusClass(status: string | undefined): string {
    switch (status) {
        case "aprovado":
            return "ed-eval-btn--aprovado";
        case "reprovado":
            return "ed-eval-btn--reprovado";
        default:
            return "ed-eval-btn--pendente";
    }
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        title="Avaliar Inscrição"
        eyebrow="AVALIAÇÃO DE INSCRIÇÃO"
        :subtitle="modalSubtitle"
        size="md"
        closeButtonClass="ds-modal-close-btn"
        @close="fechar"
    >
        <div class="ed-eval-hint">
            <Icon name="ph:info-bold" class="w-4 h-4 shrink-0" />
            <p class="ed-label-sm uppercase">
                Clique no botão para alternar entre Pendente e Aprovado
            </p>
        </div>

        <section class="flex flex-col gap-3">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">01 / ETAPAS DE AVALIAÇÃO</h3>
            </div>

            <div class="flex flex-col gap-2.5">
                <!-- Dados -->
                <div class="ed-eval-row">
                    <div class="flex flex-col gap-0.5 min-w-0">
                        <span class="ed-label-md uppercase font-semibold">
                            Dados do Candidato
                        </span>
                        <span
                            class="text-xs"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Informações pessoais e formulário
                        </span>
                    </div>
                    <button
                        type="button"
                        :disabled="loading"
                        class="ed-eval-btn ed-label-sm uppercase shrink-0"
                        :class="statusClass(statusDados)"
                        @click="toggleStatus('status_dados', statusDados)"
                    >
                        <span class="ed-eval-dot" aria-hidden="true" />
                        <span>{{ STATUS_LABEL[statusDados] || "Pendente" }}</span>
                    </button>
                </div>

                <!-- Documentação -->
                <div class="ed-eval-row">
                    <div class="flex flex-col gap-0.5 min-w-0">
                        <span class="ed-label-md uppercase font-semibold">
                            Documentação
                        </span>
                        <span
                            class="text-xs"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Arquivos e comprovantes enviados
                        </span>
                    </div>
                    <button
                        type="button"
                        :disabled="loading"
                        class="ed-eval-btn ed-label-sm uppercase shrink-0"
                        :class="statusClass(statusDocumentacao)"
                        @click="
                            toggleStatus(
                                'status_documentacao',
                                statusDocumentacao,
                            )
                        "
                    >
                        <span class="ed-eval-dot" aria-hidden="true" />
                        <span>{{
                            STATUS_LABEL[statusDocumentacao] || "Pendente"
                        }}</span>
                    </button>
                </div>

                <!-- Candidatura -->
                <div class="ed-eval-row">
                    <div class="flex flex-col gap-0.5 min-w-0">
                        <span class="ed-label-md uppercase font-semibold">
                            Candidatura
                        </span>
                        <span
                            class="text-xs"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Decisão final sobre a inscrição
                        </span>
                    </div>
                    <button
                        type="button"
                        :disabled="loading"
                        class="ed-eval-btn ed-label-sm uppercase shrink-0"
                        :class="statusClass(statusCandidatura)"
                        @click="
                            toggleStatus(
                                'status_candidatura',
                                statusCandidatura,
                            )
                        "
                    >
                        <span class="ed-eval-dot" aria-hidden="true" />
                        <span>{{
                            STATUS_LABEL[statusCandidatura] || "Pendente"
                        }}</span>
                    </button>
                </div>
            </div>
        </section>

        <template #footer>
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                EDUCLICK • PROCESSOS
            </span>
            <button
                type="button"
                class="ed-btn-secondary px-5 py-2"
                @click="fechar"
            >
                Fechar
            </button>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-eval-hint {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 10px 14px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
}

.ed-section-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding-bottom: 8px;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-eval-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
    padding: 14px 16px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
}

.ed-eval-btn {
    display: inline-flex;
    align-items: center;
    gap: 7px;
    padding: 8px 14px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    cursor: pointer;
    transition: border-color 100ms ease-out, opacity 100ms ease-out,
        transform 100ms ease-out;
}

.ed-eval-btn:hover:not(:disabled) {
    border-color: var(--ed-on-surface);
}

.ed-eval-btn:disabled {
    opacity: 0.55;
    cursor: not-allowed;
}

.ed-eval-dot {
    width: 6px;
    height: 6px;
    border-radius: 9999px;
    flex-shrink: 0;
}

.ed-eval-btn--pendente {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}
.ed-eval-btn--pendente .ed-eval-dot {
    background-color: var(--ed-warning);
}

.ed-eval-btn--aprovado {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}
.ed-eval-btn--aprovado .ed-eval-dot {
    background-color: var(--ed-success);
}

.ed-eval-btn--reprovado {
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}
.ed-eval-btn--reprovado .ed-eval-dot {
    background-color: var(--ed-error);
}
</style>
