<script setup lang="ts">
import { computed, onMounted } from "vue";
import { useProgAtividadesDistribuicao } from "~/composables/programacao_atividades/useProgAtividadesDistribuicao";

const props = defineProps<{
    ctx: ReturnType<typeof useProgAtividadesDistribuicao>;
}>();

const emit = defineEmits<{
    (e: "mutated"): void;
}>();

const ctx = props.ctx;

const escoposList = [
    { key: "area", label: "Áreas" },
    { key: "curso", label: "Cursos" },
    { key: "modulo", label: "Módulos" },
    { key: "componente", label: "Componentes" },
];

const tiposFiltro = [
    { value: "todos", label: "Todos" },
    { value: "material", label: "Material" },
    { value: "atividade", label: "Atividade" },
    { value: "avaliacao", label: "Questionário" },
];

const escopoLabel = computed(() => {
    const found = escoposList.find((e) => e.key === ctx.escopoAtivo.value);
    return found ? found.label : "";
});

function filtrarPorTipo(valor: string | null) {
    ctx.filtroTipo.value = valor === "todos" ? null : valor;
}

function tipoLabel(tipo: string): string {
    if (tipo === "avaliacao") return "Questionário";
    if (tipo === "atividade") return "Atividade";
    return "Material";
}

function onAlternarEscopo(key: string) {
    if (
        key === "area" ||
        key === "curso" ||
        key === "modulo" ||
        key === "componente"
    ) {
        ctx.alternarEscopo(key);
    }
}

async function handleToggleAssociacao(conteudo: any) {
    await ctx.toggleAssociacao(conteudo);
    emit("mutated");
}

onMounted(() => {
    void ctx.fetchEscopos();
});
</script>

