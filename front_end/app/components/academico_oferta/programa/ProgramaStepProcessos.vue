<script setup lang="ts">
defineProps<{
    processos: {
        id: string | null;
        nome_processo: string;
        data_inicio: string | null;
        data_fim: string | null;
        matricula_inicio: string | null;
        matricula_fim: string | null;
    }[];
    canAddProcesso: boolean;
    validationMessage: string | null;
}>();

defineEmits<{
    addProcesso: [];
    removeProcesso: [index: number];
}>();
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Header -->
        <div class="flex flex-wrap items-center justify-between gap-3">
            <div class="min-w-0">
                <h4
                    class="ed-label-md uppercase"
                    style="color: var(--ed-on-surface)"
                >
                    PROCESSOS SELETIVOS
                </h4>
                <p
                    class="text-xs mt-0.5"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Cadastre as janelas de seleção. Os períodos não podem se
                    sobrepor.
                </p>
            </div>
            <button
                type="button"
                class="ed-btn-secondary px-4 py-2 inline-flex items-center gap-1.5 shrink-0"
                :disabled="!canAddProcesso"
                @click="$emit('addProcesso')"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Novo Processo</span>
            </button>
        </div>

        <!-- Processo cards -->
        <div class="flex flex-col gap-4">
            <div
                v-for="(processo, idx) in processos"
                :key="processo.id || idx"
                class="ed-processo-card"
            >
                <!-- Card header -->
                <div
                    class="flex items-center justify-between gap-3 pb-3 border-b"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <span
                        class="ed-badge ed-badge--accent ed-label-sm uppercase inline-flex items-center gap-1.5 tabular-nums"
                    >
                        <Icon name="ph:calendar-bold" class="w-3.5 h-3.5" />
                        PROCESSO {{ idx + 1 }}
                    </span>

                    <button
                        v-if="processos.length > 1"
                        type="button"
                        class="ed-mini-btn ed-mini-btn--danger"
                        title="Remover"
                        aria-label="Remover processo"
                        @click="$emit('removeProcesso', idx)"
                    >
                        <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                    </button>
                </div>

                <!-- Nome do processo -->
                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        NOME DO PROCESSO *
                    </span>
                    <input
                        v-model="processo.nome_processo"
                        type="text"
                        placeholder="Ex: Vestibular 2026/1"
                        class="ed-input"
                    />
                </label>

                <!-- Grid de datas -->
                <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                    <!-- Processo seletivo -->
                    <div class="ed-date-group">
                        <div class="ed-date-group-head">
                            <Icon
                                name="ph:calendar-blank-bold"
                                class="w-3.5 h-3.5"
                                style="color: var(--ed-secondary)"
                            />
                            <span
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-secondary)"
                            >
                                PERÍODO DO PROCESSO SELETIVO
                            </span>
                        </div>
                        <div class="flex flex-col gap-3">
                            <label class="ed-field-group">
                                <span class="ed-field-label ed-label-sm uppercase">
                                    INÍCIO *
                                </span>
                                <input
                                    v-model="processo.data_inicio"
                                    type="datetime-local"
                                    class="ed-input tabular-nums"
                                />
                            </label>
                            <label class="ed-field-group">
                                <span class="ed-field-label ed-label-sm uppercase">
                                    FIM *
                                </span>
                                <input
                                    v-model="processo.data_fim"
                                    type="datetime-local"
                                    class="ed-input tabular-nums"
                                />
                            </label>
                        </div>
                    </div>

                    <!-- Matrícula -->
                    <div class="ed-date-group">
                        <div class="ed-date-group-head justify-between">
                            <div class="flex items-center gap-1.5">
                                <Icon
                                    name="ph:check-circle-bold"
                                    class="w-3.5 h-3.5"
                                    style="color: var(--ed-success)"
                                />
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-success)"
                                >
                                    PERÍODO DE MATRÍCULA
                                </span>
                            </div>
                            <span class="ed-optional-tag">OPCIONAL</span>
                        </div>
                        <div class="flex flex-col gap-3">
                            <label class="ed-field-group">
                                <span class="ed-field-label ed-label-sm uppercase">
                                    INÍCIO
                                </span>
                                <input
                                    v-model="processo.matricula_inicio"
                                    type="datetime-local"
                                    class="ed-input tabular-nums"
                                />
                            </label>
                            <label class="ed-field-group">
                                <span class="ed-field-label ed-label-sm uppercase">
                                    FIM
                                </span>
                                <input
                                    v-model="processo.matricula_fim"
                                    type="datetime-local"
                                    class="ed-input tabular-nums"
                                />
                            </label>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- Validação -->
        <div
            v-if="validationMessage"
            class="ed-validation ed-validation--err"
        >
            <Icon
                name="ph:warning-circle-bold"
                class="w-4 h-4 shrink-0 mt-0.5"
            />
            <p class="text-xs font-medium">{{ validationMessage }}</p>
        </div>
        <div v-else class="ed-validation ed-validation--ok">
            <Icon
                name="ph:check-circle-bold"
                class="w-4 h-4 shrink-0 mt-0.5"
            />
            <p class="text-xs font-medium">
                Regra ativa: sem sobreposição entre processos.
            </p>
        </div>
    </div>
</template>

<style scoped>
.ed-processo-card {
    display: flex;
    flex-direction: column;
    gap: 14px;
    padding: 16px;
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
}

.ed-badge {
    padding: 3px 8px;
    border-radius: 2px;
    white-space: nowrap;
}

.ed-badge--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-mini-btn {
    width: 28px;
    height: 28px;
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

.ed-mini-btn--danger:hover {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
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

.ed-date-group {
    display: flex;
    flex-direction: column;
    gap: 10px;
    padding: 12px;
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
}

.ed-date-group-head {
    display: flex;
    align-items: center;
    gap: 6px;
    padding-bottom: 8px;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-optional-tag {
    padding: 1px 6px;
    border-radius: 2px;
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
    font-family: var(--ed-font-mono);
    font-size: 9px;
    line-height: 14px;
}

.ed-validation {
    display: flex;
    align-items: flex-start;
    gap: 10px;
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
}

.ed-validation--err {
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    border-color: var(--ed-error);
}

.ed-validation--ok {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
    border-color: var(--ed-success);
}
</style>
