<script setup lang="ts">
import { computed, toRef } from "vue";
import { useOfertaForm } from "~/composables/produtos/useOfertaForm";

const props = defineProps<{
    produtoId: string;
    oferta?: any | null;
    onSave: (data: any) => Promise<boolean>;
}>();

const emit = defineEmits<{ close: [] }>();

const {
    form,
    saving,
    errorMessage,
    valorReais,
    elegiveis,
    carregandoElegiveis,
    showAddElegivel,
    novoCpf,
    canSave,
    onValorInput,
    autoSlug,
    carregarElegiveis,
    adicionarElegivel,
    removerElegivel,
    handleSave,
} = useOfertaForm({
    produtoId: toRef(props, "produtoId"),
    oferta: toRef(props, "oferta"),
    onSave: (data) => props.onSave(data),
});

const parcelamentoOptions = [
    { value: "1", label: "À vista" },
    { value: "2", label: "2x" },
    { value: "3", label: "3x" },
    { value: "4", label: "4x" },
    { value: "6", label: "6x" },
    { value: "12", label: "12x" },
];

const periodoOptions = [
    { value: "mensal", label: "Mensal" },
    { value: "anual", label: "Anual" },
];

const intervaloOptions = [
    { value: "1", label: "A cada 1" },
    { value: "3", label: "A cada 3" },
    { value: "6", label: "A cada 6" },
    { value: "12", label: "A cada 12" },
];

const visibilidadeOptions = [
    { value: "publica", label: "Pública" },
    { value: "oculta", label: "Oculta (link direto)" },
];

const parcelamentoModel = computed({
    get: () => String(form.parcelamento_maximo ?? 1),
    set: (val: string) => {
        form.parcelamento_maximo = Number(val) || 1;
    },
});

const intervaloModel = computed({
    get: () => String(form.recorrencia_intervalo ?? 1),
    set: (val: string) => {
        form.recorrencia_intervalo = Number(val) || 1;
    },
});
</script>

