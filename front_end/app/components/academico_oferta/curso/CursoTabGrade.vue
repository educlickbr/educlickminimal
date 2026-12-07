<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
    savedCursoId: string | null;
    formCM: { id_modulo: string | null; ordem: number };
    modulosDisponiveis: { id: string; nome_modulo: string }[];
    modulosDoCurso: any[];
    loadingModulosCurso: boolean;
    loadingCM: boolean;
}>();

defineEmits<{
    addModulo: [];
    removeModulo: [id_modulo: string];
}>();

const opcoesModulos = computed(() => [
    { value: "", label: "SELECIONE O MÓDULO" },
    ...props.modulosDisponiveis.map((m) => ({
        value: m.id,
        label: m.nome_modulo,
    })),
]);

const moduloModel = computed({
    get: () => props.formCM.id_modulo || "",
    set: (v: string) => {
        props.formCM.id_modulo = v || null;
    },
});

function stripHtml(html: string | null | undefined): string {
    if (!html) return "";
    return html.replace(/<[^>]*>/g, "").trim();
}
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Estado: curso ainda não salvo -->
        <div v-if="!savedCursoId" class="ed-empty-box">
            <Icon
                name="ph:info-bold"
                class="w-8 h-8 mb-2"
                style="color: var(--ed-outline)"
            />
            <p class="text-sm font-semibold">Salve o curso primeiro</p>
            <p
                class="text-xs mt-1 max-w-md"
                style="color: var(--ed-on-surface-variant)"
            >
                Para gerenciar a grade curricular, o curso precisa ser salvo na aba
                "2. Informações Gerais".
            </p>
        </div>

        <div v-else class="flex flex-col gap-5">
            <!-- Form adicionar módulo -->
            <section class="ed-subpanel">
                <div class="ed-section-head">
                    <h4
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-secondary)"
                    >
                        01 / ADICIONAR MÓDULO À GRADE
                    </h4>
                </div>

                <div class="grid grid-cols-1 sm:grid-cols-12 gap-3 items-end">
                    <div class="ed-field-group sm:col-span-7">
                        <span class="ed-field-label ed-label-sm uppercase">
                            MÓDULO ACADÊMICO
                        </span>
                        <EdDropdown
                            v-model="moduloModel"
                            :options="opcoesModulos"
                            aria-label="Módulo acadêmico"
                            variant="outlined"
                        />
                    </div>

                    <label class="ed-field-group sm:col-span-2">
                        <span class="ed-field-label ed-label-sm uppercase">
                            POSIÇÃO
                        </span>
                        <input
                            v-model.number="formCM.ordem"
                            type="number"
                            min="0"
                            class="ed-input tabular-nums text-center"
                        />
                    </label>

                    <div class="sm:col-span-3 flex justify-end sm:justify-stretch">
                        <button
                            type="button"
                            class="ed-btn-primary w-full px-4 py-2.5 inline-flex items-center justify-center gap-1.5"
                            :disabled="loadingCM || !formCM.id_modulo"
                            @click="$emit('addModulo')"
                        >
                            <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                            <span>
                                {{ loadingCM ? "Vinculando..." : "Vincular" }}
                            </span>
                        </button>
                    </div>
                </div>
            </section>

            <!-- Lista de módulos -->
            <section class="flex flex-col gap-3">
                <div class="flex items-center justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        02 / GRADE CURRICULAR
                    </span>
                    <span class="ed-count-badge ed-label-sm tabular-nums">
                        {{ modulosDoCurso.length }} MÓDULO{{
                            modulosDoCurso.length !== 1 ? "S" : ""
                        }}
                    </span>
                </div>

                <div v-if="loadingModulosCurso" class="py-6 flex justify-center">
                    <div class="ed-spinner" />
                </div>

                <div
                    v-else-if="modulosDoCurso.length === 0"
                    class="ed-empty-box ed-empty-box--sm"
                >
                    <p
                        class="text-xs"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Nenhum módulo vinculado a este curso.
                    </p>
                </div>

                <div v-else class="flex flex-col gap-2">
                    <div
                        v-for="mc in modulosDoCurso"
                        :key="mc.id_modulo"
                        class="ed-grade-row"
                    >
                        <div class="ed-grade-ordem ed-label-sm tabular-nums">
                            {{ mc.ordem ?? 0 }}
                        </div>

                        <div class="flex-1 min-w-0 px-3.5 py-2.5 flex flex-col gap-1">
                            <p class="text-sm font-semibold truncate">
                                {{ mc.nome_modulo }}
                            </p>
                            <div class="flex items-center gap-3 flex-wrap">
                                <span
                                    v-if="mc.carga_horaria"
                                    class="ed-label-sm tabular-nums inline-flex items-center gap-1"
                                    style="color: var(--ed-secondary)"
                                >
                                    <Icon name="ph:clock-bold" class="w-3 h-3" />
                                    {{ mc.carga_horaria }} min
                                </span>
                                <span
                                    v-if="stripHtml(mc.descricao)"
                                    class="text-xs truncate max-w-xs"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    {{ stripHtml(mc.descricao).substring(0, 80) }}
                                </span>
                            </div>
                        </div>

                        <button
                            type="button"
                            class="ed-grade-remove"
                            title="Remover da Grade"
                            aria-label="Remover módulo da grade"
                            @click="$emit('removeModulo', mc.id_modulo)"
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

.ed-count-badge {
    padding: 2px 8px;
    border-radius: 2px;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-grade-row {
    display: flex;
    align-items: stretch;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
    transition: border-color 100ms ease-out;
}

.ed-grade-row:hover {
    border-color: var(--ed-on-surface);
}

.ed-grade-ordem {
    width: 40px;
    flex-shrink: 0;
    display: flex;
    align-items: center;
    justify-content: center;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-right: 1px solid var(--ed-outline-variant);
}

.ed-grade-remove {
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

.ed-grade-remove:hover {
    background-color: var(--ed-error-container);
    color: var(--ed-error);
}
</style>
