<script setup lang="ts">
defineOptions({ inheritAttrs: false });

const props = defineProps<{
    ciclo: any;
    expanded?: boolean;
}>();

const emit = defineEmits<{
    (e: "atribuir", ciclo: any, comp: any): void;
    (e: "remover", idAtribuicao: string): void;
    (e: "toggle", idCiclo: string): void;
}>();

function getDocenteNome(doc: any): string {
    if (!doc) return "—";
    return doc.docente_nome || doc.nome_completo || doc.nome || "—";
}

function tipoConfig(tipo: string) {
    switch (tipo) {
        case "titular":
            return { cls: "ed-chip--titular", label: "Titular" };
        case "substituto":
            return { cls: "ed-chip--substituto", label: "Substituto" };
        case "auxiliar":
            return { cls: "ed-chip--auxiliar", label: "Auxiliar" };
        default:
            return { cls: "ed-chip--outro", label: tipo || "Outro" };
    }
}

function formatDate(dateStr: string) {
    if (!dateStr) return "";
    return dateStr.split("-").reverse().join("/");
}
</script>

<template>
    <article
        class="ed-ciclo-card"
        :class="{ 'ed-ciclo-card--expanded': props.expanded }"
    >
        <!-- Barra de acento editorial da entidade -->
        <div class="ed-ciclo-accent" />

        <!-- Header do ciclo -->
        <button
            type="button"
            class="ed-ciclo-header"
            :aria-expanded="props.expanded"
            :aria-controls="
                props.expanded ? `ciclo-${ciclo.id_ciclo}` : undefined
            "
            @click="emit('toggle', ciclo.id_ciclo)"
        >
            <div class="ed-ciclo-icon">
                <Icon name="ph:book-bookmark-bold" class="w-4 h-4" />
            </div>

            <div class="flex-1 min-w-0">
                <h3 class="ed-ciclo-titulo truncate">
                    {{ ciclo.modulo_nome }}
                </h3>
                <p class="ed-ciclo-sub tabular-nums truncate">
                    <span>{{ ciclo.ciclo_descricao }}</span>
                    <span v-if="ciclo.data_ini">
                        · {{ formatDate(ciclo.data_ini) }}</span
                    >
                    <span v-if="ciclo.data_fim">
                        até {{ formatDate(ciclo.data_fim) }}</span
                    >
                </p>
            </div>

            <span class="ed-count-pill ed-label-sm uppercase tabular-nums shrink-0">
                {{ ciclo.componentes?.length || 0 }} componente{{
                    ciclo.componentes?.length !== 1 ? "s" : ""
                }}
            </span>
            <Icon
                name="ph:caret-down-bold"
                class="ed-ciclo-chevron w-4 h-4 shrink-0"
                aria-hidden="true"
            />
        </button>

        <!-- Lista de Componentes -->
        <div
            v-if="props.expanded"
            :id="`ciclo-${ciclo.id_ciclo}`"
            class="ed-componentes-viewport ed-scrollbar"
        >
            <div class="ed-componentes-list">
                <div
                    v-for="comp in ciclo.componentes || []"
                    :key="comp.id_modulo_componente"
                    class="ed-comp-row"
                >
                    <!-- Indicador lateral -->
                    <div class="ed-comp-level-bar" aria-hidden="true" />

                    <!-- Informações do componente -->
                    <div class="ed-comp-info">
                        <p class="ed-comp-nome">{{ comp.componente_nome }}</p>
                        <p class="ed-comp-meta tabular-nums">
                            <span v-if="comp.carga_horaria">
                                {{ comp.carga_horaria }} min
                            </span>
                            <span
                                v-if="
                                    comp.carga_horaria &&
                                    comp.obrigatorio !== undefined
                                "
                            >
                                ·
                            </span>
                            <span
                                v-if="comp.obrigatorio"
                                class="font-medium"
                                style="color: var(--ed-success)"
                            >
                                Obrigatório
                            </span>
                            <span
                                v-else
                                class="font-medium"
                                style="color: var(--ed-warning)"
                            >
                                Eletivo
                            </span>
                        </p>
                    </div>

                    <!-- Docentes atribuídos -->
                    <div class="ed-comp-docentes">
                        <template v-if="comp.docentes?.length">
                            <div
                                v-for="doc in comp.docentes"
                                :key="doc.id_atribuicao"
                                class="ed-doc-chip"
                                :class="tipoConfig(doc.tipo).cls"
                            >
                                <span
                                    class="ed-doc-chip-dot"
                                    aria-hidden="true"
                                />
                                <span
                                    class="ed-doc-chip-nome"
                                    :title="getDocenteNome(doc)"
                                >
                                    {{ getDocenteNome(doc) }}
                                </span>
                                <span class="ed-doc-chip-sep" aria-hidden="true">
                                    ·
                                </span>
                                <span class="ed-doc-chip-tipo ed-label-sm uppercase">
                                    {{ tipoConfig(doc.tipo).label }}
                                </span>
                                <button
                                    type="button"
                                    class="ed-doc-chip-remove"
                                    title="Remover atribuição"
                                    aria-label="Remover atribuição"
                                    @click.stop="emit('remover', doc.id_atribuicao)"
                                >
                                    <Icon name="ph:x-bold" class="w-3 h-3" />
                                </button>
                            </div>
                        </template>
                        <span v-else class="ed-comp-sem-docente">
                            Nenhum docente atribuído
                        </span>
                    </div>

                    <!-- Botão atribuir -->
                    <div class="ed-comp-actions">
                        <button
                            type="button"
                            class="ed-btn-atribuir ed-label-sm uppercase"
                            @click.stop="emit('atribuir', ciclo, comp)"
                        >
                            <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                            <span>Atribuir</span>
                        </button>
                    </div>
                </div>
            </div>
        </div>
    </article>
