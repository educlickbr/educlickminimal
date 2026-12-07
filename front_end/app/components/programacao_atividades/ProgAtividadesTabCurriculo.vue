<script setup lang="ts">
import { computed, onMounted } from "vue";
import { useProgAtividadesCurriculo } from "~/composables/programacao_atividades/useProgAtividadesCurriculo";
import ConteudoRow from "~/components/programacao_atividades/ConteudoRow.vue";

const props = defineProps<{
    ctx: ReturnType<typeof useProgAtividadesCurriculo>;
}>();

const emit = defineEmits<{
    (e: "mutated"): void;
}>();

const ctx = props.ctx;

const tiposFiltro = [
    { value: "", label: "Todos" },
    { value: "material", label: "Material" },
    { value: "atividade", label: "Atividade" },
    { value: "avaliacao", label: "Questionário" },
];

const estadosFiltro = [
    { key: "associados", label: "Associados" },
    { key: "livres", label: "Não associados" },
    { key: "ocultos", label: "Ocultos" },
];

const programasSelectOptions = computed(() =>
    ctx.programas.value.map((p) => ({
        value: p.id,
        label: p.curso_nome
            ? `${p.descricao} — ${p.curso_nome} (${p.qtd_ciclos} ciclo(s))`
            : p.descricao,
    })),
);

function onProgramaDropdownChange(val: string) {
    const found = ctx.programas.value.find((p) => p.id === val);
    if (found) {
        ctx.selecionarPrograma(found);
    }
}

function filtrarPorTipo(tipo: string) {
    ctx.filtroTipo.value = ctx.filtroTipo.value === tipo ? null : tipo;
}

function formatDate(d: string): string {
    if (!d) return "";
    const dt = new Date(d);
    if (Number.isNaN(dt.getTime())) return "";
    return dt.toLocaleDateString("pt-BR", {
        day: "2-digit",
        month: "2-digit",
        year: "numeric",
    });
}

function tipoLabel(tipo: string): string {
    if (tipo === "avaliacao") return "Questionário";
    if (tipo === "atividade") return "Atividade";
    return "Material";
}

async function onToggleAtivoArvore(c: any, escopoKey: string) {
    await ctx.toggleAtivo(c, escopoKey);
    emit("mutated");
}

async function onToggleDestaqueArvore(c: any, escopoKey: string) {
    await ctx.toggleDestaque(c, escopoKey);
    emit("mutated");
}

async function onToggleAssociacaoPainel(c: any) {
    await ctx.toggleAssociacaoPainel(c);
    emit("mutated");
}

async function onToggleAtivoPainel(c: any) {
    await ctx.toggleAtivoPainel(c);
    emit("mutated");
}

async function onSalvarTiming() {
    await ctx.salvarTiming();
    emit("mutated");
}

onMounted(() => {
    void ctx.fetchProgramas();
});
</script>

