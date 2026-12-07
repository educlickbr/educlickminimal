<script setup lang="ts">
import type { useFormulariosPerguntas } from "~/composables/formularios/useFormulariosPerguntas";

defineProps<{
    perguntasCtx: ReturnType<typeof useFormulariosPerguntas>;
}>();
</script>

<template>
    <div class="flex flex-col gap-6">
        <!-- Loading -->
        <div
            v-if="perguntasCtx.loading.value"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando perguntas...
            </span>
        </div>

        <!-- Empty -->
        <div
            v-else-if="perguntasCtx.perguntas.value.length === 0"
            class="ed-empty-box"
        >
            <Icon
                name="ph:question-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhuma pergunta cadastrada</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Crie perguntas para usar nos seus formulários
            </p>
            <button
                type="button"
                class="ed-btn-primary mt-5 inline-flex items-center gap-2 px-5 py-2.5"
                @click="perguntasCtx.openNova"
            >
                <Icon name="ph:plus-bold" class="w-4 h-4" />
                <span>Cadastrar Primeira Pergunta</span>
            </button>
        </div>

        <!-- Grid -->
        <div v-else class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
            <article
                v-for="p in perguntasCtx.perguntas.value"
                :key="p.id"
                class="ed-perg-card"
                :class="{ 'ed-perg-card--global': p.global }"
                @click="!p.global && perguntasCtx.openEditar(p)"
            >
                <header
                    class="flex items-center justify-between gap-3 pb-3 border-b"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex items-center gap-2.5 min-w-0">
                        <div
                            class="ed-perg-avatar"
                            :class="{ 'ed-perg-avatar--global': p.global }"
                        >
                            {{ (p.label || "?").charAt(0).toUpperCase() }}
                        </div>
                        <div class="flex flex-wrap items-center gap-1.5">
                            <span
                                v-if="p.global"
                                class="ed-badge ed-badge--warning ed-label-sm uppercase inline-flex items-center gap-1"
                            >
                                <Icon name="ph:globe-bold" class="w-3 h-3" />
                                GLOBAL
                            </span>
                            <span
                                class="ed-badge ed-badge--accent ed-label-sm uppercase"
                            >
                                {{ p.tipo_pergunta }}
                            </span>
                        </div>
                    </div>

                    <div
                        v-if="!p.global"
                        class="flex items-center gap-1 shrink-0"
                        @click.stop
                    >
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Editar"
                            aria-label="Editar pergunta"
                            @click="perguntasCtx.openEditar(p)"
                        >
                            <Icon name="ph:pencil-simple-bold" class="w-3.5 h-3.5" />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn ed-mini-btn--danger"
                            title="Excluir"
                            aria-label="Excluir pergunta"
                            @click="perguntasCtx.handleDelete(p.id)"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </header>

                <div class="flex flex-col gap-1.5 min-w-0">
                    <h3 class="text-base font-semibold leading-snug truncate">
                        {{ p.label }}
                    </h3>
                    <p
                        class="ed-label-sm flex items-center gap-1.5 truncate tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        <Icon name="ph:arrow-right-bold" class="w-3 h-3 shrink-0" />
                        <span class="truncate">{{ p.nome_interno }}</span>
                    </p>
                </div>
            </article>
        </div>

        <FormulariosModalPergunta
            v-if="perguntasCtx.showModal.value"
            v-model="perguntasCtx.showModal.value"
            :isEdit="perguntasCtx.isEdit.value"
            :initialData="perguntasCtx.editData.value"
            :onSave="perguntasCtx.handleSave"
            @saved="perguntasCtx.handleSaved"
        />
    </div>
</template>

<style scoped>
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

.ed-perg-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 16px 20px;
    display: flex;
    flex-direction: column;
    gap: 12px;
    cursor: pointer;
    transition: border-color 100ms ease-out;
}

.ed-perg-card:hover:not(.ed-perg-card--global) {
    border-color: var(--ed-on-surface);
}

.ed-perg-card--global {
    cursor: default;
}

.ed-perg-avatar {
    width: 34px;
    height: 34px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    font-family: var(--ed-font-display);
    font-weight: 700;
    font-size: 14px;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-perg-avatar--global {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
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

.ed-badge--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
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
</style>
