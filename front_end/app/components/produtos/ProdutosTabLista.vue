<script setup lang="ts">
import { reactive } from "vue";

const props = defineProps<{
    programas: any[];
    ofertasPorProduto: Record<string, any[]>;
    carregandoOfertas: Record<string, boolean>;
}>();

const emit = defineEmits<{
    expandir: [programaId: string];
    "expandir-oferta": [produtoId: string];
    "editar-produto": [produto: any];
    "novo-produto": [programaId: string];
    "nova-oferta": [produtoId: string];
    "editar-oferta": [oferta: any, produtoId: string];
}>();

const expandidos = reactive<Record<string, boolean>>({});
const produtosExpandidos = reactive<Record<string, boolean>>({});

function togglePrograma(prog: any) {
    const ja = expandidos[prog.id];
    expandidos[prog.id] = !ja;
    if (!ja && prog.produtos === null) emit("expandir", prog.id);
}

function toggleProduto(prod: any) {
    const ja = produtosExpandidos[prod.id];
    produtosExpandidos[prod.id] = !ja;
    if (!ja && props.ofertasPorProduto[prod.id] === undefined) {
        emit("expandir-oferta", prod.id);
    }
}

function ofertasDoProduto(prodId: string): any[] {
    return props.ofertasPorProduto[prodId] || [];
}

function formatValor(centavos: number): string {
    if (centavos === 0) return "Grátis";
    return `R$ ${(centavos / 100).toFixed(2).replace(".", ",")}`;
}
</script>