<template>
    <div class="flex flex-col gap-5 flex-1 min-h-0">
        <!-- Seletor de Programa Editorial -->
        <div
            class="ed-filter-bar flex flex-col sm:flex-row sm:items-end justify-between gap-3 shrink-0"
        >
            <div class="flex-1 min-w-0 sm:max-w-xl flex flex-col gap-1.5">
                <label
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    PROGRAMA / CURRÍCULO
                </label>
                <EdDropdown
                    :modelValue="ctx.programaSelecionado.value?.id || ''"
                    :options="programasSelectOptions"
                    placeholder="— Selecione um programa —"
                    ariaLabel="Selecionar programa para currículo"
                    variant="outlined"
                    :disabled="ctx.loadingProgramas.value"
                    @update:modelValue="onProgramaDropdownChange"
                />
            </div>

            <div
                v-if="ctx.programaSelecionado.value"
                class="flex items-center gap-2 shrink-0"
            >
                <span class="ed-count-badge uppercase">
                    {{ ctx.programaSelecionado.value.curso_nome }}
                </span>
            </div>
        </div>

        <!-- Estado sem programa -->
        <div
            v-if="!ctx.programaSelecionado.value"
            class="ed-empty-box flex-1 py-20"
        >
            <Icon
                name="ph:tree-structure-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Selecione um programa acima</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Monte a visibilidade, prazos e destaques por escopo
            </p>
        </div>

        <!-- Layout 2 colunas com split animado preservado -->
        <div
            v-else
            class="flex flex-col lg:flex-row gap-4 flex-1 min-h-0 lg:h-[calc(100vh-235px)] lg:min-h-[480px]"
        >
            <!-- ── COLUNA ESQUERDA: Árvore do currículo ──── -->
            <div
                :class="
                    ctx.selectedScopeKey.value
                        ? 'lg:w-72 xl:w-80 shrink-0 max-h-[340px] lg:max-h-none'
                        : 'flex-1'
                "
                class="ed-split-panel transition-all duration-300"
            >
                <div class="ed-split-head">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Currículo
                    </span>
                    <span
                        v-if="ctx.programaSelecionado.value"
                        class="ed-count-badge truncate max-w-[200px]"
                    >
                        {{ ctx.programaSelecionado.value.descricao }}
                    </span>
                </div>

                <div
                    v-if="ctx.loadingEstrutura.value"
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
                    v-else
                    class="flex-1 overflow-y-auto p-3 flex flex-col gap-1.5 ed-scrollbar"
                >
                    <!-- ── Programa (conteúdos soltos) ────── -->
                    <div class="flex flex-col">
                        <button
                            type="button"
                            @click="ctx.toggleSection('programa')"
                            class="ed-accordion-trigger"
                        >
                            <Icon
                                name="ph:caret-down-bold"
                                :class="{
                                    rotated: ctx.isExpanded('programa'),
                                }"
                                class="ed-accordion-arrow w-3 h-3"
                            />
                            <Icon
                                name="ph:book-bookmark-bold"
                                class="w-4 h-4 shrink-0"
                                style="color: var(--ed-secondary)"
                            />
                            <span class="truncate">Programa</span>
                            <span class="ed-accordion-count tabular-nums">
                                {{ ctx.getConteudos("programa").length }}
                            </span>
                        </button>
                        <div
                            v-if="ctx.isExpanded('programa')"
                            class="ed-accordion-content"
                        >
                            <div
                                v-if="ctx.isLoadingConteudos('programa')"
                                class="flex items-center gap-2 p-3"
                            >
                                <div class="ed-spinner !w-3.5 !h-3.5" />
                            </div>
                            <ConteudoRow
                                v-for="c in ctx.getConteudos('programa')"
                                :key="'prog_' + c.id_conteudo"
                                :item="c"
                                :on-open-file="ctx.abrirArquivo"
                                @toggle="onToggleAtivoArvore(c, 'programa')"
                                @destaque="
                                    onToggleDestaqueArvore(c, 'programa')
                                "
                            />
                            <button
                                type="button"
                                @click="
                                    ctx.definirEscopoAlvo(
                                        ctx.selectedScopeKey.value === 'programa'
                                            ? null
                                            : 'programa',
                                    )
                                "
                                class="ed-add-btn-mini"
                                :class="{
                                    'ed-add-btn-mini--active':
                                        ctx.selectedScopeKey.value ===
                                        'programa',
                                }"
                            >
                                <Icon
                                    :name="
                                        ctx.selectedScopeKey.value === 'programa'
                                            ? 'ph:x-bold'
                                            : 'ph:plus-bold'
                                    "
                                    class="w-3 h-3"
                                />
                                <span>
                                    {{
                                        ctx.selectedScopeKey.value ===
                                        "programa"
                                            ? "Cancelar"
                                            : "Adicionar"
                                    }}
                                </span>
                            </button>
                        </div>
                    </div>

                    <!-- ── Componentes ──────────────────── -->
                    <div
                        v-if="(ctx.estrutura.value?.componentes || []).length > 0"
                        class="flex flex-col"
                    >
                        <button
                            type="button"
                            @click="ctx.togglePasta('componentes')"
                            class="ed-accordion-trigger"
                        >
                            <Icon
                                name="ph:caret-down-bold"
                                :class="{
                                    rotated: ctx.pastaAberta.componentes,
                                }"
                                class="ed-accordion-arrow w-3 h-3"
                            />
                            <Icon
                                name="ph:folder-bold"
                                class="w-4 h-4 shrink-0"
                                style="color: var(--ed-secondary)"
                            />
                            <span class="truncate">Componentes</span>
                            <span class="ed-accordion-count tabular-nums">
                                {{ ctx.estrutura.value.componentes.length }}
                            </span>
                        </button>
                        <div
                            v-if="ctx.pastaAberta.componentes"
                            class="ed-accordion-content"
                        >
                            <div
                                v-for="comp in ctx.estrutura.value.componentes"
                                :key="'comp_' + comp.id"
                                class="flex flex-col"
                            >
                                <button
                                    type="button"
                                    @click="
                                        ctx.toggleSection(
                                            'componente:' + comp.id,
                                        )
                                    "
                                    class="ed-accordion-trigger sub"
                                >
                                    <Icon
                                        name="ph:caret-down-bold"
                                        :class="{
                                            rotated: ctx.isExpanded(
                                                'componente:' + comp.id,
                                            ),
                                        }"
                                        class="ed-accordion-arrow w-2.5 h-2.5"
                                    />
                                    <Icon
                                        name="ph:folder-open-bold"
                                        class="w-3.5 h-3.5 shrink-0"
                                        style="color: var(--ed-secondary)"
                                    />
                                    <span class="truncate">{{ comp.nome }}</span>
                                    <span class="ed-accordion-count tabular-nums">
                                        {{
                                            ctx.getConteudos(
                                                "componente:" + comp.id,
                                            ).length
                                        }}
                                    </span>
                                </button>
                                <div
                                    v-if="
                                        ctx.isExpanded('componente:' + comp.id)
                                    "
                                    class="ed-accordion-content"
                                >
                                    <div
                                        v-if="
                                            ctx.isLoadingConteudos(
                                                'componente:' + comp.id,
                                            )
                                        "
                                        class="flex items-center gap-2 p-3"
                                    >
                                        <div class="ed-spinner !w-3.5 !h-3.5" />
                                    </div>
                                    <ConteudoRow
                                        v-for="c in ctx.getConteudos(
                                            'componente:' + comp.id,
                                        )"
                                        :key="'comp_' + c.id_conteudo"
                                        :item="c"
                                        :on-open-file="ctx.abrirArquivo"
                                        @toggle="
                                            onToggleAtivoArvore(
                                                c,
                                                'componente:' + comp.id,
                                            )
                                        "
                                        @destaque="
                                            onToggleDestaqueArvore(
                                                c,
                                                'componente:' + comp.id,
                                            )
                                        "
                                    />
                                    <button
                                        type="button"
                                        @click="
                                            ctx.definirEscopoAlvo(
                                                ctx.selectedScopeKey.value ===
                                                    'componente:' + comp.id
                                                    ? null
                                                    : 'componente:' + comp.id,
                                            )
                                        "
                                        class="ed-add-btn-mini"
                                        :class="{
                                            'ed-add-btn-mini--active':
                                                ctx.selectedScopeKey.value ===
                                                'componente:' + comp.id,
                                        }"
                                    >
                                        <Icon
                                            :name="
                                                ctx.selectedScopeKey.value ===
                                                'componente:' + comp.id
                                                    ? 'ph:x-bold'
                                                    : 'ph:plus-bold'
                                            "
                                            class="w-3 h-3"
                                        />
                                        <span>
                                            {{
                                                ctx.selectedScopeKey.value ===
                                                "componente:" + comp.id
                                                    ? "Cancelar"
                                                    : "Adicionar"
                                            }}
                                        </span>
                                    </button>
                                </div>
                            </div>
                        </div>
                    </div>

                    <!-- ── Módulos/Ciclos ────────────────── -->
                    <div
                        v-if="(ctx.estrutura.value?.modulos || []).length > 0"
                        class="flex flex-col"
                    >
                        <button
                            type="button"
                            @click="ctx.togglePasta('modulos')"
                            class="ed-accordion-trigger"
                        >
                            <Icon
                                name="ph:caret-down-bold"
                                :class="{ rotated: ctx.pastaAberta.modulos }"
                                class="ed-accordion-arrow w-3 h-3"
                            />
                            <Icon
                                name="ph:squares-four-bold"
                                class="w-4 h-4 shrink-0"
                                style="color: var(--ed-secondary)"
                            />
                            <span class="truncate">Módulos/Ciclos</span>
                            <span class="ed-accordion-count tabular-nums">
                                {{ ctx.estrutura.value.modulos.length }}
                            </span>
                        </button>
                        <div
                            v-if="ctx.pastaAberta.modulos"
                            class="ed-accordion-content"
                        >
                            <div
                                v-for="mod in ctx.estrutura.value.modulos"
                                :key="'mod_' + mod.id"
                                class="flex flex-col"
                            >
                                <button
                                    type="button"
                                    @click="
                                        ctx.toggleSection('modulo:' + mod.id)
                                    "
                                    class="ed-accordion-trigger sub"
                                >
                                    <Icon
                                        name="ph:caret-down-bold"
                                        :class="{
                                            rotated: ctx.isExpanded(
                                                'modulo:' + mod.id,
                                            ),
                                        }"
                                        class="ed-accordion-arrow w-2.5 h-2.5"
                                    />
                                    <Icon
                                        name="ph:folder-open-bold"
                                        class="w-3.5 h-3.5 shrink-0"
                                        style="color: var(--ed-secondary)"
                                    />
                                    <span class="truncate">{{ mod.nome }}</span>
                                    <span class="ed-accordion-count tabular-nums">
                                        {{
                                            ctx.getConteudos("modulo:" + mod.id)
                                                .length +
                                            ctx.aulasDoModulo(mod.id).length
                                        }}
                                    </span>
                                </button>
                                <div
                                    v-if="ctx.isExpanded('modulo:' + mod.id)"
                                    class="ed-accordion-content"
                                >
                                    <div
                                        v-if="
                                            ctx.isLoadingConteudos(
                                                'modulo:' + mod.id,
                                            )
                                        "
                                        class="flex items-center gap-2 p-3"
                                    >
                                        <div class="ed-spinner !w-3.5 !h-3.5" />
                                    </div>

                                    <ConteudoRow
                                        v-for="c in ctx.getConteudos(
                                            'modulo:' + mod.id,
                                        )"
                                        :key="'mod_' + c.id_conteudo"
                                        :item="c"
                                        :on-open-file="ctx.abrirArquivo"
                                        @toggle="
                                            onToggleAtivoArvore(
                                                c,
                                                'modulo:' + mod.id,
                                            )
                                        "
                                        @destaque="
                                            onToggleDestaqueArvore(
                                                c,
                                                'modulo:' + mod.id,
                                            )
                                        "
                                    />
                                    <button
                                        type="button"
                                        @click="
                                            ctx.definirEscopoAlvo(
                                                ctx.selectedScopeKey.value ===
                                                    'modulo:' + mod.id
                                                    ? null
                                                    : 'modulo:' + mod.id,
                                            )
                                        "
                                        class="ed-add-btn-mini"
                                        :class="{
                                            'ed-add-btn-mini--active':
                                                ctx.selectedScopeKey.value ===
                                                'modulo:' + mod.id,
                                        }"
                                    >
                                        <Icon
                                            :name="
                                                ctx.selectedScopeKey.value ===
                                                'modulo:' + mod.id
                                                    ? 'ph:x-bold'
                                                    : 'ph:plus-bold'
                                            "
                                            class="w-3 h-3"
                                        />
                                        <span>
                                            {{
                                                ctx.selectedScopeKey.value ===
                                                "modulo:" + mod.id
                                                    ? "Cancelar"
                                                    : "Adicionar"
                                            }}
                                        </span>
                                    </button>

                                    <!-- Aulas do módulo -->
                                    <div
                                        v-if="
                                            ctx.aulasDoModulo(mod.id).length > 0
                                        "
                                        class="flex flex-col ml-2.5 mt-2 mb-1"
                                    >
                                        <span
                                            class="ed-label-sm uppercase mb-1 flex items-center gap-1"
                                            style="
                                                color: var(--ed-on-surface-variant);
                                                font-size: 9px;
                                            "
                                        >
                                            <Icon
                                                name="ph:calendar-blank-bold"
                                                class="w-3 h-3"
                                            />
                                            <span>Aulas</span>
                                        </span>
                                        <div
                                            v-for="aula in ctx.aulasDoModulo(
                                                mod.id,
                                            )"
                                            :key="'aula_' + aula.id"
                                            class="flex flex-col"
                                        >
                                            <button
                                                type="button"
                                                @click="
                                                    ctx.toggleSection(
                                                        'calendario:' + aula.id,
                                                    )
                                                "
                                                class="ed-accordion-trigger sub"
                                            >
                                                <Icon
                                                    name="ph:caret-down-bold"
                                                    :class="{
                                                        rotated: ctx.isExpanded(
                                                            'calendario:' +
                                                                aula.id,
                                                        ),
                                                    }"
                                                    class="ed-accordion-arrow w-2.5 h-2.5"
                                                />
                                                <Icon
                                                    name="ph:chalkboard-teacher-bold"
                                                    class="w-3.5 h-3.5 shrink-0"
                                                    style="
                                                        color: var(--ed-secondary);
                                                    "
                                                />
                                                <span class="truncate">
                                                    {{ aula.nome }}
                                                </span>
                                                <span
                                                    class="ed-accordion-count tabular-nums"
                                                >
                                                    {{
                                                        ctx.getConteudos(
                                                            "calendario:" +
                                                                aula.id,
                                                        ).length
                                                    }}
                                                </span>
                                            </button>
                                            <div
                                                v-if="
                                                    ctx.isExpanded(
                                                        'calendario:' + aula.id,
                                                    )
                                                "
                                                class="ed-accordion-content"
                                            >
                                                <div
                                                    v-if="
                                                        ctx.isLoadingConteudos(
                                                            'calendario:' +
                                                                aula.id,
                                                        )
                                                    "
                                                    class="flex items-center gap-2 p-3"
                                                >
                                                    <div
                                                        class="ed-spinner !w-3.5 !h-3.5"
                                                    />
                                                </div>
                                                <ConteudoRow
                                                    v-for="c in ctx.getConteudos(
                                                        'calendario:' + aula.id,
                                                    )"
                                                    :key="
                                                        'aula_' + c.id_conteudo
                                                    "
                                                    :item="c"
                                                    :on-open-file="
                                                        ctx.abrirArquivo
                                                    "
                                                    @toggle="
                                                        onToggleAtivoArvore(
                                                            c,
                                                            'calendario:' +
                                                                aula.id,
                                                        )
                                                    "
                                                    @destaque="
                                                        onToggleDestaqueArvore(
                                                            c,
                                                            'calendario:' +
                                                                aula.id,
                                                        )
                                                    "
                                                />
                                                <button
                                                    type="button"
                                                    @click="
                                                        ctx.definirEscopoAlvo(
                                                            ctx.selectedScopeKey
                                                                .value ===
                                                                'calendario:' +
                                                                    aula.id
                                                                ? null
                                                                : 'calendario:' +
                                                                      aula.id,
                                                        )
                                                    "
                                                    class="ed-add-btn-mini"
                                                    :class="{
                                                        'ed-add-btn-mini--active':
                                                            ctx.selectedScopeKey
                                                                .value ===
                                                            'calendario:' +
                                                                aula.id,
                                                    }"
                                                >
                                                    <Icon
                                                        :name="
                                                            ctx.selectedScopeKey
                                                                .value ===
                                                            'calendario:' +
                                                                aula.id
                                                                ? 'ph:x-bold'
                                                                : 'ph:plus-bold'
                                                        "
                                                        class="w-3 h-3"
                                                    />
                                                    <span>
                                                        {{
                                                            ctx.selectedScopeKey
                                                                .value ===
                                                            "calendario:" +
                                                                aula.id
                                                                ? "Cancelar"
                                                                : "Adicionar"
                                                        }}
                                                    </span>
                                                </button>
                                            </div>
                                        </div>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>

            <!-- ── COLUNA DIREITA: Navegador de conteúdos (entra com slideInRight) ──── -->
            <div
                v-if="ctx.selectedScopeKey.value"
                class="ed-split-panel ed-navegador--alvo flex-1 min-w-0"
                style="animation: slideInRight 0.3s cubic-bezier(0.16, 1, 0.3, 1)"
            >
                <div class="ed-split-head flex-col items-stretch gap-3">
                    <div class="flex items-center justify-between gap-2 flex-wrap">
                        <div class="flex items-center gap-2 min-w-0 flex-1">
                            <span class="ed-count-badge uppercase shrink-0">
                                Conteúdos
                            </span>
                            <span
                                class="text-xs font-semibold truncate"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ ctx.programaSelecionado.value.descricao }}
                            </span>
                        </div>
                        <span
                            class="ed-label-sm uppercase tabular-nums shrink-0"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ ctx.conteudosExibidos.value.length }} de
                            {{ ctx.conteudosDisponiveis.value.length }}
                        </span>
                    </div>

                    <!-- Barra completa de filtros (Busca, Tipo, Estado operacional e Só meus — visível em desktop e mobile) -->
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
                                aria-label="Buscar conteúdo no currículo"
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
                                        ctx.filtroTipo.value === t.value,
                                }"
                            >
                                {{ t.label }}
                            </button>
                        </div>
                    </div>

                    <!-- Filtros de Estado (primeira natureza — acessíveis sem abrir a sidebar) + Só Meus -->
                    <div class="flex flex-wrap items-center gap-1.5">
                        <button
                            v-for="est in estadosFiltro"
                            :key="est.key"
                            type="button"
                            @click="ctx.toggleFiltroEstado(est.key)"
                            class="ed-chip-btn"
                            :class="{
                                'ed-chip-btn--active':
                                    ctx.filtroEstado.value === est.key,
                            }"
                        >
                            {{ est.label }}
                        </button>
                        <button
                            type="button"
                            @click="ctx.filtroMeus.value = !ctx.filtroMeus.value"
                            class="ed-chip-btn"
                            :class="{
                                'ed-chip-btn--active': ctx.filtroMeus.value,
                            }"
                        >
                            Só meus
                        </button>
                    </div>

                    <!-- Indicador de escopo alvo -->
                    <div class="flex items-center justify-between gap-2 pt-1">
                        <div class="flex items-center gap-2 min-w-0">
                            <span
                                class="ed-label-sm uppercase shrink-0"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                Escopo alvo
                            </span>
                            <span class="ed-scope-pill truncate">
                                {{ ctx.selectedScopeKey.value }}
                            </span>
                        </div>
                        <button
                            type="button"
                            @click="ctx.definirEscopoAlvo(null)"
                            class="ed-label-sm uppercase inline-flex items-center gap-1 shrink-0 hover:underline"
                            style="color: var(--ed-error)"
                        >
                            <Icon name="ph:x-bold" class="w-3 h-3" />
                            <span>Cancelar</span>
                        </button>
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
                        Carregando...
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
                        Ajuste os filtros ou crie conteúdos no Repositório
                    </p>
                </div>

                <!-- Lista de conteúdos do painel direito -->
                <div
                    v-else
                    class="flex-1 overflow-y-auto p-3 flex flex-col gap-1.5 ed-scrollbar"
                >
                    <div
                        v-for="c in ctx.conteudosExibidos.value"
                        :key="c.id"
                        class="ed-assoc-row"
                        :class="{ 'ed-assoc-row--on': c.ativo }"
                    >
                        <span v-if="c.ativo" class="ed-assoc-accent" />

                        <button
                            type="button"
                            @click="onToggleAssociacaoPainel(c)"
                            class="ed-assoc-toggle"
                            :disabled="!ctx.selectedScopeKey.value"
                            :title="
                                c.op_id || c.herdado
                                    ? 'Desassociar do escopo'
                                    : 'Associar ao escopo'
                            "
                        >
                            <Icon
                                v-if="c.op_id || c.herdado"
                                name="ph:check-square-fill"
                                class="w-4 h-4"
                                style="color: var(--ed-secondary)"
                            />
                            <span
                                v-else
                                class="w-3.5 h-3.5 rounded-[2px] border inline-block"
                                style="border-color: var(--ed-outline)"
                            />
                        </button>

                        <button
                            v-if="c.id_arquivo"
                            type="button"
                            @click="ctx.abrirArquivo(c.id_arquivo)"
                            class="ed-file-btn"
                            title="Abrir arquivo"
                        >
                            <Icon
                                name="ph:file-arrow-down-bold"
                                class="w-3.5 h-3.5"
                            />
                        </button>
                        <div v-else class="w-[22px] h-[22px] shrink-0" />

                        <div class="flex flex-col flex-1 min-w-0 gap-1">
                            <span
                                class="text-xs font-semibold truncate"
                                :class="{
                                    'line-through opacity-45':
                                        c.op_id && !c.ativo,
                                }"
                            >
                                {{ c.titulo }}
                            </span>
                            <div class="flex items-center gap-1.5 flex-wrap">
                                <span
                                    class="ed-tipo-badge"
                                    :class="`ed-tipo--${c.tipo}`"
                                >
                                    {{ tipoLabel(c.tipo) }}
                                </span>
                                <span
                                    v-if="c.herdado && !c.op_id"
                                    class="ed-herdado-tag"
                                >
                                    da distribuição
                                </span>
                                <span
                                    v-for="b in c.blocos || []"
                                    :key="b.id"
                                    class="ed-bloco-tag"
                                >
                                    {{ b.titulo }}
                                </span>
                            </div>
                        </div>

                        <div
                            class="hidden xl:flex items-center gap-2 shrink-0 text-[11px]"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            <span
                                v-if="c.criado_por_nome"
                                style="color: var(--ed-secondary)"
                            >
                                {{ c.criado_por_nome }}
                            </span>
                            <span v-if="c.criado_em" class="tabular-nums">
                                {{ formatDate(c.criado_em) }}
                            </span>
                        </div>

                        <!-- Switch animado Visível / Oculto -->
                        <button
                            type="button"
                            @click="onToggleAtivoPainel(c)"
                            class="ed-switch-btn"
                            :class="c.ativo ? 'on' : 'off'"
                            :disabled="!ctx.selectedScopeKey.value"
                            :title="
                                c.ativo ? 'Ocultar do aluno' : 'Mostrar ao aluno'
                            "
                        >
                            <span class="ed-switch-label hidden sm:inline">
                                {{ c.ativo ? "Visível" : "Oculto" }}
                            </span>
                            <span class="ed-switch-track">
                                <span class="ed-switch-thumb" />
                            </span>
                        </button>

                        <!-- Engrenagem Timing -->
                        <button
                            v-if="c.op_id"
                            type="button"
                            @click="ctx.abrirConfigTiming(c)"
                            class="ed-icon-btn w-7 h-7 shrink-0"
                            title="Configurar disponibilidade/prazo"
                        >
                            <Icon name="ph:gear-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </div>
            </div>
        </div>

        <!-- ── Modal: Configurar Exibição (Timing) ──────────── -->
        <EdModal
            :modelValue="ctx.showModalTiming.value && Boolean(ctx.timingAlvo.value)"
            title="Configurar Exibição"
            eyebrow="CURRÍCULO • TIMING E PRAZOS"
            :subtitle="ctx.timingAlvo.value?.titulo || ''"
            size="sm"
            closeButtonClass="ds-modal-close-btn"
            @update:modelValue="ctx.showModalTiming.value = $event"
        >
            <div v-if="ctx.timingAlvo.value" class="flex flex-col gap-4">
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div class="flex flex-col gap-1.5">
                        <label
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Disponível a partir de
                        </label>
                        <input
                            v-model="ctx.formTiming.data_disponivel"
                            type="datetime-local"
                            class="ed-input tabular-nums"
                        />
                    </div>
                    <div class="flex flex-col gap-1.5">
                        <label
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Entrega limite
                        </label>
                        <input
                            v-model="ctx.formTiming.data_entrega_limite"
                            type="datetime-local"
                            class="ed-input tabular-nums"
                        />
                    </div>
                </div>

                <div
                    v-if="ctx.timingAlvo.value.tipo !== 'material'"
                    class="grid grid-cols-3 gap-3"
                >
                    <div class="flex flex-col gap-1.5">
                        <label
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Duração (min)
                        </label>
                        <input
                            v-model="ctx.formTiming.duracao_minutos"
                            type="number"
                            min="1"
                            placeholder="—"
                            class="ed-input tabular-nums"
                        />
                    </div>
                    <div class="flex flex-col gap-1.5">
                        <label
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Tentativas
                        </label>
                        <input
                            v-model="ctx.formTiming.tentativas_permitidas"
                            type="number"
                            min="1"
                            placeholder="—"
                            class="ed-input tabular-nums"
                        />
                    </div>
                    <div
                        v-if="ctx.timingAlvo.value.tipo === 'avaliacao'"
                        class="flex flex-col gap-1.5"
                    >
                        <label
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Pontuação máx.
                        </label>
                        <input
                            v-model="ctx.formTiming.pontuacao_maxima"
                            type="number"
                            min="0"
                            placeholder="—"
                            class="ed-input tabular-nums"
                        />
                    </div>
                </div>

                <p class="text-xs leading-relaxed" style="color: var(--ed-on-surface-variant)">
                    Deixe em branco para sem restrição. Datas em horário local.
                </p>
            </div>

            <template #footer>
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2 text-xs"
                    @click="ctx.showModalTiming.value = false"
                >
                    Cancelar
                </button>
                <button
                    type="button"
                    class="ed-btn-primary inline-flex items-center gap-2 px-5 py-2 text-xs"
                    :disabled="ctx.savingTiming.value"
                    @click="onSalvarTiming"
                >
                    <span v-if="ctx.savingTiming.value" class="ed-spinner !w-3.5 !h-3.5" />
                    <span>Salvar</span>
                </button>
            </template>
        </EdModal>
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

