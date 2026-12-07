<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
    savedModuloId: string | null;
    formMC: {
        id_componente: string | null;
        horas: number | null;
        minutos: number | null;
        obrigatorio: boolean;
    };
    componentesDisponiveis: { id: string; nome_componente: string }[];
    componentesDoModulo: any[];
    loadingComponentesModulo: boolean;
    loadingAddComponente: boolean;
}>();

defineEmits<{
    addComponente: [];
    removeComponente: [id_componente: string];
}>();

const opcoesComponentes = computed(() => [
    { value: "", label: "SELECIONE O COMPONENTE" },
    ...props.componentesDisponiveis.map((c) => ({
        value: c.id,
        label: c.nome_componente,
    })),
]);

const componenteModel = computed({
    get: () => props.formMC.id_componente || "",
    set: (v: string) => {
        props.formMC.id_componente = v || null;
    },
});
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Estado pendente -->
        <div v-if="!savedModuloId" class="ed-empty-box">
            <Icon
                name="ph:info-bold"
                class="w-8 h-8 mb-2"
                style="color: var(--ed-outline)"
            />
            <p class="text-sm font-semibold">Salve o módulo primeiro</p>
            <p
                class="text-xs mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Para gerenciar os componentes, salve as informações gerais do módulo.
            </p>
        </div>

        <div v-else class="flex flex-col gap-5">
            <!-- Form adicionar componente -->
            <section class="ed-subpanel">
                <div class="ed-section-head">
                    <h4
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-secondary)"
                    >
                        01 / ADICIONAR COMPONENTE AO MÓDULO
                    </h4>
                </div>

                <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                    <div class="ed-field-group md:col-span-2">
                        <span class="ed-field-label ed-label-sm uppercase">
                            COMPONENTE CURRICULAR
                        </span>
                        <EdDropdown
                            v-model="componenteModel"
                            :options="opcoesComponentes"
                            aria-label="Componente curricular"
                            variant="outlined"
                        />
                    </div>

                    <div class="ed-field-group">
                        <span class="ed-field-label ed-label-sm uppercase">
                            CARGA HORÁRIA (H:M)
                        </span>
                        <div class="flex items-center gap-1.5">
                            <input
                                :value="formMC.horas ?? ''"
                                type="number"
                                min="0"
                                placeholder="00"
                                aria-label="Horas"
                                class="ed-input tabular-nums text-center"
                                @input="
                                    formMC.horas =
                                        ($event.target as HTMLInputElement).value === ''
                                            ? null
                                            : Number(($event.target as HTMLInputElement).value)
                                "
                            />
                            <span
                                class="font-bold"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                :
                            </span>
                            <input
                                :value="formMC.minutos ?? ''"
                                type="number"
                                min="0"
                                max="59"
                                placeholder="00"
                                aria-label="Minutos"
                                class="ed-input tabular-nums text-center"
                                @input="
                                    formMC.minutos =
                                        ($event.target as HTMLInputElement).value === ''
                                            ? null
                                            : Number(($event.target as HTMLInputElement).value)
                                "
                            />
                        </div>
                    </div>
                </div>

                <div class="flex flex-wrap items-center justify-between gap-3 pt-1">
                    <label class="flex items-center gap-2 cursor-pointer">
                        <input
                            v-model="formMC.obrigatorio"
                            type="checkbox"
                            class="ed-checkbox"
                        />
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Componente obrigatório
                        </span>
                    </label>

                    <button
                        type="button"
                        class="ed-btn-primary px-4 py-2 inline-flex items-center gap-1.5"
                        :disabled="loadingAddComponente || !formMC.id_componente"
                        @click="$emit('addComponente')"
                    >
                        <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                        <span>
                            {{
                                loadingAddComponente
                                    ? "Adicionando..."
                                    : "Adicionar"
                            }}
                        </span>
                    </button>
                </div>
            </section>

            <!-- Lista de componentes -->
            <section class="flex flex-col gap-3">
                <div class="flex items-center justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        02 / COMPONENTES DO MÓDULO
                    </span>
                    <span class="ed-count-badge ed-label-sm tabular-nums">
                        {{ componentesDoModulo.length }}
                    </span>
                </div>

                <div
                    v-if="loadingComponentesModulo"
                    class="py-6 flex justify-center"
                >
                    <div class="ed-spinner" />
                </div>

                <div
                    v-else-if="componentesDoModulo.length === 0"
                    class="ed-empty-box ed-empty-box--sm"
                >
                    <p
                        class="text-xs"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Nenhum componente associado a este módulo.
                    </p>
                </div>

                <div v-else class="flex flex-col gap-2">
                    <div
                        v-for="(mc, index) in componentesDoModulo"
                        :key="mc.id_componente"
                        class="ed-list-row"
                    >
                        <div class="ed-row-index ed-label-sm tabular-nums">
                            {{ index + 1 }}
                        </div>

                        <div class="flex-1 min-w-0 px-3.5 py-2.5">
                            <div class="flex items-center gap-2 flex-wrap">
                                <p class="text-sm font-semibold truncate">
                                    {{ mc.nome_componente }}
                                </p>
                                <EdStatusPill
                                    v-if="mc.obrigatorio"
                                    label="OBRIG."
                                    variant="danger"
                                    :dot="false"
                                />
                            </div>
                            <p
                                v-if="mc.carga_horaria"
                                class="ed-label-sm tabular-nums mt-0.5"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{
                                    Math.floor(mc.carga_horaria / 60)
                                        .toString()
                                        .padStart(2, "0")
                                }}:{{
                                    (mc.carga_horaria % 60)
                                        .toString()
                                        .padStart(2, "0")
                                }}
                                <span style="color: var(--ed-outline)">
                                    ({{ mc.carga_horaria }} min)
                                </span>
                            </p>
                        </div>

                        <button
                            type="button"
                            class="ed-row-remove"
                            title="Remover"
                            aria-label="Remover componente"
                            @click="$emit('removeComponente', mc.id_componente)"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </div>
            </section>
        </div>
    </div>
</template>

<style scoped>
.ed-empty-box {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 40px 20px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    text-align: center;
}

.ed-empty-box--sm {
    padding: 24px 16px;
}

.ed-subpanel {
    display: flex;
    flex-direction: column;
    gap: 14px;
    padding: 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-section-head {
    padding-bottom: 8px;
    border-bottom: 1px solid var(--ed-outline-variant);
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
    padding: 9px 10px;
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

.ed-checkbox {
    width: 15px;
    height: 15px;
    accent-color: var(--ed-secondary);
    cursor: pointer;
}

.ed-count-badge {
    padding: 2px 8px;
    border-radius: 2px;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-list-row {
    display: flex;
    align-items: stretch;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
    transition: border-color 100ms ease-out;
}

.ed-list-row:hover {
    border-color: var(--ed-on-surface);
}

.ed-row-index {
    width: 40px;
    flex-shrink: 0;
    display: flex;
    align-items: center;
    justify-content: center;
    background-color: var(--ed-surface-low);
    border-right: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-row-remove {
    width: 42px;
    flex-shrink: 0;
    display: flex;
    align-items: center;
    justify-content: center;
    border: none;
    border-left: 1px solid var(--ed-outline-variant);
    background: transparent;
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition: background-color 100ms ease-out, color 100ms ease-out;
}

.ed-row-remove:hover {
    background-color: var(--ed-error-container);
    color: var(--ed-error);
}
</style>
