<script setup lang="ts">
import type { UseDocentesEditaisReturn } from "~/composables/docentes/useDocentesEditais";

const props = defineProps<{
    ctx: UseDocentesEditaisReturn;
}>();

const emit = defineEmits<{
    (e: "novo-edital"): void;
    (e: "editar-edital", edital: any): void;
}>();

async function handleExcluir(id: string) {
    if (confirm("Excluir este edital? As inscrições também serão removidas.")) {
        await props.ctx.excluirEdital(id);
    }
}

function formatDate(d: string) {
    if (!d) return "—";
    return new Date(d + "T00:00:00").toLocaleDateString("pt-BR");
}
</script>

<template>
    <div class="flex flex-col gap-5">
        <!-- Toolbar / Section Header -->
        <div
            class="flex items-center justify-between gap-3 pb-3 border-b flex-wrap"
            style="border-color: var(--ed-outline-variant)"
        >
            <div class="flex items-center gap-3 flex-wrap">
                <span
                    class="ed-label-md uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Editais de Seleção
                </span>
                <span
                    class="ed-label-sm uppercase tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ ctx.editais.value.length }} EDITAL(IS)
                </span>
            </div>

            <button
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="emit('novo-edital')"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Novo Edital</span>
            </button>
        </div>

        <!-- Loading -->
        <div
            v-if="ctx.loading.value"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando editais...
            </span>
        </div>

        <!-- Empty -->
        <div
            v-else-if="ctx.editais.value.length === 0"
            class="ed-empty-box"
        >
            <Icon
                name="ph:clipboard-text-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhum edital criado</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Crie editais para selecionar novos docentes
            </p>
            <button
                type="button"
                class="ed-btn-primary mt-5 inline-flex items-center gap-2 px-5 py-2.5"
                @click="emit('novo-edital')"
            >
                <Icon name="ph:plus-bold" class="w-4 h-4" />
                <span>Criar Primeiro Edital</span>
            </button>
        </div>

        <!-- Grid -->
        <div v-else class="grid grid-cols-1 lg:grid-cols-2 gap-4">
            <article
                v-for="edital in ctx.editais.value"
                :key="edital.id"
                class="ed-card"
            >
                <header
                    class="flex items-start justify-between gap-3 pb-3 border-b"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex items-start gap-3 min-w-0 flex-1">
                        <div class="ed-card-icon">
                            <Icon name="ph:clipboard-text-bold" class="w-4 h-4" />
                        </div>
                        <div class="flex flex-col gap-1.5 min-w-0 flex-1">
                            <h3 class="text-base font-semibold leading-snug truncate">
                                {{ edital.nome }}
                            </h3>
                            <div class="flex items-center gap-2 flex-wrap">
                                <EdStatusPill
                                    :label="
                                        edital.status === 'ativo'
                                            ? 'Ativo'
                                            : 'Inativo'
                                    "
                                    :variant="
                                        edital.status === 'ativo'
                                            ? 'success'
                                            : 'neutral'
                                    "
                                />
                            </div>
                        </div>
                    </div>

                    <div class="flex items-center gap-1.5 shrink-0">
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Editar"
                            aria-label="Editar edital"
                            @click="emit('editar-edital', edital)"
                        >
                            <Icon name="ph:pencil-simple-bold" class="w-3.5 h-3.5" />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn ed-mini-btn--danger"
                            title="Excluir"
                            aria-label="Excluir edital"
                            @click="handleExcluir(edital.id)"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </header>

                <p
                    v-if="edital.descricao"
                    class="text-xs leading-relaxed line-clamp-2"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ edital.descricao }}
                </p>

                <footer
                    class="flex items-center justify-between gap-3 flex-wrap pt-1"
                >
                    <span
                        class="ed-label-sm uppercase tabular-nums inline-flex items-center gap-1.5"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        <Icon name="ph:calendar-bold" class="w-3.5 h-3.5 shrink-0" />
                        {{ formatDate(edital.data_ini) }} —
                        {{ formatDate(edital.data_fim) }}
                    </span>

                    <span
                        class="ed-label-sm uppercase tabular-nums inline-flex items-center gap-1.5"
                        style="color: var(--ed-secondary)"
                    >
                        <Icon name="ph:users-bold" class="w-3.5 h-3.5 shrink-0" />
                        {{ edital.qtd_inscricoes }} inscrição(ões)
                    </span>
                </footer>
            </article>
        </div>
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

.ed-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 18px 20px;
    display: flex;
    flex-direction: column;
    gap: 12px;
    transition: border-color 100ms ease-out;
}

.ed-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-card-icon {
    width: 36px;
    height: 36px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-mini-btn {
    width: 30px;
    height: 30px;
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
