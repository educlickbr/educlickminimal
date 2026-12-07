<script setup lang="ts">
import { computed } from "vue";
import {
    labelTipoCand,
    labelTipoProc,
} from "~/composables/formularios/useFormulariosLista";
import type { FormulariosContext } from "~/composables/formularios/useFormularios";

const props = defineProps<{ ctx: FormulariosContext }>();
const {
    formView,
    perguntasCtx,
    listaCtx,
    builderCtx,
    core,
    baseItems,
    abrirFormulario,
    novoFormulario,
    voltarParaLista,
} = props.ctx;

const opcoesTipoCand = [
    { value: "", label: "SELECIONE O TIPO" },
    { value: "estudante", label: "ESTUDANTE" },
    { value: "docente", label: "DOCENTE" },
    { value: "externo", label: "EXTERNO" },
];

const opcoesEscopo = [
    { value: "", label: "SELECIONE O ESCOPO" },
    { value: "area", label: "ÁREA" },
    { value: "programa", label: "PROGRAMA" },
    { value: "global", label: "GLOBAL (INSTITUIÇÃO)" },
];

const opcoesTipoProc = [
    { value: "", label: "SELECIONE O TIPO" },
    { value: "matricula", label: "MATRÍCULA" },
    { value: "seletivo", label: "PROCESSO SELETIVO" },
];

const opcoesContexto = computed(() => {
    const base = [{ value: "", label: "SELECIONE..." }];
    if (builderCtx.contextType.value === "area") {
        return [
            ...base,
            ...listaCtx.areas.value.map((a: any) => ({
                value: String(a.id),
                label: String(a.nome_area || "—").toUpperCase(),
            })),
        ];
    }
    return [
        ...base,
        ...listaCtx.programas.value.map((p: any) => ({
            value: String(p.id),
            label: String(p.descricao || "—").toUpperCase(),
        })),
    ];
});
</script>