<template>
    <div class="flex flex-col gap-5 flex-1 min-h-0">
        <!-- Sub-abas do escopo -->
        <div
            class="flex items-center justify-between gap-3 pb-3 border-b shrink-0"
            style="border-color: var(--ed-outline-variant)"
        >
            <EdTabs
                :modelValue="ctx.escopoAtivo.value"
                :options="escoposList"
                ariaLabel="Níveis de distribuição"
                compact
                @update:modelValue="onAlternarEscopo"
            />
        </div>

        <!-- Split Master-Detail Animado -->
        <div
            class="flex flex-col lg:flex-row gap-4 flex-1 min-h-0 lg:h-[calc(100vh-225px)] lg:min-h-[460px]"
        >
            <!-- Painel Esquerdo: Itens do Escopo (encolhe suavemente quando um item é selecionado) -->
            <div
                :class="
                    ctx.escopoSelecionado.value
                        ? 'lg:w-72 xl:w-80 shrink-0 max-h-[260px] lg:max-h-none'
                        : 'flex-1'
                "
                class="ed-split-panel transition-all duration-300"
            >
                <div class="ed-split-head">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Selecionar {{ escopoLabel }}
                    </span>
                    <span class="ed-count-badge tabular-nums">
                        {{ ctx.escopos.value.length }}
                    </span>
                </div>

                <div
                    v-if="ctx.loadingEscopos.value"
                    class="flex-1 flex flex-col items-center justify-center gap-3 py-12"
                >
                    <div class="ed-spinner !w-5 !h-5" />
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Carregando...
                    </span>
                </div>

                <div
                    v-else-if="ctx.escopos.value.length === 0"
                    class="flex-1 flex flex-col items-center justify-center gap-2 py-12 px-4 text-center"
                >
                    <Icon
                        name="ph:folder-simple-dashed-bold"
                        class="w-7 h-7"
                        style="color: var(--ed-outline)"
                    />
                    <p
                        class="text-xs font-semibold"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Nenhum item encontrado
                    </p>
                </div>

                <div
                    v-else
                    class="flex-1 overflow-y-auto p-3 flex flex-col gap-1.5 ed-scrollbar"
                >
                    <button
                        v-for="item in ctx.escopos.value"
                        :key="item.id"
                        type="button"
                        @click="ctx.selecionarItem(item)"
                        class="ed-escopo-btn"
                        :class="{
                            'ed-escopo-btn--active':
                                ctx.escopoSelecionado.value?.id === item.id,
                        }"
                    >
                        <span class="ed-escopo-accent" />
                        <span class="ed-escopo-avatar">
                            {{ (item.nome || "?").charAt(0).toUpperCase() }}
                        </span>
                        <span class="flex-1 min-w-0">
                            <span class="block text-xs font-bold truncate">
                                {{ item.nome }}
                            </span>
                            <span
                                v-if="item.descricao"
                                class="block text-[11px] truncate mt-0.5"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{
                                    item.descricao
                                        .replace(/<[^>]*>/g, "")
                                        .substring(0, 45)
                                }}
                            </span>
                        </span>
                    </button>
                </div>
            </div>

            <!-- Painel Direito: Conteúdos para associação (entra deslizando com slideInRight) -->
            <div
                v-if="ctx.escopoSelecionado.value"
                class="ed-split-panel flex-1 min-w-0"
                style="animation: slideInRight 0.3s cubic-bezier(0.16, 1, 0.3, 1)"
            >
                <div class="ed-split-head flex-col items-stretch gap-3">
                    <div class="flex items-center justify-between gap-2 flex-wrap">
                        <div class="flex items-center gap-2 min-w-0 flex-1">
                            <span class="ed-count-badge uppercase shrink-0">
                                Atribuindo a
                            </span>
                            <span class="text-xs font-bold truncate">
                                {{ ctx.escopoSelecionado.value.nome }}
                            </span>
                        </div>
                        <div class="flex items-center gap-2 shrink-0">
                            <span
                                class="ed-label-sm uppercase tabular-nums"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{
                                    ctx.conteudosAssoc.value.filter(
                                        (c) => c.associado,
                                    ).length
                                }}
                                assoc. / {{ ctx.conteudosExibidos.value.length }}
                            </span>
                            <button
                                type="button"
                                class="ed-icon-btn w-7 h-7 lg:hidden"
                                title="Fechar painel"
                                @click="ctx.escopoSelecionado.value = null"
                            >
                                <Icon name="ph:x-bold" class="w-3.5 h-3.5" />
                            </button>
                        </div>
                    </div>

                    <!-- Barra de Filtros Completa (Desktop + Mobile) -->
                    <div class="flex flex-wrap items-center gap-2">
                        <label
                            class="relative flex items-center flex-1 min-w-[180px]"
                        >
                            <Icon
                                name="ph:magnifying-glass-bold"
                                class="ed-search-icon w-3.5 h-3.5"
                            />
                            <input
                                v-model="ctx.busca.value"
                                type="search"
                                placeholder="Buscar conteúdo..."
                                aria-label="Buscar conteúdo"
                                class="ed-search-input"
                            />
                        </label>

                        <div class="flex items-center gap-1 flex-wrap">
                            <button
                                v-for="t in tiposFiltro"
                                :key="t.value"
                                type="button"
                                @click="filtrarPorTipo(t.value)"
                                class="ed-chip-btn"
                                :class="{
                                    'ed-chip-btn--active':
                                        ctx.filtroTipo.value === t.value ||
                                        (!ctx.filtroTipo.value &&
                                            t.value === 'todos'),
                                }"
                            >
                                {{ t.label }}
                            </button>
                        </div>

                        <div class="flex items-center gap-1 flex-wrap">
                            <button
                                type="button"
                                @click="
                                    ctx.mostrarAssociados.value =
                                        !ctx.mostrarAssociados.value
                                "
                                class="ed-chip-btn"
                                :class="{
                                    'ed-chip-btn--active':
                                        ctx.mostrarAssociados.value,
                                }"
                            >
                                Associados
                            </button>
                            <button
                                type="button"
                                @click="
                                    ctx.mostrarDisponiveis.value =
                                        !ctx.mostrarDisponiveis.value
                                "
                                class="ed-chip-btn"
                                :class="{
                                    'ed-chip-btn--active':
                                        ctx.mostrarDisponiveis.value,
                                }"
                            >
                                Disponíveis
                            </button>
                            <button
                                type="button"
                                @click="
                                    ctx.filtroMeus.value = !ctx.filtroMeus.value
                                "
                                class="ed-chip-btn"
                                :class="{
                                    'ed-chip-btn--active': ctx.filtroMeus.value,
                                }"
                            >
                                Só Meus
                            </button>
                        </div>
                    </div>
                </div>

                <!-- Loading conteúdos -->
                <div
                    v-if="ctx.loadingConteudos.value"
                    class="flex-1 flex flex-col items-center justify-center gap-3 py-12"
                >
                    <div class="ed-spinner !w-5 !h-5" />
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Carregando conteúdos...
                    </span>
                </div>

                <!-- Vazia -->
                <div
                    v-else-if="ctx.conteudosExibidos.value.length === 0"
                    class="flex-1 flex flex-col items-center justify-center gap-1.5 py-12 px-4 text-center"
                >
                    <p
                        class="text-sm font-semibold"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Nenhum conteúdo encontrado
                    </p>
                    <p
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-outline)"
                    >
                        Tente ajustar os filtros acima
                    </p>
                </div>

                <!-- Lista -->
                <div
                    v-else
                    class="flex-1 overflow-y-auto p-3 flex flex-col gap-1.5 ed-scrollbar"
                >
                    <button
                        v-for="c in ctx.conteudosExibidos.value"
                        :key="c.id"
                        type="button"
                        class="ed-assoc-row"
                        :class="{ 'ed-assoc-row--on': c.associado }"
                        @click="handleToggleAssociacao(c)"
                    >
                        <span v-if="c.associado" class="ed-assoc-accent" />
                        <span
                            class="shrink-0 flex items-center justify-center"
                            :title="c.associado ? 'Remover' : 'Associar'"
                        >
                            <Icon
                                v-if="c.associado"
                                name="ph:check-square-fill"
                                class="w-4 h-4"
                                style="color: var(--ed-secondary)"
                            />
                            <span
                                v-else
                                class="w-3.5 h-3.5 rounded-[2px] border inline-block"
                                style="border-color: var(--ed-outline)"
                            />
                        </span>

                        <span
                            class="ed-tipo-badge"
                            :class="`ed-tipo--${c.tipo}`"
                        >
                            {{ tipoLabel(c.tipo) }}
                        </span>

                        <span
                            class="text-xs font-semibold truncate flex-1 text-left"
                        >
                            {{ c.titulo }}
                        </span>

                        <div
                            class="hidden sm:flex items-center gap-2 shrink-0 ml-auto"
                        >
                            <span
                                v-for="b in c.blocos || []"
                                :key="b.id"
                                class="ed-bloco-tag"
                            >
                                {{ b.titulo }}
                            </span>
                            <span
                                v-if="c.criado_por_nome"
                                class="hidden xl:inline text-[11px]"
                                style="color: var(--ed-secondary)"
                            >
                                {{ c.criado_por_nome }}
                            </span>
                            <span
                                v-if="c.criado_em"
                                class="hidden xl:inline text-[11px] tabular-nums"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{
                                    new Date(c.criado_em).toLocaleDateString(
                                        "pt-BR",
                                    )
                                }}
                            </span>
                        </div>
                    </button>
                </div>
            </div>
        </div>
    </div>
