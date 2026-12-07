<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
    savedModuloId: string | null;
    editingPlanoId: string | null;
    formPlano: {
        id_componente: string | null;
        titulo_plano: string;
        ementa: string | null;
    };
    componentesParaPlano: { id: string; nome_componente: string }[];
    planos: any[];
    loadingPlanos: boolean;
    loadingPlano: boolean;
}>();

defineEmits<{
    savePlano: [];
    resetPlano: [];
    editPlano: [p: any];
    deletePlano: [id: string];
}>();

const opcoesComponentesPlano = computed(() => [
    { value: "", label: "SELECIONE O COMPONENTE" },
    ...props.componentesParaPlano.map((c) => ({
        value: c.id,
        label: c.nome_componente,
    })),
]);

const componentePlanoModel = computed({
    get: () => props.formPlano.id_componente || "",
    set: (v: string) => {
        props.formPlano.id_componente = v || null;
    },
});

function stripHtml(html: string | null | undefined): string {
    if (!html) return "";
    return html.replace(/<[^>]*>/g, "").trim();
}
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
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
                Para gerenciar os planos de aula, salve as informações gerais do módulo.
            </p>
        </div>

        <div v-else class="flex flex-col gap-5">
            <!-- Form plano -->
            <section class="ed-subpanel">
                <div class="ed-section-head">
                    <h4
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-secondary)"
                    >
                        01 / {{ editingPlanoId ? "EDITAR" : "ADICIONAR" }} PLANO DE AULA
                    </h4>
                </div>

                <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                    <div class="ed-field-group">
                        <span class="ed-field-label ed-label-sm uppercase">
                            COMPONENTE CURRICULAR
                        </span>
                        <EdDropdown
                            v-model="componentePlanoModel"
                            :options="opcoesComponentesPlano"
                            aria-label="Componente curricular"
                            variant="outlined"
                        />
                    </div>

                    <label class="ed-field-group">
                        <span class="ed-field-label ed-label-sm uppercase">
                            TÍTULO DO PLANO
                        </span>
                        <input
                            v-model="formPlano.titulo_plano"
                            type="text"
                            placeholder="Ex: Introdução ao Minimax"
                            class="ed-input"
                        />
                    </label>
                </div>

                <div class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        EMENTA / CONTEÚDO
                    </span>
                    <div class="ed-richtext-wrap">
                        <RichTextEditor
                            v-model="formPlano.ementa"
                            placeholder="Detalhe o conteúdo e os requisitos da aula..."
                        />
                    </div>
                </div>

                <div class="flex flex-wrap justify-end gap-2">
                    <button
                        v-if="editingPlanoId"
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        @click="$emit('resetPlano')"
                    >
                        Cancelar
                    </button>
                    <button
                        type="button"
                        class="ed-btn-primary px-4 py-2"
                        :disabled="loadingPlano"
                        @click="$emit('savePlano')"
                    >
                        {{
                            loadingPlano
                                ? "Salvando..."
                                : editingPlanoId
                                  ? "Atualizar Plano"
                                  : "Adicionar Plano"
                        }}
                    </button>
                </div>
            </section>

            <!-- Lista de planos -->
            <section class="flex flex-col gap-3">
                <div class="flex items-center justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        02 / PLANOS CADASTRADOS
                    </span>
                    <span class="ed-count-badge ed-label-sm tabular-nums">
                        {{ planos.length }}
                    </span>
                </div>

                <div v-if="loadingPlanos" class="py-6 flex justify-center">
                    <div class="ed-spinner" />
                </div>

                <div
                    v-else-if="planos.length === 0"
                    class="ed-empty-box ed-empty-box--sm"
                >
                    <p
                        class="text-xs"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Nenhum plano associado a este módulo.
                    </p>
                </div>

                <div v-else class="flex flex-col gap-2">
                    <div
                        v-for="p in planos"
                        :key="p.id"
                        class="ed-plano-row"
                    >
                        <div class="flex flex-col gap-1 min-w-0 flex-1">
                            <div class="flex items-center gap-2 flex-wrap">
                                <span
                                    class="ed-badge ed-badge--accent ed-label-sm uppercase"
                                >
                                    {{ p.nome_componente }}
                                </span>
                                <h5 class="text-sm font-semibold truncate">
                                    {{ p.titulo_plano }}
                                </h5>
                            </div>
                            <p
                                class="text-xs truncate"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ stripHtml(p.ementa) || "Sem ementa" }}
                            </p>
                        </div>

                        <div class="flex items-center gap-1 shrink-0">
                            <button
                                type="button"
                                class="ed-mini-btn"
                                title="Editar plano"
                                aria-label="Editar plano"
                                @click="$emit('editPlano', p)"
                            >
                                <Icon name="ph:pencil-simple-bold" class="w-3.5 h-3.5" />
                            </button>
                            <button
                                type="button"
                                class="ed-mini-btn ed-mini-btn--danger"
                                title="Excluir Plano"
                                aria-label="Excluir plano"
                                @click="$emit('deletePlano', p.id!)"
                            >
                                <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                            </button>
                        </div>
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

.ed-count-badge {
    padding: 2px 8px;
    border-radius: 2px;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-badge {
    padding: 2px 7px;
    border-radius: 2px;
    white-space: nowrap;
}

.ed-badge--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-plano-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    transition: border-color 100ms ease-out;
}

.ed-plano-row:hover {
    border-color: var(--ed-on-surface);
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

.ed-richtext-wrap :deep(.rounded-t-lg) {
    background-color: var(--ed-surface-low) !important;
    border-color: var(--ed-outline-variant) !important;
    border-radius: 4px 4px 0 0 !important;
}

.ed-richtext-wrap :deep(.rounded-b-lg) {
    background-color: var(--ed-surface-lowest) !important;
    border-color: var(--ed-outline-variant) !important;
    color: var(--ed-on-surface) !important;
    border-radius: 0 0 4px 4px !important;
}

.ed-richtext-wrap :deep(.prose-editor),
.ed-richtext-wrap :deep(.prose-editor h3),
.ed-richtext-wrap :deep(.prose-editor strong) {
    color: var(--ed-on-surface);
}

.ed-richtext-wrap :deep(.prose-editor h2) {
    color: var(--ed-secondary);
}

.ed-richtext-wrap :deep(.prose-editor p.is-editor-empty:first-child::before) {
    color: var(--ed-outline);
}

.ed-richtext-wrap :deep(button) {
    color: var(--ed-on-surface-variant);
    border-radius: 2px;
}

.ed-richtext-wrap :deep(button:hover) {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
}

.ed-richtext-wrap :deep(button.bg-primary) {
    background-color: var(--ed-primary) !important;
    color: var(--ed-on-primary) !important;
}
</style>
