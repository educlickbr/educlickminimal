<script setup lang="ts">
import { computed, onMounted } from "vue";
import { useProgAtividadesRepositorio } from "~/composables/programacao_atividades/useProgAtividadesRepositorio";
import ModalProgAtividadesConteudo from "~/components/programacao_atividades/ModalProgAtividadesConteudo.vue";
import ModalProgAtividadesBloco from "~/components/programacao_atividades/ModalProgAtividadesBloco.vue";

const props = defineProps<{
    ctx: ReturnType<typeof useProgAtividadesRepositorio>;
}>();

const emit = defineEmits<{
    (e: "mutated"): void;
}>();

const ctx = props.ctx;

const visaoOptions = [
    { key: "conteudos", label: "Conteúdos" },
    { key: "blocos", label: "Blocos" },
];

const tiposFiltro = [
    { value: "todos", label: "Todos" },
    { value: "material", label: "Material" },
    { value: "atividade", label: "Atividade" },
    { value: "avaliacao", label: "Questionário" },
];

function filtrarPorTipo(valor: string | null) {
    ctx.filtroTipo.value = valor === "todos" ? null : valor;
}

function tipoLabel(tipo: string): string {
    if (tipo === "avaliacao") return "Questionário";
    if (tipo === "atividade") return "Atividade";
    return "Material";
}

function onAlternarVisao(v: string) {
    if (v === "conteudos" || v === "blocos") {
        ctx.alternarVisao(v);
    }
}

async function confirmarExclusao() {
    await ctx.handleDelete();
    emit("mutated");
}

const confirmMessage = computed(() =>
    ctx.deleteTargetType.value === "conteudo"
        ? "Este conteúdo será removido de todos os blocos e associações."
        : "Os conteúdos vinculados dentro deste bloco não serão excluídos.",
);

onMounted(() => {
    void ctx.fetchConteudos();
    void ctx.fetchBlocos();
});
</script>