<template>
    <EdModal
        :modelValue="true"
        :title="oferta ? 'Editar Oferta' : 'Nova Oferta'"
        eyebrow="CATÁLOGO COMERCIAL • OFERTA"
        :subtitle="
            oferta
                ? 'Altere os dados da oferta'
                : 'Configure preço, parcelamento e vigência'
        "
        size="md"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="(v) => !v && emit('close')"
    >
        <div v-if="errorMessage" class="ed-alert-error ed-label-sm">
            {{ errorMessage }}
        </div>

        <!-- 01 / Identificação e Preço -->
        <section class="flex flex-col gap-4">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">
                    01 / IDENTIFICAÇÃO E PREÇO
                </h3>
            </div>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        SLUG *
                    </span>
                    <input
                        v-model="form.slug"
                        type="text"
                        placeholder="promocao-relampago"
                        class="ed-input ed-input--mono"
                    />
                </label>

                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        NOME CURTO
                    </span>
                    <input
                        v-model="form.nome_curto"
                        type="text"
                        placeholder="Black Friday 2026"
                        class="ed-input"
                        @input="autoSlug"
                    />
                </label>
            </div>

            <label class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    VALOR (R$) *
                </span>
                <input
                    v-model="valorReais"
                    type="text"
                    placeholder="0 = Grátis | 399,00 = R$ 399,00"
                    class="ed-input ed-input--mono tabular-nums"
                    @input="onValorInput"
                />
            </label>
        </section>

        <!-- 02 / Pagamento e Condições -->
        <section class="flex flex-col gap-4">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">
                    02 / PAGAMENTO E CONDIÇÕES
                </h3>
            </div>

            <div class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    TIPO DE PAGAMENTO
                </span>
                <div class="grid grid-cols-2 gap-3">
                    <button
                        type="button"
                        class="tipo-card"
                        :class="{
                            'tipo-card--active': form.tipo_pagamento === 'unico',
                        }"
                        @click="form.tipo_pagamento = 'unico'"
                    >
                        <Icon
                            name="ph:credit-card-bold"
                            class="w-4 h-4 shrink-0 tipo-card-icon"
                        />
                        <span class="ed-label-sm uppercase">
                            Pagamento Único
                        </span>
                    </button>
                    <button
                        type="button"
                        class="tipo-card"
                        :class="{
                            'tipo-card--active':
                                form.tipo_pagamento === 'recorrente',
                        }"
                        @click="form.tipo_pagamento = 'recorrente'"
                    >
                        <Icon
                            name="ph:arrows-clockwise-bold"
                            class="w-4 h-4 shrink-0 tipo-card-icon"
                        />
                        <span class="ed-label-sm uppercase">Recorrente</span>
                    </button>
                </div>
            </div>

            <div v-if="form.tipo_pagamento === 'unico'" class="ed-field-group">
                <span class="ed-field-label ed-label-sm uppercase">
                    PARCELAMENTO MÁXIMO
                </span>
                <EdDropdown
                    v-model="parcelamentoModel"
                    :options="parcelamentoOptions"
                    ariaLabel="Parcelamento máximo"
                    variant="outlined"
                />
            </div>

            <div
                v-if="form.tipo_pagamento === 'recorrente'"
                class="grid grid-cols-1 sm:grid-cols-2 gap-4"
            >
                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        PERÍODO
                    </span>
                    <EdDropdown
                        v-model="form.recorrencia_periodo"
                        :options="periodoOptions"
                        ariaLabel="Período da recorrência"
                        variant="outlined"
                    />
                </div>
                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        INTERVALO
                    </span>
                    <EdDropdown
                        v-model="intervaloModel"
                        :options="intervaloOptions"
                        ariaLabel="Intervalo da recorrência"
                        variant="outlined"
                    />
                </div>
            </div>
        </section>

        <!-- 03 / Disponibilidade e Visibilidade -->
        <section class="flex flex-col gap-4">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">
                    03 / DISPONIBILIDADE E VISIBILIDADE
                </h3>
            </div>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DISPONÍVEL A PARTIR DE
                    </span>
                    <input
                        v-model="form.disponivel_a_partir_de"
                        type="datetime-local"
                        class="ed-input tabular-nums"
                    />
                </label>
                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        DISPONÍVEL ATÉ
                    </span>
                    <input
                        v-model="form.disponivel_ate"
                        type="datetime-local"
                        class="ed-input tabular-nums"
                    />
                </label>
            </div>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4 sm:items-end">
                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        VISIBILIDADE
                    </span>
                    <EdDropdown
                        v-model="form.visibilidade"
                        :options="visibilidadeOptions"
                        ariaLabel="Visibilidade da oferta"
                        variant="outlined"
                    />
                </div>

                <label for="chk-oferta-ativa" class="ed-check-box">
                    <input
                        id="chk-oferta-ativa"
                        v-model="form.is_ativa"
                        type="checkbox"
                        class="ed-checkbox"
                    />
                    <span class="text-xs font-semibold select-none">
                        Oferta ativa
                    </span>
                </label>
            </div>
        </section>

        <!-- 04 / Elegibilidade -->
        <section class="flex flex-col gap-3">
            <div class="ed-section-head">
                <h3 class="ed-label-md uppercase">04 / ELEGIBILIDADE</h3>
            </div>

            <label for="chk-elegivel" class="ed-check-box">
                <input
                    id="chk-elegivel"
                    v-model="form.exige_elegibilidade"
                    type="checkbox"
                    class="ed-checkbox"
                    @change="carregarElegiveis"
                />
                <span class="text-xs font-semibold select-none">
                    Exige elegibilidade (só CPFs autorizados)
                </span>
            </label>

            <div v-if="form.exige_elegibilidade" class="ed-elegivel-box">
                <div class="flex items-center justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        AUTORIZADOS ({{ elegiveis.length }})
                    </span>
                    <button
                        v-if="!showAddElegivel"
                        type="button"
                        class="ed-label-sm uppercase ed-link-btn"
                        @click="showAddElegivel = true"
                    >
                        + Adicionar
                    </button>
                </div>

                <p
                    v-if="!oferta?.id"
                    class="text-xs"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Salve a oferta primeiro para vincular CPFs autorizados.
                </p>

                <div v-if="showAddElegivel" class="ed-elegivel-add-box">
                    <input
                        v-model="novoCpf"
                        type="text"
                        placeholder="CPF * (só números)"
                        class="ed-input ed-input--mono tabular-nums"
                    />
                    <div class="flex gap-2 justify-end">
                        <button
                            type="button"
                            class="ed-btn-secondary px-3 py-1.5 text-xs"
                            @click="
                                showAddElegivel = false;
                                novoCpf = '';
                            "
                        >
                            Cancelar
                        </button>
                        <button
                            type="button"
                            class="ed-btn-primary px-3 py-1.5 text-xs"
                            :disabled="!novoCpf.trim()"
                            @click="adicionarElegivel"
                        >
                            Salvar
                        </button>
                    </div>
                </div>

                <div v-if="carregandoElegiveis" class="flex justify-center py-3">
                    <div class="ed-spinner !w-4 !h-4" />
                </div>

                <div
                    v-for="eleg in elegiveis"
                    :key="eleg.id"
                    class="ed-elegivel-row"
                >
                    <div class="flex items-center gap-2 min-w-0">
                        <span
                            class="text-xs font-mono font-semibold tabular-nums truncate"
                        >
                            {{ eleg.cpf }}
                        </span>
                        <EdStatusPill
                            v-if="eleg.utilizado_em"
                            label="Usado"
                            variant="neutral"
                            :dot="false"
                        />
                    </div>
                    <button
                        type="button"
                        class="ed-remove-btn"
                        aria-label="Remover CPF autorizado"
                        title="Remover"
                        @click="removerElegivel(eleg.id)"
                    >
                        <Icon name="ph:x-bold" class="w-3.5 h-3.5" />
                    </button>
                </div>

                <div
                    v-if="elegiveis.length === 0 && !carregandoElegiveis"
                    class="ed-label-sm uppercase text-center py-2"
                    style="color: var(--ed-outline)"
                >
                    Nenhum CPF autorizado.
                </div>
            </div>
        </section>

        <template #footer>
            <div class="flex items-center justify-end gap-2.5 w-full">
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2"
                    :disabled="saving"
                    @click="emit('close')"
                >
                    Cancelar
                </button>
                <button
                    type="button"
                    class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                    :disabled="!canSave || saving"
                    @click="handleSave"
                >
                    <span v-if="saving" class="ed-btn-spinner" />
                    <span>
                        {{
                            saving
                                ? "Salvando..."
                                : oferta
                                  ? "Salvar"
                                  : "Criar Oferta"
                        }}
                    </span>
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

