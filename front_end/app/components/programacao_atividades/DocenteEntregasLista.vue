<script setup lang="ts">
import { useDocenteEntregas } from "~/composables/programacao_atividades/useDocenteEntregas";

defineProps<{
    ctx: ReturnType<typeof useDocenteEntregas>;
}>();

function inicial(nome: string): string {
    if (!nome) return "?";
    const partes = nome.trim().split(/\s+/);
    return (partes[0]?.[0] || "").toUpperCase();
}

function tooltipCorrigido(e: any): string {
    if (e.corrigido_em) {
        const d = new Date(e.corrigido_em);
        const data =
            d.toLocaleDateString("pt-BR") +
            " às " +
            d.toLocaleTimeString("pt-BR", {
                hour: "2-digit",
                minute: "2-digit",
            });
        return (
            "Corrigido" +
            (e.corrigido_por_nome ? " por " + e.corrigido_por_nome : "") +
            " em " +
            data
        );
    }
    return "Corrigido";
}
</script>

<template>
    <div class="flex flex-col flex-1 min-h-0">
        <!-- Barra de filtros -->
        <div
            class="px-3.5 py-3 border-b flex flex-col gap-2.5 shrink-0"
            style="
                border-color: var(--ed-outline-variant);
                background-color: var(--ed-surface-low);
            "
        >
            <div class="flex items-center justify-between gap-2">
                <span
                    class="flex items-center gap-1.5 ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    <Icon
                        name="ph:users-three-bold"
                        class="w-3.5 h-3.5 shrink-0"
                        style="color: var(--ed-secondary)"
                    />
                    Alunos com entrega
                </span>
                <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                    {{ ctx.entregasExibidas.value.length }}
                </span>
            </div>

            <label class="relative flex items-center w-full">
                <Icon
                    name="ph:magnifying-glass-bold"
                    class="ed-search-icon w-3.5 h-3.5"
                />
                <input
                    v-model="ctx.buscaAluno.value"
                    type="search"
                    placeholder="Buscar aluno..."
                    aria-label="Buscar aluno"
                    class="ed-input ed-input--search"
                />
            </label>

            <div class="flex items-center gap-1.5 flex-wrap">
                <span
                    class="ed-label-sm uppercase mr-1"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Status
                </span>
                <button
                    type="button"
                    class="ed-chip-btn"
                    :class="{
                        'ed-chip-btn--active': !ctx.soPendentesEntregas.value,
                    }"
                    @click="ctx.soPendentesEntregas.value = false"
                >
                    Todas
                </button>
                <button
                    type="button"
                    class="ed-chip-btn"
                    :class="{
                        'ed-chip-btn--active': ctx.soPendentesEntregas.value,
                    }"
                    @click="ctx.soPendentesEntregas.value = true"
                >
                    Pendentes
                </button>
            </div>
        </div>

        <!-- Lista -->
        <div
            class="flex-1 min-h-0 overflow-y-auto p-2.5 ed-scrollbar flex flex-col gap-1.5"
        >
            <div
                v-if="ctx.loadingEntregas.value"
                class="flex flex-col items-center justify-center py-16 gap-3"
            >
                <div class="ed-spinner" />
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Carregando...
                </span>
            </div>

            <div
                v-else-if="ctx.entregasExibidas.value.length === 0"
                class="flex flex-col items-center justify-center py-16 px-4 text-center gap-2"
            >
                <Icon
                    name="ph:user-dashed-bold"
                    class="w-8 h-8"
                    style="color: var(--ed-outline)"
                />
                <p
                    class="text-xs font-semibold"
                    style="color: var(--ed-on-surface)"
                >
                    Nenhum aluno encontrado
                </p>
                <p
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Ajuste a busca ou o filtro
                </p>
            </div>

            <template v-else>
                <button
                    v-for="e in ctx.entregasExibidas.value"
                    :key="e.id_submissao"
                    type="button"
                    class="doc-row"
                    :class="{
                        'doc-row--ativa':
                            ctx.entregaSelecionada.value?.id_submissao ===
                            e.id_submissao,
                    }"
                    @click="ctx.selecionarEntrega(e)"
                >
                    <span class="avatar">{{ inicial(e.aluno_nome) }}</span>
                    <span class="doc-titulo">{{ e.aluno_nome }}</span>
                    <span
                        v-if="e.tentativa > 1"
                        class="badge-tentativa tabular-nums"
                        title="Tentativa"
                    >
                        T{{ e.tentativa }}
                    </span>
                    <span
                        v-if="e.nota !== null && e.nota !== undefined"
                        class="badge-nota tabular-nums"
                        :title="tooltipCorrigido(e)"
                    >
                        {{ e.nota }}
                    </span>
                    <EdStatusPill
                        v-else
                        label="Pendente"
                        variant="warning"
                        title="Aguardando correção"
                    />
                </button>
            </template>
        </div>
    </div>