.ed-navegador--alvo {
    border-color: var(--ed-secondary);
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

.ed-scope-pill {
    font-family: var(--ed-font-mono);
    font-size: 0.6875rem;
    font-weight: 600;
    padding: 2px 8px;
    border-radius: 2px;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border: 1px solid var(--ed-secondary);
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

.ed-input {
    width: 100%;
    padding: 8px 10px !important;
    border-radius: 4px !important;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-size: 0.8125rem;
    outline: none;
}

.ed-input:focus {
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

.ed-accordion-trigger {
    display: flex;
    align-items: center;
    gap: 8px;
    width: 100%;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
    font-size: 0.75rem;
    font-weight: 700;
    cursor: pointer;
    transition: background-color 0.15s ease, border-color 0.15s ease;
    text-align: left;
    margin-bottom: 2px;
}

.ed-accordion-trigger:hover {
    background-color: var(--ed-surface-container);
    border-color: var(--ed-secondary);
}

.ed-accordion-trigger.sub {
    padding: 7px 10px;
    font-size: 0.725rem;
    background-color: var(--ed-card-bg);
}

.ed-accordion-arrow {
    flex-shrink: 0;
    color: var(--ed-on-surface-variant);
    transition: transform 0.15s ease;
}

.ed-accordion-arrow.rotated {
    transform: rotate(180deg);
}

.ed-accordion-count {
    margin-left: auto;
    font-family: var(--ed-font-mono);
    font-size: 0.625rem;
    font-weight: 600;
    color: var(--ed-on-surface-variant);
    background-color: var(--ed-surface-container);
    border: 1px solid var(--ed-outline-variant);
    padding: 1px 7px;
    border-radius: 2px;
    flex-shrink: 0;
}

.ed-accordion-content {
    display: flex;
    flex-direction: column;
    gap: 2px;
    padding: 2px 0 2px 14px;
    border-left: 1px solid var(--ed-outline-variant);
    margin-left: 6px;
}

.ed-add-btn-mini {
    padding: 7px 12px;
    border-radius: 4px;
    font-family: var(--ed-font-mono);
    font-size: 0.625rem;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    border: 1px dashed var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition: all 0.15s ease;
    margin: 4px 0;
    width: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 6px;
}

.ed-add-btn-mini:hover {
    border-color: var(--ed-secondary);
    color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ed-add-btn-mini--active {
    border-style: solid;
    border-color: var(--ed-primary);
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ed-assoc-row {
    position: relative;
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 8px 10px 8px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    overflow: hidden;
    transition: all 0.15s ease;
}

.ed-assoc-row:hover {
    border-color: var(--ed-secondary);
    background-color: var(--ed-surface-container);
}

.ed-assoc-row--on {
    background-color: color-mix(
        in srgb,
        var(--ed-secondary-container) 40%,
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

.ed-assoc-toggle {
    flex-shrink: 0;
    cursor: pointer;
    background: none;
    border: none;
    padding: 0;
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-assoc-toggle:disabled {
    opacity: 0.35;
    cursor: not-allowed;
}

.ed-file-btn {
    width: 22px;
    height: 22px;
    flex-shrink: 0;
    border: none;
    background: transparent;
    cursor: pointer;
    display: flex;
    align-items: center;
    justify-content: center;
    border-radius: 4px;
    color: var(--ed-on-surface-variant);
    transition: all 0.15s ease;
}

.ed-file-btn:hover {
    color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ed-switch-btn {
    display: flex;
    align-items: center;
    gap: 6px;
    border: none;
    background: transparent;
    cursor: pointer;
    padding: 0;
    flex-shrink: 0;
}

.ed-switch-btn:disabled {
    opacity: 0.35;
    cursor: not-allowed;
}

.ed-switch-label {
    font-family: var(--ed-font-mono);
    font-size: 9px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    color: var(--ed-on-surface-variant);
    transition: color 0.15s ease;
}

.ed-switch-btn.on .ed-switch-label {
    color: var(--ed-secondary);
}

.ed-switch-track {
    width: 24px;
    height: 14px;
    border-radius: 7px;
    background-color: var(--ed-outline-variant);
    position: relative;
    transition: background-color 0.2s ease;
}

.ed-switch-btn.on .ed-switch-track {
    background-color: var(--ed-secondary);
}

.ed-switch-thumb {
    width: 10px;
    height: 10px;
    border-radius: 5px;
    background-color: var(--ed-on-primary);
    position: absolute;
    top: 2px;
    left: 2px;
    transition: transform 0.2s ease;
}

.ed-switch-btn.on .ed-switch-thumb {
    transform: translateX(10px);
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

.ed-herdado-tag {
    font-family: var(--ed-font-mono);
    font-size: 9px;
    font-weight: 600;
    text-transform: uppercase;
    padding: 1px 6px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-secondary);
}

.ed-bloco-tag {
    font-family: var(--ed-font-mono);
    font-size: 9px;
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