</template>

<style scoped>
.ed-ciclo-card {
    display: flex;
    flex-direction: column;
    flex-shrink: 0;
    min-height: 0;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    overflow: hidden;
    transition: border-color 120ms ease-out;
}

.ed-ciclo-card--expanded {
    flex: 1 1 0%;
}

.ed-ciclo-card:hover {
    border-color: var(--ed-border-strong);
}

.ed-ciclo-accent {
    height: 3px;
    background-color: var(--ed-secondary);
}

.ed-ciclo-header {
    appearance: none;
    width: 100%;
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 14px 18px;
    border: 0;
    border-bottom: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: inherit;
    font: inherit;
    text-align: left;
    cursor: pointer;
}

.ed-ciclo-header:hover {
    background-color: var(--ed-surface-low);
}

.ed-ciclo-header:focus-visible {
    position: relative;
    z-index: 1;
    outline: 2px solid var(--ed-secondary);
    outline-offset: -2px;
}

.ed-ciclo-chevron {
    color: var(--ed-on-surface-variant);
    transition: transform 120ms ease-out;
}

.ed-ciclo-card--expanded .ed-ciclo-chevron {
    transform: rotate(180deg);
}

.ed-componentes-viewport {
    flex: 1 1 auto;
    min-height: 0;
    overflow-y: auto;
    overscroll-behavior: contain;
}

.ed-ciclo-icon {
    width: 34px;
    height: 34px;
    border-radius: 4px;
    background-color: var(--ed-secondary-container);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-secondary-container);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-ciclo-titulo {
    font-family: var(--ed-font-body);
    font-size: 15px;
    line-height: 20px;
    font-weight: 700;
    color: var(--ed-on-surface);
}

.ed-ciclo-sub {
    font-size: 12px;
    line-height: 16px;
    color: var(--ed-on-surface-variant);
    margin-top: 2px;
}