<template>
    <div>
        <!-- ── VISTA LISTA ── -->
        <div v-if="formView === 'list'" class="flex flex-col gap-6">
            <div
                v-if="listaCtx.loading.value"
                class="py-16 flex flex-col items-center justify-center gap-3"
            >
                <div class="ed-spinner" />
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Carregando formulários...
                </span>
            </div>

            <div
                v-else-if="listaCtx.formulariosSalvos.value.length === 0"
                class="ed-empty-box"
            >
                <Icon
                    name="ph:file-text-bold"
                    class="w-9 h-9 mb-3"
                    style="color: var(--ed-outline)"
                />
                <p class="text-base font-semibold">
                    Nenhum formulário configurado
                </p>
                <p
                    class="ed-label-sm uppercase mt-1"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Crie seu primeiro formulário para configurar os campos de
                    inscrição.
                </p>
                <button
                    type="button"
                    class="ed-btn-primary mt-5 inline-flex items-center gap-2 px-5 py-2.5"
                    @click="novoFormulario"
                >
                    <Icon name="ph:plus-bold" class="w-4 h-4" />
                    <span>Criar Primeiro Formulário</span>
                </button>
            </div>

            <div
                v-else
                class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4"
            >
                <article
                    v-for="(f, idx) in listaCtx.formulariosSalvos.value"
                    :key="idx"
                    class="ed-form-card group"
                    @click="abrirFormulario(f)"
                >
                    <div class="ed-form-card-icon">
                        <Icon name="ph:file-text-bold" class="w-5 h-5" />
                    </div>

                    <div class="flex-1 min-w-0 flex flex-col gap-2">
                        <h3 class="text-base font-semibold truncate">
                            {{ f.contexto_nome || "Sem nome" }}
                        </h3>

                        <div class="flex items-center gap-1.5 flex-wrap">
                            <span
                                class="ed-badge ed-badge--accent ed-label-sm uppercase"
                            >
                                {{
                                    f.contexto_tipo === "area"
                                        ? "ÁREA"
                                        : f.contexto_tipo === "global"
                                          ? "GLOBAL"
                                          : "PROGRAMA"
                                }}
                            </span>
                            <span
                                class="ed-badge ed-badge--success ed-label-sm uppercase"
                            >
                                {{ labelTipoProc[f.tipo_proc] || f.tipo_proc }}
                            </span>
                            <span
                                class="ed-badge ed-badge--warning ed-label-sm uppercase"
                            >
                                {{ labelTipoCand[f.tipo_cand] || f.tipo_cand }}
                            </span>
                        </div>

                        <span
                            class="ed-label-sm uppercase tabular-nums"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ f.total_campos }} CAMPO{{
                                f.total_campos !== 1 ? "S" : ""
                            }}
                        </span>
                    </div>

                    <Icon
                        name="ph:caret-right-bold"
                        class="w-4 h-4 shrink-0 opacity-40 group-hover:opacity-100 group-hover:translate-x-0.5 transition-all"
                        style="color: var(--ed-on-surface-variant)"
                    />
                </article>
            </div>
        </div>

        <!-- ── VISTA BUILDER ── -->
        <div v-else class="flex flex-col gap-5">
            <!-- Breadcrumb -->
            <div class="flex items-center justify-between gap-4 flex-wrap">
                <div class="flex items-center gap-2">
                    <button
                        type="button"
                        class="ed-back-btn ed-label-sm uppercase"
                        @click="voltarParaLista"
                    >
                        <Icon name="ph:arrow-left-bold" class="w-3.5 h-3.5" />
                        <span>FORMULÁRIOS</span>
                    </button>
                    <span
                        class="ed-label-sm"
                        style="color: var(--ed-outline)"
                    >
                        /
                    </span>
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-secondary)"
                    >
                        EDITOR DE LAYOUT
                    </span>
                </div>
            </div>

            <div class="builder-layout">
                <!-- Sidebar: Banco de Perguntas Arrastáveis -->
                <aside class="builder-sidebar">
                    <div
                        class="pb-3 mb-3 border-b"
                        style="border-color: var(--ed-outline-variant)"
                    >
                        <h4
                            class="ed-label-md uppercase"
                            style="color: var(--ed-secondary)"
                        >
                            BANCO DE PERGUNTAS
                        </h4>
                        <p
                            class="text-xs mt-1"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Arraste os campos para o quadro ao lado.
                        </p>
                    </div>

                    <div
                        class="flex flex-col gap-2 overflow-y-auto overflow-x-hidden max-h-[65vh] ed-scrollbar pr-1 pb-1"
                    >
                        <div
                            v-for="p in perguntasCtx.perguntas.value"
                            :key="p.id"
                            class="draggable-field"
                            draggable="true"
                            @dragstart="builderCtx.onDragStart($event, p.id)"
                        >
                            <Icon
                                name="ph:dots-six-vertical-bold"
                                class="w-4 h-4 shrink-0"
                                style="color: var(--ed-outline)"
                            />
                            <div class="flex-1 min-w-0">
                                <div class="flex items-center gap-1.5 mb-0.5">
                                    <p class="text-xs font-semibold truncate">
                                        {{ p.label }}
                                    </p>
                                    <span
                                        v-if="p.global"
                                        class="ed-badge-xs ed-badge--warning ed-label-sm uppercase shrink-0"
                                    >
                                        GLOBAL
                                    </span>
                                </div>
                                <p
                                    class="ed-label-sm uppercase truncate"
                                    style="
                                        color: var(--ed-secondary);
                                        font-size: 10px;
                                    "
                                >
                                    {{
                                        core.getTipoPerguntaLabel(
                                            p.tipo_pergunta,
                                        )
                                    }}
                                </p>
                            </div>
                        </div>
                    </div>
                </aside>

                <!-- Main: Destino + Blocos + Canvas -->
                <div class="builder-main flex flex-col gap-5">
                    <!-- Destino do Formulário -->
                    <section class="ed-dest-box">
                        <div
                            class="flex items-center justify-between gap-4 pb-4 mb-4 border-b flex-wrap"
                            style="border-color: var(--ed-outline-variant)"
                        >
                            <h4
                                class="ed-label-md uppercase"
                                style="color: var(--ed-secondary)"
                            >
                                01 / DESTINO DO FORMULÁRIO
                            </h4>
                            <button
                                type="button"
                                class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                                :disabled="builderCtx.savingBuilder.value"
                                @click="builderCtx.saveFormConfig"
                            >
                                <Icon
                                    name="ph:floppy-disk-bold"
                                    class="w-4 h-4"
                                />
                                <span>
                                    {{
                                        builderCtx.savingBuilder.value
                                            ? "Salvando..."
                                            : "Salvar Layout"
                                    }}
                                </span>
                            </button>
                        </div>

                        <div
                            class="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4"
                        >
                            <div class="flex flex-col gap-1.5">
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    TIPO DE CANDIDATO
                                </span>
                                <EdDropdown
                                    v-model="builderCtx.selectedTipoCand.value"
                                    :options="opcoesTipoCand"
                                    aria-label="Tipo de candidato"
                                    variant="outlined"
                                />
                            </div>

                            <div class="flex flex-col gap-1.5">
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    ESCOPO
                                </span>
                                <EdDropdown
                                    v-model="builderCtx.contextType.value"
                                    :options="opcoesEscopo"
                                    aria-label="Escopo"
                                    variant="outlined"
                                    :disabled="
                                        builderCtx.selectedTipoCand.value ===
                                        'docente'
                                    "
                                />
                            </div>

                            <div
                                v-if="builderCtx.contextType.value !== 'global'"
                                class="flex flex-col gap-1.5"
                            >
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    {{
                                        builderCtx.contextType.value === "area"
                                            ? "ÁREA"
                                            : "PROGRAMA"
                                    }}
                                </span>
                                <EdDropdown
                                    v-model="builderCtx.selectedContextId.value"
                                    :options="opcoesContexto"
                                    aria-label="Contexto"
                                    variant="outlined"
                                />
                            </div>

                            <div class="flex flex-col gap-1.5">
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    TIPO DE PROCESSO
                                </span>
                                <EdDropdown
                                    v-model="builderCtx.selectedTipoProc.value"
                                    :options="opcoesTipoProc"
                                    aria-label="Tipo de processo"
                                    variant="outlined"
                                />
                            </div>
                        </div>
                    </section>

                    <!-- Abas de Blocos -->
                    <div
                        class="flex gap-2 overflow-x-auto pb-1 scrollbar-hide items-center"
                    >
                        <button
                            v-for="(bloco, idx) in builderCtx.builderBlocos
                                .value"
                            :key="idx"
                            type="button"
                            class="ed-bloco-tab ed-label-sm uppercase"
                            :class="{
                                'ed-bloco-tab--active':
                                    builderCtx.activeBuilderBlocoIndex.value ===
                                    idx,
                            }"
                            @click="
                                builderCtx.activeBuilderBlocoIndex.value = idx
                            "
                        >
                            <span>{{ bloco }}</span>
                            <span
                                v-if="
                                    builderCtx.activeBuilderBlocoIndex.value ===
                                        idx &&
                                    builderCtx.builderBlocos.value.length > 1
                                "
                                class="ed-bloco-remove"
                                title="Remover Bloco"
                                @click.stop="builderCtx.removerBlocoAtual"
                            >
                                <Icon name="ph:x-bold" class="w-3 h-3" />
                            </span>
                        </button>

                        <button
                            type="button"
                            class="ed-bloco-add ed-label-sm uppercase"
                            @click="builderCtx.abrirModalNovoBloco"
                        >
                            <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                            <span>NOVO BLOCO</span>
                        </button>
                    </div>

                    <!-- Canvas (preserva 100% da mecânica de drag/drop, split e orphaned slot) -->
                    <div
                        class="canvas-grid"
                        :class="{
                            'canvas-empty':
                                builderCtx.builderItems.value.length === 0,
                        }"
                        @dragover.prevent=""
                        @drop="builderCtx.onDrop"
                    >
                        <div
                            v-if="builderCtx.loadingBuilder.value"
                            class="col-span-full flex justify-center py-10"
                        >
                            <div class="ed-spinner" />
                        </div>

                        <!-- Campos fixos do bloco 0 -->
                        <template
                            v-if="
                                builderCtx.activeBuilderBlocoIndex.value === 0
                            "
                        >
                            <div
                                v-for="(base, bidx) in baseItems"
                                :key="'base-' + bidx"
                                class="canvas-item locked"
                                style="grid-column: span 2 / span 2"
                            >
                                <div class="canvas-item-inner">
                                    <div class="flex-1 min-w-0">
                                        <div
                                            class="ed-label-sm uppercase mb-1.5 flex items-center gap-2"
                                            style="
                                                color: var(
                                                    --ed-on-surface-variant
                                                );
                                            "
                                        >
                                            <span>{{ base.label }}</span>
                                            <span
                                                class="ed-badge-xs ed-badge--neutral inline-flex items-center gap-1"
                                            >
                                                <Icon
                                                    name="ph:lock-simple-bold"
                                                    class="w-2.5 h-2.5"
                                                />
                                                FIXO
                                            </span>
                                        </div>
                                        <div class="ed-canvas-mock-input">
                                            Padrão do sistema
                                        </div>
                                    </div>
                                </div>
                            </div>
                        </template>

                        <!-- Campos do bloco atual -->
                        <template
                            v-for="(item, idx) in builderCtx.currentBlocoItems
                                .value"
                            :key="idx"
                        >
                            <div
                                class="canvas-item group"
                                :class="{
                                    'canvas-item--drag-top':
                                        builderCtx.dragOverCanvasIndex.value ===
                                            idx &&
                                        builderCtx.dragOverZone.value === 'top',
                                    'canvas-item--drag-bottom':
                                        builderCtx.dragOverCanvasIndex.value ===
                                            idx &&
                                        builderCtx.dragOverZone.value ===
                                            'bottom',
                                    'canvas-item--drag-over':
                                        builderCtx.dragOverCanvasIndex.value ===
                                            idx &&
                                        builderCtx.dragOverZone.value ===
                                            'over',
                                    'canvas-item--split-left':
                                        builderCtx.dragOverCanvasIndex.value ===
                                            idx &&
                                        builderCtx.dragOverZone.value ===
                                            'split-left',
                                    'canvas-item--split-right':
                                        builderCtx.dragOverCanvasIndex.value ===
                                            idx &&
                                        builderCtx.dragOverZone.value ===
                                            'split-right',
                                }"
                                :style="{
                                    gridColumn:
                                        item.largura === '2'
                                            ? 'span 2 / span 2'
                                            : 'span 1 / span 1',
                                }"
                                draggable="true"
                                @dragstart="
                                    builderCtx.onCanvasDragStart($event, idx)
                                "
                                @dragover="
                                    builderCtx.onCanvasDragOver($event, idx)
                                "
                                @dragleave="builderCtx.onCanvasDragLeave"
                                @drop.stop="
                                    builderCtx.onCanvasItemDrop($event, idx)
                                "
                            >
                                <div class="canvas-item-inner">
                                    <div
                                        class="drag-handle opacity-35 group-hover:opacity-100 mr-3 shrink-0 cursor-grab transition-opacity"
                                        title="Arraste para reordenar"
                                    >
                                        <Icon
                                            name="ph:dots-six-vertical-bold"
                                            class="w-4 h-4"
                                            style="color: var(--ed-outline)"
                                        />
                                    </div>

                                    <div class="flex-1 mr-3 min-w-0">
                                        <div
                                            class="ed-label-sm uppercase mb-1.5 flex items-center gap-2 flex-wrap"
                                            style="color: var(--ed-on-surface)"
                                        >
                                            <span>{{ item.label }}</span>
                                            <span
                                                class="ed-badge-xs ed-badge--accent"
                                            >
                                                {{
                                                    core.getTipoPerguntaLabel(
                                                        item.tipo_pergunta,
                                                    )
                                                }}
                                            </span>
                                            <span
                                                v-if="item.obrigatorio"
                                                class="ed-badge-xs ed-badge--warning"
                                                title="Campo obrigatório"
                                            >
                                                OBRIGATÓRIO
                                            </span>
                                        </div>
                                        <div class="ed-canvas-mock-input">
                                            {{
                                                item.placeholder ||
                                                "Preencha aqui..."
                                            }}
                                        </div>
                                    </div>

                                    <div
                                        class="flex flex-col items-end gap-1.5 opacity-80 group-hover:opacity-100 transition-opacity shrink-0"
                                    >
                                        <div class="canvas-actions">
                                            <button
                                                type="button"
                                                class="action-btn"
                                                :class="{
                                                    'action-btn--warn-active':
                                                        item.obrigatorio,
                                                }"
                                                title="Obrigatório"
                                                @click.prevent.stop="
                                                    builderCtx.toggleObrigatorio(
                                                        idx,
                                                    )
                                                "
                                            >
                                                *
                                            </button>
                                            <button
                                                type="button"
                                                class="action-btn"
                                                title="Alternar largura (1 ou 2 colunas)"
                                                @click.prevent.stop="
                                                    builderCtx.toggleLargura(
                                                        idx,
                                                    )
                                                "
                                            >
                                                ⬌
                                            </button>
                                            <button
                                                type="button"
                                                class="action-btn action-remove"
                                                title="Remover"
                                                @click="
                                                    builderCtx.removeBuilderItem(
                                                        idx,
                                                    )
                                                "
                                            >
                                                <Icon
                                                    name="ph:trash-bold"
                                                    class="w-3.5 h-3.5"
                                                />
                                            </button>
                                        </div>

                                        <div
                                            v-if="
                                                builderCtx.builderBlocos.value
                                                    .length > 1
                                            "
                                            class="relative w-24"
                                            title="Mudar bloco"
                                        >
                                            <select
                                                class="ed-bloco-move-select ed-label-sm uppercase"
                                                @change="
                                                    builderCtx.mudarBlocoItem(
                                                        idx,
                                                        $event,
                                                    )
                                                "
                                            >
                                                <option
                                                    value=""
                                                    disabled
                                                    selected
                                                >
                                                    Bloco...
                                                </option>
                                                <option
                                                    v-for="b in builderCtx.builderBlocos.value.filter(
                                                        (bl) =>
                                                            bl !==
                                                            builderCtx
                                                                .currentBloco
                                                                .value,
                                                    )"
                                                    :key="b"
                                                    :value="b"
                                                >
                                                    {{ b }}
                                                </option>
                                            </select>
                                        </div>
                                    </div>
                                </div>
                            </div>

                            <!-- Orphaned Drop Slot (preservado) -->
                            <div
                                v-if="builderCtx.isOrphaned(idx)"
                                class="drop-slot"
                                :class="{
                                    'drop-slot--active':
                                        builderCtx.dragOverSlotIdx.value ===
                                        idx,
                                }"
                                @dragover="
                                    builderCtx.onSlotDragOver($event, idx)
                                "
                                @dragleave="builderCtx.onSlotDragLeave"
                                @drop.stop="builderCtx.onSlotDrop($event, idx)"
                            >
                                <span class="ed-label-sm uppercase">
                                    SOLTAR AQUI
                                </span>
                            </div>
                        </template>

                        <!-- Canvas Vazio -->
                        <div
                            v-if="builderCtx.builderItems.value.length === 0"
                            style="grid-column: span 2 / span 2"
                            class="ed-canvas-empty-drop"
                        >
                            <Icon
                                name="ph:hand-grabbing-bold"
                                class="w-6 h-6 mb-2"
                                style="color: var(--ed-outline)"
                            />
                            <span
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                ARRASTE OS CAMPOS PARA CÁ
                            </span>
                        </div>
                    </div>
                </div>
            </div>

            <!-- Modal Novo Bloco -->
            <EdModal
                :modelValue="builderCtx.showModalBloco.value"
                title="Novo Bloco"
                eyebrow="ORGANIZAÇÃO DO FORMULÁRIO"
                subtitle="Agrupe perguntas em seções lógicas."
                size="sm"
                @close="builderCtx.showModalBloco.value = false"
            >
                <label class="flex flex-col gap-1.5">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        NOME DO BLOCO
                    </span>
                    <input
                        v-model="builderCtx.novoBlocoNome.value"
                        type="text"
                        placeholder="Ex: Dados Pessoais"
                        class="ed-bloco-input"
                        @keyup.enter="builderCtx.confirmarNovoBloco"
                    />
                </label>

                <template #footer>
                    <div class="flex items-center justify-end gap-2.5 w-full">
                        <button
                            type="button"
                            class="ed-btn-secondary px-4 py-2"
                            @click="builderCtx.showModalBloco.value = false"
                        >
                            Cancelar
                        </button>
                        <button
                            type="button"
                            class="ed-btn-primary px-5 py-2"
                            @click="builderCtx.confirmarNovoBloco"
                        >
                            Criar Bloco
                        </button>
                    </div>
                </template>
            </EdModal>
        </div>
    </div>