<template>
    <div class="flex flex-col gap-5 flex-1 min-h-0">
        <!-- Toolbar: Sub-abas à esquerda + Botão Primário à direita (desktop e mobile) -->
        <div
            class="flex flex-wrap items-center justify-between gap-3 pb-3 border-b shrink-0"
            style="border-color: var(--ed-outline-variant)"
        >
            <EdTabs
                :modelValue="ctx.visao.value"
                :options="visaoOptions"
                ariaLabel="Visões do repositório"
                compact
                @update:modelValue="onAlternarVisao"
            />

            <button
                v-if="ctx.visao.value === 'conteudos'"
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="ctx.openNovoConteudo()"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Novo Conteúdo</span>
            </button>
            <button
                v-else
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="ctx.openNovoBloco()"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Novo Bloco</span>
            </button>
        </div>

        <!-- ═══ VISÃO: CONTEÚDOS ═══ -->
        <template v-if="ctx.visao.value === 'conteudos'">
            <!-- Filter Matrix -->
            <section
                aria-label="Filtros do repositório"
                class="ed-filter-box shrink-0 p-3 flex flex-wrap items-center gap-2.5"
            >
                <label class="relative flex items-center flex-1 min-w-[200px]">
                    <Icon
                        name="ph:magnifying-glass-bold"
                        class="ed-search-icon w-4 h-4"
                    />
                    <input
                        v-model="ctx.busca.value"
                        type="search"
                        placeholder="Buscar conteúdo..."
                        aria-label="Buscar conteúdo"
                        class="ed-search-input"
                    />
                </label>

                <div class="flex items-center gap-1.5 flex-wrap">
                    <button
                        v-for="t in tiposFiltro"
                        :key="t.value"
                        type="button"
                        @click="filtrarPorTipo(t.value)"
                        class="ed-chip-btn"
                        :class="{
                            'ed-chip-btn--active':
                                ctx.filtroTipo.value === t.value ||
                                (!ctx.filtroTipo.value && t.value === 'todos'),
                        }"
                    >
                        {{ t.label }}
                    </button>
                </div>

                <button
                    type="button"
                    @click="ctx.filtroMeus.value = !ctx.filtroMeus.value"
                    class="ed-chip-btn"
                    :class="{ 'ed-chip-btn--active': ctx.filtroMeus.value }"
                >
                    Só meus
                </button>
            </section>

            <!-- Loading -->
            <div
                v-if="ctx.loadingConteudos.value"
                class="py-16 flex flex-col items-center justify-center gap-3"
            >
                <div class="ed-spinner" />
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Carregando conteúdos...
                </span>
            </div>

            <!-- List + Paginação -->
            <template v-else>
                <div
                    v-if="ctx.conteudos.value.length === 0"
                    class="ed-empty-box flex-1"
                >
                    <Icon
                        name="ph:file-dashed-bold"
                        class="w-9 h-9 mb-3"
                        style="color: var(--ed-outline)"
                    />
                    <p class="text-base font-semibold">
                        Nenhum conteúdo encontrado
                    </p>
                    <p
                        class="ed-label-sm uppercase mt-1"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Tente ajustar os filtros ou crie um novo conteúdo
                    </p>
                </div>

                <div
                    v-else
                    class="flex-1 min-h-0 lg:overflow-y-auto ed-scrollbar pr-0.5"
                >
                    <div class="grid grid-cols-1 md:grid-cols-2 gap-3 pb-2">
                        <article
                            v-for="c in ctx.conteudos.value"
                            :key="c.id"
                            class="ed-item-card group"
                            @click="ctx.openEditarConteudo(c)"
                        >
                            <div class="ed-item-accent-bar" />
                            <div class="ed-item-card-inner">
                                <div class="flex items-center gap-2">
                                    <span
                                        class="ed-tipo-badge"
                                        :class="`ed-tipo--${c.tipo}`"
                                    >
                                        {{ tipoLabel(c.tipo) }}
                                    </span>

                                    <div
                                        class="ml-auto flex items-center gap-1.5 sm:opacity-0 sm:group-hover:opacity-100 transition-opacity"
                                        @click.stop
                                    >
                                        <button
                                            type="button"
                                            class="ed-icon-btn w-7 h-7"
                                            title="Editar conteúdo"
                                            @click="ctx.openEditarConteudo(c)"
                                        >
                                            <Icon
                                                name="ph:pencil-simple-bold"
                                                class="w-3.5 h-3.5"
                                            />
                                        </button>
                                        <button
                                            type="button"
                                            class="ed-icon-btn ed-icon-btn--danger w-7 h-7"
                                            title="Excluir conteúdo"
                                            @click="
                                                ctx.confirmDelete(
                                                    c.id,
                                                    'conteudo',
                                                )
                                            "
                                        >
                                            <Icon
                                                name="ph:trash-bold"
                                                class="w-3.5 h-3.5"
                                            />
                                        </button>
                                    </div>
                                </div>

                                <h3 class="text-sm font-bold leading-snug">
                                    {{ c.titulo }}
                                </h3>

                                <p
                                    v-if="c.descricao"
                                    class="text-xs truncate"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    {{
                                        c.descricao
                                            .replace(/<[^>]*>/g, "")
                                            .substring(0, 110)
                                    }}
                                </p>

                                <div
                                    class="flex items-center gap-3 text-[11px] tabular-nums"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    <span
                                        v-if="c.criado_por_nome"
                                        style="color: var(--ed-secondary)"
                                    >
                                        {{ c.criado_por_nome }}
                                    </span>
                                    <span v-if="c.criado_em">
                                        {{
                                            new Date(
                                                c.criado_em,
                                            ).toLocaleDateString("pt-BR")
                                        }}
                                    </span>
                                </div>

                                <div
                                    v-if="c.blocos && c.blocos.length > 0"
                                    class="flex items-center gap-1.5 flex-wrap pt-1"
                                >
                                    <span
                                        class="ed-label-sm uppercase"
                                        style="
                                            color: var(--ed-on-surface-variant);
                                            font-size: 9px;
                                        "
                                    >
                                        Blocos:
                                    </span>
                                    <span
                                        v-for="b in c.blocos"
                                        :key="b.id"
                                        class="ed-bloco-tag"
                                    >
                                        {{ b.titulo }}
                                    </span>
                                </div>
                            </div>
                        </article>
                    </div>
                </div>

                <div v-if="ctx.totalPaginas.value > 1" class="shrink-0 mt-auto">
                    <EdPagination
                        :pagina="ctx.pagina.value"
                        :totalPaginas="ctx.totalPaginas.value"
                        @change="ctx.irParaPagina"
                    />
                </div>
            </template>
        </template>

        <!-- ═══ VISÃO: BLOCOS ═══ -->
        <template v-else>
            <div
                v-if="ctx.loadingBlocos.value"
                class="py-16 flex flex-col items-center justify-center gap-3"
            >
                <div class="ed-spinner" />
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Carregando blocos...
                </span>
            </div>

            <div
                v-else-if="ctx.blocos.value.length === 0"
                class="ed-empty-box flex-1"
            >
                <Icon
                    name="ph:squares-four-bold"
                    class="w-9 h-9 mb-3"
                    style="color: var(--ed-outline)"
                />
                <p class="text-base font-semibold">Nenhum bloco criado</p>
                <p
                    class="ed-label-sm uppercase mt-1"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Clique em "Novo Bloco" para começar
                </p>
            </div>

            <div
                v-else
                class="flex-1 min-h-0 lg:overflow-y-auto ed-scrollbar pr-0.5"
            >
                <div class="grid grid-cols-1 md:grid-cols-2 gap-3 pb-2">
                    <article
                        v-for="b in ctx.blocos.value"
                        :key="b.id"
                        class="ed-item-card group"
                        :class="{
                            'ed-item-card--expanded':
                                ctx.expandedBlocoId.value === b.id,
                        }"
                    >
                        <div
                            class="ed-item-accent-bar"
                            :style="
                                b.cor_ident
                                    ? { backgroundColor: b.cor_ident }
                                    : undefined
                            "
                        />
                        <div class="ed-item-card-inner">
                            <div class="flex items-center gap-2">
                                <div
                                    class="ed-bloco-avatar"
                                    :style="
                                        b.cor_ident
                                            ? {
                                                  backgroundColor: `color-mix(in srgb, ${b.cor_ident} 18%, var(--ed-surface-low))`,
                                                  borderColor: b.cor_ident,
                                                  color: 'var(--ed-on-surface)',
                                              }
                                            : undefined
                                    "
                                >
                                    {{ (b.titulo || "?").charAt(0).toUpperCase() }}
                                </div>

                                <div
                                    class="ml-auto flex items-center gap-1.5"
                                    @click.stop
                                >
                                    <button
                                        type="button"
                                        class="ed-icon-btn w-7 h-7"
                                        title="Ver conteúdos do bloco"
                                        @click="ctx.toggleExpandir(b.id)"
                                    >
                                        <Icon
                                            name="ph:caret-down-bold"
                                            class="w-3.5 h-3.5 transition-transform duration-150"
                                            :class="{
                                                'rotate-180':
                                                    ctx.expandedBlocoId.value ===
                                                    b.id,
                                            }"
                                        />
                                    </button>
                                    <button
                                        type="button"
                                        class="ed-icon-btn w-7 h-7"
                                        title="Editar bloco"
                                        @click="ctx.openEditarBloco(b)"
                                    >
                                        <Icon
                                            name="ph:pencil-simple-bold"
                                            class="w-3.5 h-3.5"
                                        />
                                    </button>
                                    <button
                                        type="button"
                                        class="ed-icon-btn ed-icon-btn--danger w-7 h-7"
                                        title="Excluir bloco"
                                        @click="ctx.confirmDelete(b.id, 'bloco')"
                                    >
                                        <Icon
                                            name="ph:trash-bold"
                                            class="w-3.5 h-3.5"
                                        />
                                    </button>
                                </div>
                            </div>

                            <h3 class="text-sm font-bold leading-snug">
                                {{ b.titulo }}
                            </h3>

                            <p
                                v-if="b.descricao"
                                class="text-xs truncate"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{
                                    b.descricao
                                        .replace(/<[^>]*>/g, "")
                                        .substring(0, 110)
                                }}
                            </p>

                            <div>
                                <span class="ed-bloco-count tabular-nums">
                                    {{ b.qtd_itens || 0 }} conteúdo(s)
                                </span>
                            </div>

                            <!-- Acordeão expansível inline dos conteúdos do bloco -->
                            <div
                                v-if="ctx.expandedBlocoId.value === b.id"
                                class="mt-2 pt-2.5 border-t flex flex-col gap-1.5"
                                style="border-color: var(--ed-outline-variant)"
                            >
                                <div
                                    v-if="ctx.loadingConteudosDoBloco.value"
                                    class="flex items-center gap-2 py-2"
                                >
                                    <div class="ed-spinner !w-4 !h-4" />
                                    <span
                                        class="ed-label-sm uppercase"
                                        style="color: var(--ed-on-surface-variant)"
                                    >
                                        Carregando...
                                    </span>
                                </div>
                                <div
                                    v-else-if="
                                        ctx.conteudosDoBloco.value.length === 0
                                    "
                                    class="text-xs py-2 text-center"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    Nenhum conteúdo neste bloco
                                </div>
                                <div
                                    v-for="item in ctx.conteudosDoBloco.value"
                                    :key="item.id"
                                    class="ed-expand-row"
                                >
                                    <span
                                        class="ed-tipo-badge mini"
                                        :class="`ed-tipo--${item.tipo}`"
                                    >
                                        {{ tipoLabel(item.tipo) }}
                                    </span>
                                    <span class="text-xs font-medium truncate">
                                        {{ item.titulo }}
                                    </span>
                                </div>
                            </div>
                        </div>
                    </article>
                </div>
            </div>
        </template>

        <!-- Modais dentro do layout -->
        <ModalProgAtividadesConteudo
            v-model="ctx.showModalConteudo.value"
            :isEdit="ctx.isEditConteudo.value"
            :initialData="ctx.editConteudoData.value"
            :onSave="ctx.handleSaveConteudo"
            :blocosDisponiveis="ctx.blocosDisponiveis.value"
            v-model:blocosSelecionados="ctx.blocosSelecionados.value"
            v-model:abaAtiva="ctx.modalAbaAtiva.value"
            :getEntidadeId="ctx.getEntidadeAtivaId"
            :carregarAvaliacao="ctx.carregarAvaliacao"
            @saved="
                ctx.fetchConteudos();
                emit('mutated');
            "
        />

        <ModalProgAtividadesBloco
            v-model="ctx.showModalBloco.value"
            :isEdit="ctx.isEditBloco.value"
            :initialData="ctx.editBlocoData.value"
            :onSave="ctx.handleSaveBloco"
            @saved="
                ctx.fetchBlocos();
                emit('mutated');
            "
        />

        <!-- Confirmação de Exclusão -->
        <EdModal
            v-model="ctx.showConfirmDelete.value"
            title="Confirmar Exclusão"
            eyebrow="REPOSITÓRIO • AÇÃO IRREVERSÍVEL"
            eyebrowTone="error"
            size="sm"
            closeButtonClass="ds-modal-close-btn"
        >
            <p class="text-sm leading-relaxed">
                {{ confirmMessage }}
            </p>

            <template #footer>
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2 text-xs"
                    :disabled="ctx.isDeleting.value"
                    @click="ctx.showConfirmDelete.value = false"
                >
                    Cancelar
                </button>
                <button
                    type="button"
                    class="ed-btn-danger inline-flex items-center gap-2 px-4 py-2 text-xs"
                    :disabled="ctx.isDeleting.value"
                    @click="confirmarExclusao"
                >
                    <span v-if="ctx.isDeleting.value" class="ed-spinner !w-3.5 !h-3.5" />
                    <span>Excluir</span>
                </button>
            </template>
        </EdModal>
    </div>