<template>
    <div class="flex flex-col gap-3 min-w-0">
        <article
            v-for="prog in programas"
            :key="prog.id"
            class="prog-card"
            :class="{ 'prog-card--open': expandidos[prog.id] }"
        >
            <!-- ── NÍVEL 1: PROGRAMA ─────────────────────────────── -->
            <div class="prog-accent-bar" />

            <div class="prog-header" @click="togglePrograma(prog)">
                <div class="prog-header-left">
                    <div class="prog-avatar">
                        {{ (prog.descricao || "?").charAt(0).toUpperCase() }}
                    </div>
                    <div class="prog-header-info">
                        <p class="prog-name">{{ prog.descricao || "—" }}</p>
                        <p v-if="prog.nome_curso" class="prog-curso">
                            {{ prog.nome_curso }}
                        </p>
                    </div>
                </div>

                <div class="prog-header-right">
                    <div class="prog-badges">
                        <EdStatusPill
                            :label="prog.gratuito ? 'Gratuito' : 'Pago'"
                            :variant="prog.gratuito ? 'success' : 'warning'"
                        />
                    </div>

                    <button
                        type="button"
                        class="prog-btn-add ed-label-sm uppercase"
                        title="Novo Produto"
                        @click.stop="emit('novo-produto', prog.id)"
                    >
                        <Icon name="ph:plus-bold" class="w-3 h-3 shrink-0" />
                        <span>Novo Produto</span>
                    </button>

                    <Icon
                        name="ph:caret-down-bold"
                        :class="[
                            'prog-chevron',
                            { 'prog-chevron--open': expandidos[prog.id] },
                        ]"
                    />
                </div>
            </div>

            <!-- Body expandido do Programa -->
            <div v-if="expandidos[prog.id]" class="prog-body">
                <!-- Carregando produtos -->
                <div v-if="prog.carregando" class="level-loading">
                    <div class="ed-spinner !w-4 !h-4" />
                    <span class="ed-label-sm uppercase">
                        Carregando produtos...
                    </span>
                </div>

                <!-- Sem produtos -->
                <div
                    v-else-if="prog.produtos && prog.produtos.length === 0"
                    class="level-empty"
                >
                    <Icon
                        name="ph:package-bold"
                        class="w-4 h-4 shrink-0"
                        style="color: var(--ed-outline)"
                    />
                    <span class="ed-label-sm uppercase">
                        Nenhum produto vinculado a este programa
                    </span>
                </div>

                <!-- ── NÍVEL 2: PRODUTOS ─────────────────────────── -->
                <div v-else-if="prog.produtos" class="prod-list">
                    <div
                        v-for="prod in prog.produtos"
                        :key="prod.id"
                        class="prod-item"
                        :class="{
                            'prod-item--open': produtosExpandidos[prod.id],
                        }"
                    >
                        <!-- Indicador de nível -->
                        <div class="prod-level-bar" />

                        <!-- Header do produto -->
                        <div class="prod-item-main" @click="toggleProduto(prod)">
                            <div class="prod-icon">
                                {{
                                    (prod.nome_produto || "?")
                                        .charAt(0)
                                        .toUpperCase()
                                }}
                            </div>

                            <div class="prod-info">
                                <p class="prod-name">{{ prod.nome_produto }}</p>
                                <p v-if="prod.descricao" class="prod-desc">
                                    {{ prod.descricao }}
                                </p>
                            </div>

                            <div class="prod-badges">
                                <EdStatusPill
                                    :label="prod.is_ativo ? 'Ativo' : 'Inativo'"
                                    :variant="
                                        prod.is_ativo ? 'success' : 'neutral'
                                    "
                                />
                            </div>

                            <div class="prod-actions">
                                <button
                                    type="button"
                                    class="action-btn action-btn--oferta ed-label-sm uppercase"
                                    title="Nova Oferta"
                                    aria-label="Nova Oferta"
                                    @click.stop="emit('nova-oferta', prod.id)"
                                >
                                    <Icon
                                        name="ph:plus-bold"
                                        class="w-3 h-3 shrink-0"
                                    />
                                    <span class="hidden sm:inline">
                                        Nova Oferta
                                    </span>
                                </button>

                                <button
                                    type="button"
                                    class="ed-mini-btn"
                                    title="Editar Produto"
                                    aria-label="Editar Produto"
                                    @click.stop="emit('editar-produto', prod)"
                                >
                                    <Icon
                                        name="ph:pencil-simple-bold"
                                        class="w-3.5 h-3.5"
                                    />
                                </button>

                                <Icon
                                    name="ph:caret-down-bold"
                                    :class="[
                                        'prod-chevron',
                                        {
                                            'prod-chevron--open':
                                                produtosExpandidos[prod.id],
                                        },
                                    ]"
                                />
                            </div>
                        </div>

                        <!-- ── NÍVEL 3: OFERTAS ──────────────────── -->
                        <div
                            v-if="produtosExpandidos[prod.id]"
                            class="oferta-section"
                        >
                            <!-- Carregando ofertas -->
                            <div
                                v-if="carregandoOfertas[prod.id]"
                                class="level-loading level-loading--sm"
                            >
                                <div class="ed-spinner !w-3.5 !h-3.5" />
                                <span class="ed-label-sm uppercase">
                                    Carregando ofertas...
                                </span>
                            </div>

                            <!-- Sem ofertas -->
                            <div
                                v-else-if="
                                    ofertasDoProduto(prod.id).length === 0
                                "
                                class="level-empty level-empty--sm"
                            >
                                <Icon
                                    name="ph:tag-bold"
                                    class="w-4 h-4 shrink-0"
                                    style="color: var(--ed-outline)"
                                />
                                <span class="ed-label-sm uppercase">
                                    Nenhuma oferta para este produto
                                </span>
                            </div>

                            <!-- Lista de ofertas -->
                            <div v-else class="oferta-list">
                                <div
                                    v-for="(of, idx) in ofertasDoProduto(
                                        prod.id,
                                    )"
                                    :key="of.id"
                                    class="oferta-card"
                                >
                                    <!-- Indicador de nível 3 -->
                                    <div class="oferta-level-bar" />

                                    <!-- Número -->
                                    <span
                                        class="oferta-idx ed-label-sm tabular-nums"
                                    >
                                        {{ String(idx + 1).padStart(2, "0") }}
                                    </span>

                                    <!-- Conteúdo -->
                                    <div class="oferta-card-body">
                                        <!-- Linha 1: slug + nome curto -->
                                        <div class="oferta-row">
                                            <span class="oferta-slug">
                                                /{{ of.slug }}
                                            </span>
                                            <span
                                                v-if="of.nome_curto"
                                                class="oferta-nome"
                                            >
                                                {{ of.nome_curto }}
                                            </span>
                                        </div>

                                        <!-- Linha 2: valor + tags/pills -->
                                        <div class="oferta-row">
                                            <span
                                                class="oferta-valor tabular-nums"
                                            >
                                                {{
                                                    formatValor(
                                                        of.valor_centavos,
                                                    )
                                                }}
                                            </span>

                                            <span
                                                v-if="
                                                    of.tipo_pagamento ===
                                                    'recorrente'
                                                "
                                                class="ed-tag ed-tag--warning ed-label-sm uppercase"
                                            >
                                                {{
                                                    of.recorrencia_periodo ===
                                                    "anual"
                                                        ? "Recorrente · Anual"
                                                        : "Recorrente · Mensal"
                                                }}
                                            </span>
                                            <span
                                                v-else
                                                class="ed-tag ed-tag--neutral ed-label-sm uppercase"
                                            >
                                                {{
                                                    of.parcelamento_maximo > 1
                                                        ? `Até ${of.parcelamento_maximo}x`
                                                        : "À vista"
                                                }}
                                            </span>

                                            <span
                                                class="ed-tag ed-label-sm uppercase"
                                                :class="
                                                    of.visibilidade === 'oculta'
                                                        ? 'ed-tag--neutral'
                                                        : 'ed-tag--accent'
                                                "
                                            >
                                                {{
                                                    of.visibilidade === "oculta"
                                                        ? "Oculta"
                                                        : "Pública"
                                                }}
                                            </span>

                                            <EdStatusPill
                                                :label="
                                                    of.is_ativa
                                                        ? 'Ativa'
                                                        : 'Inativa'
                                                "
                                                :variant="
                                                    of.is_ativa
                                                        ? 'success'
                                                        : 'neutral'
                                                "
                                            />
                                        </div>
                                    </div>

                                    <!-- Editar oferta -->
                                    <button
                                        type="button"
                                        class="ed-mini-btn shrink-0"
                                        title="Editar oferta"
                                        aria-label="Editar oferta"
                                        @click.stop="
                                            emit('editar-oferta', of, prod.id)
                                        "
                                    >
                                        <Icon
                                            name="ph:pencil-simple-bold"
                                            class="w-3.5 h-3.5"
                                        />
                                    </button>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </article>
    </div>