</template>

<style scoped>
.ed-count-pill {
    padding: 2px 7px;
    border-radius: 2px;
    background-color: var(--ed-surface-lowest);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface);
    white-space: nowrap;
}

.ed-search-icon {
    position: absolute;
    left: 10px;
    color: var(--ed-on-surface-variant);
    pointer-events: none;
}

.ed-input {
    width: 100%;
    padding: 7px 10px;
    border-radius: 4px !important;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-body);
    font-size: 12px;
    line-height: 16px;
    box-shadow: none !important;
    outline: none !important;
    transition: border-color 120ms ease-out;
}

.ed-input--search {
    padding-left: 32px !important;
}

.ed-input::placeholder {
    color: var(--ed-outline) !important;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
}

.ed-chip-btn {
    padding: 4px 10px;
    border-radius: 2px;
    font-family: var(--ed-font-mono);
    font-size: 10px;
    line-height: 14px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition:
        border-color 120ms ease-out,
        background-color 120ms ease-out,
        color 120ms ease-out;
    white-space: nowrap;
}

.ed-chip-btn:hover {
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-chip-btn--active {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-color: var(--ed-secondary);
}

.doc-row {
    display: flex;
    align-items: center;
    gap: 8px;
    width: 100%;
    padding: 9px 10px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    cursor: pointer;
    transition:
        border-color 120ms ease-out,
        background-color 120ms ease-out;
    text-align: left;
}

.doc-row:hover {
    background-color: var(--ed-surface-container);
    border-color: var(--ed-secondary);
}

.doc-row--ativa {
    background-color: var(--ed-secondary-container);
    border-color: var(--ed-secondary);
}

.avatar {
    width: 28px;
    height: 28px;
    border-radius: 4px;
    background-color: var(--ed-secondary-container);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-secondary-container);
    display: flex;
    align-items: center;
    justify-content: center;
    font-family: var(--ed-font-display);
    font-size: 11px;
    font-weight: 700;
    flex-shrink: 0;
}

.doc-titulo {
    font-size: 12px;
    font-weight: 600;
    color: var(--ed-on-surface);
    flex: 1;
    min-width: 0;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.badge-tentativa {
    font-family: var(--ed-font-mono);
    font-size: 10px;
    line-height: 14px;
    font-weight: 600;
    color: var(--ed-on-surface-variant);
    background-color: var(--ed-surface-lowest);
    border: 1px solid var(--ed-outline-variant);
    padding: 2px 6px;
    border-radius: 2px;
    flex-shrink: 0;
}

.badge-nota {
    font-family: var(--ed-font-mono);
    font-size: 11px;
    line-height: 14px;
    font-weight: 600;
    color: var(--ed-on-success-container);
    background-color: var(--ed-success-container);
    padding: 2px 7px;
    border-radius: 2px;
    flex-shrink: 0;
}
</style>