</template>

<style scoped>
/* ── Empty & List Cards ───────────────────────────────── */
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

.ed-form-card {
    display: flex;
    align-items: center;
    gap: 16px;
    padding: 20px;
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    cursor: pointer;
    transition: border-color 100ms ease-out;
}

.ed-form-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-form-card-icon {
    width: 40px;
    height: 40px;
    border-radius: 2px;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-badge {
    padding: 3px 8px;
    border-radius: 2px;
    white-space: nowrap;
}

.ed-badge-xs {
    padding: 2px 6px;
    border-radius: 2px;
    font-size: 9px;
    line-height: 12px;
    white-space: nowrap;
}

.ed-badge--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-badge--success {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}

.ed-badge--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.ed-badge--neutral {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
}

/* ── Breadcrumb ───────────────────────────────────────── */
.ed-back-btn {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 6px 10px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-back-btn:hover {
    border-color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

/* ── Builder Layout ───────────────────────────────────── */
.builder-layout {
    display: grid;
    grid-template-columns: 1fr;
    gap: 20px;
    align-items: start;
}

@media (min-width: 1024px) {
    .builder-layout {
        grid-template-columns: 280px minmax(0, 1fr);
    }
}

.builder-sidebar {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 16px;
}

.draggable-field {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 10px 12px;
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    cursor: grab;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.draggable-field:hover {
    border-color: var(--ed-secondary);
    background-color: var(--ed-surface-container);
}

.builder-main {
    min-width: 0;
}

.ed-dest-box {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 20px;
    position: relative;
    z-index: 10;
}

/* ── Blocos Tabs ──────────────────────────────────────── */
.ed-bloco-tab {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    padding: 8px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    white-space: nowrap;
    transition: border-color 100ms ease-out, background-color 100ms ease-out,
        color 100ms ease-out;
}

.ed-bloco-tab:hover:not(.ed-bloco-tab--active) {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
}

.ed-bloco-tab--active {
    border-color: var(--ed-primary);
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ed-bloco-remove {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    opacity: 0.7;
    transition: opacity 100ms ease-out;
}

.ed-bloco-remove:hover {
    opacity: 1;
}

.ed-bloco-add {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 8px 14px;
    border-radius: 4px;
    border: 1px dashed var(--ed-outline-variant);
    background-color: transparent;
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    white-space: nowrap;
    transition: border-color 100ms ease-out, color 100ms ease-out;
}

.ed-bloco-add:hover {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
}

/* ── Canvas & Drag/Drop Zones (100% preservadas) ─────── */
.canvas-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 12px;
}

.canvas-item {
    position: relative;
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    transition: border-color 120ms ease-out, background-color 120ms ease-out;
}

.canvas-item:hover {
    border-color: var(--ed-on-surface);
}

.canvas-item.locked {
    opacity: 0.6;
    pointer-events: none;
    background-color: var(--ed-surface-low);
}

.canvas-item-inner {
    display: flex;
    align-items: center;
    padding: 12px 16px;
}

.ed-canvas-mock-input {
    height: 34px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    width: 100%;
    display: flex;
    align-items: center;
    padding: 0 10px;
    font-size: 12px;
    color: var(--ed-outline);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.canvas-actions {
    display: flex;
    gap: 4px;
}

.action-btn {
    width: 26px;
    height: 26px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface-variant);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    font-size: 12px;
    font-weight: 700;
    transition: border-color 100ms ease-out, color 100ms ease-out,
        background-color 100ms ease-out;
}

.action-btn:hover {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.action-btn--warn-active {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border-color: var(--ed-warning);
}

.action-remove:hover {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
}

.ed-bloco-move-select {
    width: 100%;
    height: 24px;
    border-radius: 2px !important;
    padding: 0 6px !important;
    font-size: 10px !important;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-low) !important;
    color: var(--ed-on-surface) !important;
    cursor: pointer;
}

.drop-slot {
    padding: 16px;
    border: 2px dashed var(--ed-outline-variant);
    border-radius: 4px;
    text-align: center;
    color: var(--ed-on-surface-variant);
    display: flex;
    align-items: center;
    justify-content: center;
    transition: border-color 120ms ease-out, background-color 120ms ease-out,
        color 120ms ease-out;
}

.drop-slot--active {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.canvas-item--drag-top {
    border-top: 3px solid var(--ed-secondary);
}

.canvas-item--drag-bottom {
    border-bottom: 3px solid var(--ed-secondary);
}

.canvas-item--drag-over {
    border-color: var(--ed-secondary);
}

.canvas-item--split-left::before {
    content: "";
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 4px;
    background: var(--ed-secondary);
    border-radius: 4px 0 0 4px;
}

.canvas-item--split-right::after {
    content: "";
    position: absolute;
    right: 0;
    top: 0;
    bottom: 0;
    width: 4px;
    background: var(--ed-secondary);
    border-radius: 0 4px 4px 0;
}

.ed-canvas-empty-drop {
    padding: 44px 20px;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    text-align: center;
    border: 2px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

.ed-bloco-input {
    width: 100%;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-body);
    font-size: 14px;
}

.ed-bloco-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}

.scrollbar-hide::-webkit-scrollbar {
    display: none;
}
.scrollbar-hide {
    -ms-overflow-style: none;
    scrollbar-width: none;
}
</style>