.ed-input--mono {
    font-family: var(--ed-font-mono);
    font-size: 13px;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}

.tipo-card {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    text-align: left;
    transition: border-color 120ms ease-out, background-color 120ms ease-out,
        color 120ms ease-out;
}

.tipo-card:hover {
    border-color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
}

.tipo-card--active {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.tipo-card-icon {
    color: var(--ed-on-surface-variant);
}

.tipo-card--active .tipo-card-icon {
    color: var(--ed-secondary);
}

.ed-check-box {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 10px 14px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: border-color 120ms ease-out;
}

.ed-check-box:hover {
    border-color: var(--ed-border-strong);
}

.ed-checkbox {
    width: 16px;
    height: 16px;
    accent-color: var(--ed-secondary);
    cursor: pointer;
    flex-shrink: 0;
}

.ed-elegivel-box {
    padding: 14px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    display: flex;
    flex-direction: column;
    gap: 10px;
}

.ed-elegivel-add-box {
    display: flex;
    flex-direction: column;
    gap: 8px;
    padding: 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
}

.ed-elegivel-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    padding: 8px 12px;
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
}

.ed-link-btn {
    color: var(--ed-secondary);
    background: transparent;
    border: none;
    cursor: pointer;
    padding: 2px 4px;
}

.ed-link-btn:hover {
    text-decoration: underline;
}

.ed-remove-btn {
    width: 24px;
    height: 24px;
    border-radius: 2px;
    border: 1px solid transparent;
    background: transparent;
    color: var(--ed-on-surface-variant);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    flex-shrink: 0;
    transition: border-color 120ms ease-out, color 120ms ease-out,
        background-color 120ms ease-out;
}

.ed-remove-btn:hover {
    border-color: var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.ed-alert-error {
    padding: 10px 12px;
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
    animation: edOfertaSpin 0.8s linear infinite;
}

@keyframes edOfertaSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