</template>

<style scoped>
.ed-filter-box {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

.ed-search-icon {
    position: absolute;
    left: 12px;
    color: var(--ed-on-surface-variant);
    pointer-events: none;
}

.ed-search-input {
    width: 100%;
    padding: 8px 12px 8px 34px !important;
    border-radius: 4px !important;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-size: 0.8125rem;
    outline: none;
}

.ed-search-input:focus {
    border-color: var(--ed-border-strong) !important;
}

.ed-chip-btn {
    padding: 5px 11px;
    border-radius: 2px;
    font-family: var(--ed-font-mono);
    font-size: 0.6875rem;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition: all 0.15s ease;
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

.ed-item-card {
    position: relative;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
    cursor: pointer;
    transition:
        border-color 0.2s ease,
        transform 0.2s ease,
        background-color 0.2s ease;
}

.ed-item-card:hover {
    border-color: var(--ed-secondary);
    transform: translateY(-2px);
    background-color: var(--ed-surface-container);
}

.ed-item-card--expanded {
    border-color: var(--ed-secondary);
}

.ed-item-accent-bar {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-secondary);
    opacity: 0;
    transition: opacity 0.2s ease;
}

.ed-item-card:hover .ed-item-accent-bar,
.ed-item-card--expanded .ed-item-accent-bar {
    opacity: 1;
}

.ed-item-card-inner {
    padding: 14px 16px 14px 18px;
    display: flex;
    flex-direction: column;
    gap: 8px;
}

.ed-tipo-badge {
    font-family: var(--ed-font-mono);
    font-size: 0.625rem;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.06em;
    padding: 2px 8px;
    border-radius: 2px;
    flex-shrink: 0;
}

.ed-tipo-badge.mini {
    font-size: 9px;
    padding: 1px 6px;
}

.ed-tipo--material {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-tipo--atividade {
    background-color: var(--ed-warning-container);
    color: var(--ed-warning);
}

.ed-tipo--avaliacao {
    background-color: var(--ed-success-container);
    color: var(--ed-success);
}

.ed-bloco-tag {
    font-family: var(--ed-font-mono);
    font-size: 0.625rem;
    font-weight: 600;
    padding: 1px 6px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-bloco-avatar {
    width: 34px;
    height: 34px;
    border-radius: 4px;
    flex-shrink: 0;
    background-color: var(--ed-secondary-container);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-secondary-container);
    font-family: var(--ed-font-display);
    font-size: 0.875rem;
    font-weight: 800;
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-bloco-count {
    display: inline-block;
    font-family: var(--ed-font-mono);
    font-size: 0.6875rem;
    font-weight: 600;
    padding: 2px 8px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-expand-row {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 6px 8px;
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
}

.ed-icon-btn--danger:hover {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
}

.rotate-180 {
    transform: rotate(180deg);
}
</style>