</template>

<style scoped>
/* ═══════════════════════════════════════════════════
   NÍVEL 1 — PROGRAMA
═══════════════════════════════════════════════════ */
.prog-card {
    position: relative;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    overflow: hidden;
    transition: border-color 120ms ease-out;
}

.prog-card:hover,
.prog-card--open {
    border-color: var(--ed-border-strong);
}

.prog-accent-bar {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-secondary);
    opacity: 0;
    transition: opacity 150ms ease-out;
    z-index: 1;
}

.prog-card:hover .prog-accent-bar,
.prog-card--open .prog-accent-bar {
    opacity: 1;
}

.prog-header {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    justify-content: space-between;
    padding: 14px 16px 14px 18px;
    cursor: pointer;
    gap: 12px;
    transition: background-color 120ms ease-out;
}

.prog-header:hover {
    background-color: var(--ed-surface-low);
}

.prog-header-left {
    display: flex;
    align-items: center;
    gap: 12px;
    flex: 1 1 200px;
    min-width: 0;
}

.prog-header-right {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    gap: 8px;
    flex-shrink: 0;
}

.prog-header-info {
    flex: 1;
    min-width: 0;
}

.prog-avatar {
    width: 36px;
    height: 36px;
    border-radius: 2px;
    flex-shrink: 0;
    background-color: var(--ed-secondary-container);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-secondary-container);
    font-family: var(--ed-font-display);
    font-size: 14px;
    font-weight: 700;
    display: flex;
    align-items: center;
    justify-content: center;
}

.prog-name {
    font-size: 14px;
    font-weight: 700;
    color: var(--ed-on-surface);
    line-height: 1.3;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.prog-curso {
    font-family: var(--ed-font-mono);
    font-size: 11px;
    font-weight: 500;
    color: var(--ed-on-surface-variant);
    margin-top: 2px;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.prog-badges {
    display: flex;
    gap: 6px;
    flex-wrap: wrap;
}

.prog-chevron {
    color: var(--ed-on-surface-variant);
    transition: transform 180ms ease-out, color 150ms ease-out;
    flex-shrink: 0;
    width: 14px;
    height: 14px;
}

.prog-chevron--open {
    transform: rotate(180deg);
    color: var(--ed-secondary);
}

.prog-btn-add {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    padding: 5px 10px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface);
    font-size: 10px;
    cursor: pointer;
    transition: border-color 120ms ease-out, background-color 120ms ease-out,
        color 120ms ease-out;
}

.prog-btn-add:hover {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.prog-body {
    border-top: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    padding: 12px 14px 14px;
}

/* ═══════════════════════════════════════════════════
   NÍVEL 2 — PRODUTO
═══════════════════════════════════════════════════ */
.prod-list {
    display: flex;
    flex-direction: column;
    gap: 8px;
}

.prod-item {
    position: relative;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    overflow: hidden;
    transition: border-color 120ms ease-out;
}

.prod-item:hover,
.prod-item--open {
    border-color: var(--ed-border-strong);
}

.prod-level-bar {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-border-strong);
    opacity: 0.45;
    transition: opacity 150ms ease-out, background-color 150ms ease-out;
}

.prod-item:hover .prod-level-bar,
.prod-item--open .prod-level-bar {
    background-color: var(--ed-secondary);
    opacity: 1;
}

.prod-item-main {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    gap: 10px;
    padding: 10px 12px 10px 16px;
    cursor: pointer;
    transition: background-color 120ms ease-out;
}

.prod-item-main:hover {
    background-color: var(--ed-surface-container);
}

.prod-icon {
    width: 28px;
    height: 28px;
    border-radius: 2px;
    flex-shrink: 0;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface);
    font-family: var(--ed-font-display);
    font-size: 12px;
    font-weight: 700;
    display: flex;
    align-items: center;
    justify-content: center;
}