.ed-count-pill {
    padding: 4px 8px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-comp-row {
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 12px 18px;
    border-bottom: 1px solid var(--ed-outline-variant);
    flex-wrap: wrap;
    transition: background-color 100ms ease-out;
}

.ed-comp-row:hover {
    background-color: var(--ed-surface-low);
}

.ed-comp-row:last-child {
    border-bottom: none;
}

.ed-comp-level-bar {
    width: 3px;
    height: 28px;
    border-radius: 2px;
    background-color: var(--ed-secondary);
    opacity: 0.55;
    flex-shrink: 0;
}

.ed-comp-info {
    flex: 1 1 160px;
    min-width: 140px;
}

.ed-comp-nome {
    font-family: var(--ed-font-body);
    font-size: 14px;
    line-height: 19px;
    font-weight: 600;
    color: var(--ed-on-surface);
}

.ed-comp-meta {
    font-size: 11px;
    line-height: 16px;
    color: var(--ed-on-surface-variant);
    margin-top: 2px;
}

.ed-comp-docentes {
    display: flex;
    align-items: center;
    gap: 6px;
    flex-wrap: wrap;
    flex: 1.5 1 200px;
    min-width: 180px;
}

.ed-comp-sem-docente {
    font-size: 12px;
    font-style: italic;
    color: var(--ed-outline);
}

.ed-comp-actions {
    flex-shrink: 0;
    margin-left: auto;
}

.ed-doc-chip {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 4px 8px;
    border-radius: 2px;
    font-size: 12px;
    font-weight: 600;
    border: 1px solid var(--ed-outline-variant);
}

.ed-doc-chip-dot {
    width: 6px;
    height: 6px;
    border-radius: 9999px;
    flex-shrink: 0;
}

.ed-doc-chip-nome {
    white-space: nowrap;
}

.ed-doc-chip-sep {
    opacity: 0.45;
}

.ed-doc-chip-tipo {
    font-size: 10px;
    line-height: 12px;
}

.ed-doc-chip-remove {
    margin-left: 2px;
    opacity: 0.75;
    display: inline-flex;
    align-items: center;
    justify-content: center;
    padding: 2px;
    border: none;
    border-radius: 2px;
    background: transparent;
    color: inherit;
    cursor: pointer;
    transition: opacity 100ms ease-out, background-color 100ms ease-out;
}

.ed-doc-chip-remove:hover {
    opacity: 1;
    background-color: color-mix(in srgb, currentColor 12%, transparent);
}

.ed-chip--titular {
    background-color: var(--ed-success-container);
    border-color: color-mix(in srgb, var(--ed-success) 35%, transparent);
    color: var(--ed-on-success-container);
}
.ed-chip--titular .ed-doc-chip-dot {
    background-color: var(--ed-success);
}

.ed-chip--substituto {
    background-color: var(--ed-warning-container);
    border-color: color-mix(in srgb, var(--ed-warning) 35%, transparent);
    color: var(--ed-on-warning-container);
}
.ed-chip--substituto .ed-doc-chip-dot {
    background-color: var(--ed-warning);
}

.ed-chip--auxiliar {
    background-color: var(--ed-secondary-container);
    border-color: color-mix(in srgb, var(--ed-secondary) 35%, transparent);
    color: var(--ed-on-secondary-container);
}
.ed-chip--auxiliar .ed-doc-chip-dot {
    background-color: var(--ed-secondary);
}

.ed-chip--outro {
    background-color: var(--ed-surface-container);
    border-color: var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}
.ed-chip--outro .ed-doc-chip-dot {
    background-color: var(--ed-outline);
}

.ed-btn-atribuir {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 6px 12px;
    border-radius: 4px;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border: 1px solid var(--ed-outline-variant);
    cursor: pointer;
    transition: background-color 100ms ease-out, border-color 100ms ease-out,
        color 100ms ease-out;
}

.ed-btn-atribuir:hover {
    background-color: var(--ed-secondary);
    border-color: var(--ed-secondary);
    color: var(--ed-on-secondary);
}

.ed-btn-atribuir:focus-visible {
    outline: 2px solid var(--ed-secondary);
    outline-offset: 2px;
}
</style>
