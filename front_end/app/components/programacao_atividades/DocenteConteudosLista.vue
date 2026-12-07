<script setup lang="ts">
import { useDocenteEntregas } from "~/composables/programacao_atividades/useDocenteEntregas";

defineProps<{
    ctx: ReturnType<typeof useDocenteEntregas>;
}>();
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
                        name="ph:file-text-bold"
                        class="w-3.5 h-3.5 shrink-0"
                        style="color: var(--ed-secondary)"
                    />
                    Conteúdos com entregas
                </span>
                <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                    {{ ctx.conteudosExibidos.value.length }}
                </span>
            </div>

            <label class="relative flex items-center w-full">
                <Icon
                    name="ph:magnifying-glass-bold"
                    class="ed-search-icon w-3.5 h-3.5"
                />
                <input
                    v-model="ctx.busca.value"
                    type="search"
                    placeholder="Buscar conteúdo..."
                    aria-label="Buscar conteúdo"
                    class="ed-input ed-input--search"
                />
            </label>

            <div class="flex items-center gap-1.5 flex-wrap">
                <button
                    type="button"
                    class="ed-chip-btn"
                    :class="{ 'ed-chip-btn--active': !ctx.filtroTipo.value }"
                    @click="ctx.filtroTipo.value = null"
                >
                    Todos
                </button>
                <button
                    type="button"
                    class="ed-chip-btn"
                    :class="{
                        'ed-chip-btn--active':
                            ctx.filtroTipo.value === 'atividade',
                    }"
                    @click="
                        ctx.filtroTipo.value =
                            ctx.filtroTipo.value === 'atividade'
                                ? null
                                : 'atividade'
                    "
                >
                    Atividades
                </button>
                <button
                    type="button"
                    class="ed-chip-btn"
                    :class="{
                        'ed-chip-btn--active':
                            ctx.filtroTipo.value === 'avaliacao',
                    }"
                    @click="
                        ctx.filtroTipo.value =
                            ctx.filtroTipo.value === 'avaliacao'
                                ? null
                                : 'avaliacao'
                    "
                >
                    Avaliações
                </button>

                <label class="ed-check-label ml-auto">
                    <input
                        v-model="ctx.soPendentes.value"
                        type="checkbox"
                        class="ed-checkbox"
                    />
                    <span>Só pendentes</span>
                </label>
            </div>
        </div>

        <!-- Lista -->
        <div
            class="flex-1 min-h-0 overflow-y-auto p-2.5 ed-scrollbar flex flex-col gap-1.5"
        >
            <div
                v-if="ctx.loadingConteudos.value"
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
                v-else-if="ctx.conteudosExibidos.value.length === 0"
                class="flex flex-col items-center justify-center py-16 px-4 text-center gap-2"
            >
                <Icon
                    name="ph:file-dashed-bold"
                    class="w-8 h-8"
                    style="color: var(--ed-outline)"
                />
                <p
                    class="text-xs font-semibold"
                    style="color: var(--ed-on-surface)"
                >
                    Nenhum conteúdo com entregas
                </p>
                <p
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Ajuste os filtros ou aguarde entregas
                </p>
            </div>

            <template v-else>
                <button
                    v-for="c in ctx.conteudosExibidos.value"
                    :key="c.id_conteudo"
                    type="button"
                    class="doc-row"
                    :class="{
                        'doc-row--ativa':
                            ctx.conteudoSelecionado.value?.id_conteudo ===
                            c.id_conteudo,
                    }"
                    @click="ctx.selecionarConteudo(c)"
                >
                    <span class="tipo" :class="'tipo--' + c.tipo">
                        {{ c.tipo === "atividade" ? "Atv" : "Ava" }}
                    </span>
                    <span class="doc-titulo">{{ c.titulo }}</span>
                    <span
                        v-if="!c.eh_meu"
                        class="badge-leitura"
                        title="Somente leitura — conteúdo de programa que você leciona"
                    >
                        <Icon
                            name="ph:lock-simple-bold"
                            class="w-3.5 h-3.5"
                            aria-label="Somente leitura"
                        />
                    </span>
                    <span
                        class="badge-pend tabular-nums"
                        :class="{ 'badge-pend--zero': c.qtd_pendentes === 0 }"
                        :title="
                            c.qtd_pendentes + ' pendente(s) de ' + c.qtd_total
                        "
                    >
                        {{ c.qtd_pendentes }}/{{ c.qtd_total }}
                    </span>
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

.ed-check-label {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    font-family: var(--ed-font-mono);
    font-size: 10px;
    line-height: 14px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    white-space: nowrap;
}

.ed-checkbox {
    width: 13px;
    height: 13px;
    accent-color: var(--ed-secondary);
    cursor: pointer;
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

.tipo {
    font-family: var(--ed-font-mono);
    font-size: 10px;
    line-height: 12px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.06em;
    padding: 2px 6px;
    border-radius: 2px;
    flex-shrink: 0;
}

.tipo--atividade {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.tipo--avaliacao {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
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

.badge-leitura {
    display: inline-flex;
    align-items: center;
    color: var(--ed-warning);
    flex-shrink: 0;
}

.badge-pend {
    font-family: var(--ed-font-mono);
    font-size: 10px;
    line-height: 14px;
    font-weight: 600;
    padding: 2px 7px;
    border-radius: 2px;
    flex-shrink: 0;
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.badge-pend--zero {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}
</style>