.prod-info {
    flex: 1 1 160px;
    min-width: 0;
}

.prod-name {
    font-size: 13px;
    font-weight: 700;
    color: var(--ed-on-surface);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.prod-desc {
    font-size: 11px;
    color: var(--ed-on-surface-variant);
    margin-top: 1px;
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
}

.prod-badges {
    display: flex;
    gap: 4px;
    flex-shrink: 0;
}

.prod-actions {
    display: flex;
    gap: 6px;
    align-items: center;
    flex-shrink: 0;
}

.prod-chevron {
    color: var(--ed-on-surface-variant);
    transition: transform 180ms ease-out, color 150ms ease-out;
    flex-shrink: 0;
    width: 13px;
    height: 13px;
}

.prod-chevron--open {
    transform: rotate(180deg);
    color: var(--ed-secondary);
}

.action-btn {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 4px;
    height: 28px;
    padding: 0 8px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface);
    font-size: 10px;
    cursor: pointer;
    transition: border-color 120ms ease-out, background-color 120ms ease-out,
        color 120ms ease-out;
}

.action-btn--oferta:hover {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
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
    transition: border-color 120ms ease-out, color 120ms ease-out,
        background-color 120ms ease-out;
}

.ed-mini-btn:hover {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

/* ═══════════════════════════════════════════════════
   NÍVEL 3 — OFERTA
═══════════════════════════════════════════════════ */
.oferta-section {
    border-top: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.oferta-list {
    display: flex;
    flex-direction: column;
    gap: 6px;
    padding: 10px 12px 12px 16px;
}

.oferta-card {
    position: relative;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 10px 12px 10px 14px;
    display: flex;
    align-items: center;
    gap: 10px;
    transition: border-color 120ms ease-out, background-color 120ms ease-out;
    overflow: hidden;
}

.oferta-card:hover {
    border-color: var(--ed-border-strong);
}

.oferta-level-bar {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 2px;
    background-color: var(--ed-secondary);
    opacity: 0.45;
    transition: opacity 150ms ease-out;
}

.oferta-card:hover .oferta-level-bar {
    opacity: 1;
}

.oferta-idx {
    color: var(--ed-outline);
    flex-shrink: 0;
    width: 18px;
    text-align: center;
}

.oferta-card-body {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
    gap: 5px;
}

.oferta-row {
    display: flex;
    align-items: center;
    gap: 6px;
    flex-wrap: wrap;
}

.oferta-slug {
    font-family: var(--ed-font-mono);
    font-size: 12px;
    font-weight: 600;
    color: var(--ed-secondary);
}

.oferta-nome {
    font-size: 12px;
    font-weight: 500;
    color: var(--ed-on-surface-variant);
}

.oferta-valor {
    font-family: var(--ed-font-display);
    font-size: 14px;
    font-weight: 700;
    color: var(--ed-on-surface);
    margin-right: 2px;
}

/* ═══════════════════════════════════════════════════
   TAGS & ESTADOS COMUNS
═══════════════════════════════════════════════════ */
.ed-tag {
    display: inline-flex;
    align-items: center;
    padding: 3px 8px;
    border-radius: 2px;
    font-size: 10px;
    line-height: 14px;
    white-space: nowrap;
}

.ed-tag--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-tag--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.ed-tag--neutral {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
}

.level-loading {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    padding: 20px;
    color: var(--ed-on-surface-variant);
}

.level-loading--sm {
    padding: 12px;
}

.level-empty {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    padding: 20px;
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    border: 1px dashed var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.level-empty--sm {
    padding: 12px;
}
</style>