</template>

<style scoped>
.ed-split-panel {
    display: flex;
    flex-direction: column;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
    min-height: 0;
}

.ed-split-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 12px 16px;
    border-bottom: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    flex-shrink: 0;
}

.ed-count-badge {
    font-family: var(--ed-font-mono);
    font-size: 0.625rem;
    font-weight: 600;
    padding: 2px 8px;
    border-radius: 2px;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-search-icon {
    position: absolute;
    left: 10px;
    color: var(--ed-on-surface-variant);
    pointer-events: none;
}

.ed-search-input {
    width: 100%;
    padding: 7px 10px 7px 30px !important;
    border-radius: 4px !important;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-size: 0.75rem;
    outline: none;
}

.ed-search-input:focus {
    border-color: var(--ed-border-strong) !important;
}

.ed-chip-btn {
    padding: 4px 10px;
    border-radius: 2px;
    font-family: var(--ed-font-mono);
    font-size: 0.625rem;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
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

.ed-escopo-btn {
    position: relative;
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface);
    cursor: pointer;
    width: 100%;
    text-align: left;
    overflow: hidden;
    transition: all 0.2s ease;
}

.ed-escopo-btn:hover {
    background-color: var(--ed-surface-container);
    border-color: var(--ed-secondary);
    transform: translateY(-1px);
}

.ed-escopo-btn--active {
    background-color: var(--ed-secondary-container);
    border-color: var(--ed-secondary);
}

.ed-escopo-accent {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-secondary);
    opacity: 0;
    transition: opacity 0.2s ease;
}

.ed-escopo-btn--active .ed-escopo-accent {
    opacity: 1;
}

.ed-escopo-avatar {
    width: 30px;
    height: 30px;
    border-radius: 4px;
    flex-shrink: 0;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-secondary);
    font-family: var(--ed-font-display);
    font-size: 0.75rem;
    font-weight: 800;
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-assoc-row {
    position: relative;
    display: flex;
    align-items: center;
    gap: 10px;
    width: 100%;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface);
    cursor: pointer;
    overflow: hidden;
    transition: all 0.2s ease;
}

.ed-assoc-row:hover {
    background-color: var(--ed-surface-container);
    border-color: var(--ed-secondary);
    transform: translateY(-1px);
}

.ed-assoc-row--on {
    background-color: color-mix(
        in srgb,
        var(--ed-secondary-container) 55%,
        var(--ed-card-bg)
    );
    border-color: var(--ed-secondary);
}

.ed-assoc-accent {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-secondary);
}

.ed-tipo-badge {
    font-family: var(--ed-font-mono);
    font-size: 0.625rem;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.06em;
    padding: 1px 6px;
    border-radius: 2px;
    flex-shrink: 0;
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

@keyframes slideInRight {
    from {
        opacity: 0;
        transform: translateX(20px);
    }
    to {
        opacity: 1;
        transform: translateX(0);
    }
}
</style>
