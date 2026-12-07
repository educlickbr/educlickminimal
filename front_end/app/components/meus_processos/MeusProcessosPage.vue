<script setup lang="ts">
import type { useMeusProcessos } from "~/composables/meus-processos/useMeusProcessos";
import type { useProcessosDetalhes } from "~/composables/processos/useProcessosDetalhes";

const props = defineProps<{
    ctx: ReturnType<typeof useMeusProcessos>;
    detalhesCtx: ReturnType<typeof useProcessosDetalhes>;
}>();

const ctx = props.ctx;
const detalhesCtx = props.detalhesCtx;

function verDetalhes(id: string) {
    void detalhesCtx.abrir(id);
}

function cardStatusClass(insc: any): string {
    if (insc?.ja_matriculado || insc?.status_candidatura === "aprovado") {
        return "ed-insc-card--approved";
    }
    if (insc?.status_candidatura === "reprovado") {
        return "ed-insc-card--rejected";
    }
    if (insc?.status_candidatura === "pendente") {
        return "ed-insc-card--pending";
    }
    return "";
}

function stageStatusClass(status: string | undefined): string {
    switch (status) {
        case "aprovado":
            return "ed-stage-pill--approved";
        case "reprovado":
            return "ed-stage-pill--rejected";
        case "pendente":
            return "ed-stage-pill--pending";
        default:
            return "ed-stage-pill--neutral";
    }
}

function statusLabel(status: string | undefined): string {
    switch (status) {
        case "aprovado":
            return "Aprovado";
        case "reprovado":
            return "Reprovado";
        case "pendente":
            return "Pendente";
        default:
            return "Em análise";
    }
}
</script>

<template>
    <div class="flex flex-col flex-1 min-h-0 min-w-0 gap-5">
        <!-- Barra superior (Primeira Natureza — sempre acessível) -->
        <header
            class="flex flex-wrap items-center justify-between gap-3 pb-4 border-b shrink-0"
            style="border-color: var(--ed-outline-variant)"
        >
            <div class="min-w-0">
                <h2
                    class="ed-font-headline text-xl sm:text-2xl tracking-tight"
                    style="color: var(--ed-on-surface)"
                >
                    Minhas Inscrições
                </h2>
                <p
                    class="ed-label-sm uppercase mt-1"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Acompanhe o status das suas inscrições em processos seletivos
                </p>
            </div>

            <NuxtLink
                to="/oferta"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm shrink-0 ed-focus-ring"
            >
                <Icon name="ph:compass-bold" class="w-4 h-4" />
                <span>Ver Cursos</span>
            </NuxtLink>
        </header>

        <!-- Loading -->
        <div
            v-if="ctx.isLoading.value"
            role="status"
            aria-label="Carregando inscrições"
            class="flex-1 min-h-0 flex flex-col items-center justify-center gap-3 py-16"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando inscrições...
            </span>
        </div>

        <!-- Estado vazio -->
        <div
            v-else-if="ctx.inscricoes.value.length === 0"
            class="flex-1 min-h-0 flex items-center justify-center py-6"
        >
            <div class="ed-empty-box max-w-md w-full">
                <Icon
                    name="ph:files-bold"
                    class="w-10 h-10 mb-3"
                    style="color: var(--ed-outline)"
                />
                <p
                    class="text-base font-semibold"
                    style="color: var(--ed-on-surface)"
                >
                    Nenhuma inscrição encontrada
                </p>
                <p
                    class="text-xs mt-1 max-w-sm leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Você ainda não se inscreveu em nenhum processo seletivo
                    nesta entidade.
                </p>
                <NuxtLink
                    to="/oferta"
                    class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2.5 mt-5 text-xs sm:text-sm ed-focus-ring"
                >
                    <Icon name="ph:compass-bold" class="w-4 h-4" />
                    <span>Ver cursos disponíveis</span>
                </NuxtLink>
            </div>
        </div>

        <!-- Lista de Inscrições + Paginação -->
        <template v-else>
            <section
                aria-label="Lista de inscrições"
                class="flex-1 min-h-0 lg:overflow-y-auto ed-scrollbar pr-0.5"
            >
                <div class="grid grid-cols-1 md:grid-cols-2 gap-4 min-w-0">
                    <article
                        v-for="insc in ctx.inscricoes.value"
                        :key="insc.id_inscricao"
                        class="ed-insc-card"
                        :class="cardStatusClass(insc)"
                        @click="verDetalhes(insc.id_inscricao)"
                    >
                        <span class="ed-insc-accent" aria-hidden="true" />

                        <div class="ed-insc-inner">
                            <!-- Cabeçalho: Avatar + Chips Editoriais -->
                            <div class="flex items-start gap-3 min-w-0">
                                <div class="ed-insc-avatar shrink-0">
                                    {{
                                        (
                                            insc.nome_curso ||
                                            insc.nome_processo ||
                                            "?"
                                        )
                                            .charAt(0)
                                            .toUpperCase()
                                    }}
                                </div>

                                <div
                                    class="flex flex-wrap items-center gap-1.5 min-w-0 flex-1"
                                >
                                    <span
                                        v-if="insc.nome_area"
                                        class="ed-chip ed-chip--accent ed-label-sm uppercase"
                                    >
                                        {{ insc.nome_area }}
                                    </span>
                                    <span
                                        v-if="insc.ano_semestre"
                                        class="ed-chip ed-chip--neutral ed-label-sm uppercase tabular-nums"
                                    >
                                        {{
                                            ctx.formatarAnoSemestre(
                                                insc.ano_semestre,
                                            )
                                        }}
                                    </span>
                                    <span
                                        v-if="insc.turno"
                                        class="ed-chip ed-chip--turno ed-label-sm uppercase"
                                    >
                                        {{ insc.turno }}
                                    </span>
                                </div>
                            </div>

                            <!-- Curso / Processo + Data -->
                            <div class="min-w-0">
                                <h3 class="ed-insc-name">
                                    {{
                                        insc.nome_curso ||
                                        insc.nome_processo ||
                                        "—"
                                    }}
                                </h3>
                                <p class="ed-insc-date tabular-nums">
                                    Inscrito em
                                    {{ ctx.formatarData(insc.data_inscricao) }}
                                </p>
                            </div>

                            <!-- Etapas de Status -->
                            <div class="flex flex-wrap items-center gap-2">
                                <span
                                    class="ed-stage-pill ed-label-sm uppercase"
                                    :class="stageStatusClass(insc.status_dados)"
                                    :title="`Dados: ${statusLabel(insc.status_dados)}`"
                                >
                                    <span
                                        class="ed-stage-dot"
                                        aria-hidden="true"
                                    />
                                    <span>Dados</span>
                                </span>

                                <span
                                    class="ed-stage-pill ed-label-sm uppercase"
                                    :class="
                                        stageStatusClass(
                                            insc.status_documentacao,
                                        )
                                    "
                                    :title="`Docs: ${statusLabel(insc.status_documentacao)}`"
                                >
                                    <span
                                        class="ed-stage-dot"
                                        aria-hidden="true"
                                    />
                                    <span>Docs</span>
                                </span>

                                <span
                                    class="ed-stage-pill ed-label-sm uppercase"
                                    :class="
                                        stageStatusClass(
                                            insc.status_candidatura,
                                        )
                                    "
                                    :title="`Candidatura: ${statusLabel(insc.status_candidatura)}`"
                                >
                                    <span
                                        class="ed-stage-dot"
                                        aria-hidden="true"
                                    />
                                    <span>Candidatura</span>
                                </span>
                            </div>

                            <!-- Ações -->
                            <div class="ed-insc-footer" @click.stop>
                                <button
                                    type="button"
                                    class="ed-btn-secondary ed-card-btn inline-flex items-center gap-1.5 px-3.5 py-1.5 ed-focus-ring"
                                    @click="verDetalhes(insc.id_inscricao)"
                                >
                                    <Icon
                                        name="ph:info-bold"
                                        class="w-3.5 h-3.5"
                                    />
                                    <span>Detalhes</span>
                                </button>

                                <EdStatusPill
                                    v-if="insc.ja_matriculado"
                                    label="Matriculado"
                                    variant="success"
                                />
                                <button
                                    v-else-if="
                                        insc.status_candidatura === 'aprovado'
                                    "
                                    type="button"
                                    class="ed-btn-primary ed-card-btn inline-flex items-center gap-1.5 px-4 py-1.5 ed-focus-ring"
                                    @click="ctx.irParaMatricula(insc)"
                                >
                                    <span>Matricular</span>
                                    <Icon
                                        name="ph:arrow-right-bold"
                                        class="w-3.5 h-3.5"
                                    />
                                </button>
                                <button
                                    v-else
                                    type="button"
                                    class="ed-btn-primary ed-card-btn inline-flex items-center gap-1.5 px-4 py-1.5"
                                    disabled
                                    title="Aguardando aprovação"
                                >
                                    <span>Matricular</span>
                                </button>
                            </div>
                        </div>
                    </article>
                </div>
            </section>

            <!-- Paginação ancorada no rodapé -->
            <EdPagination
                v-if="ctx.totalPaginas.value > 1"
                :pagina="ctx.pagina.value"
                :totalPaginas="ctx.totalPaginas.value"
                ariaLabel="Paginação de inscrições"
                @change="ctx.irParaPagina"
            />
        </template>

        <!-- Modal Detalhes (herda tokens --ed-* dentro do base-02) -->
        <ProcessosModalDetalhes :ctx="detalhesCtx" />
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

/* ── Cartão Editorial ──────────────────────────────────── */
.ed-insc-card {
    position: relative;
    display: flex;
    flex-direction: column;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    overflow: hidden;
    cursor: pointer;
    transition:
        border-color 140ms ease-out,
        background-color 140ms ease-out;
}

.ed-insc-card:hover {
    border-color: var(--ed-secondary);
    background-color: var(--ed-surface-low);
}

.ed-insc-accent {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-outline-variant);
    transition: background-color 140ms ease-out;
}

.ed-insc-card--approved .ed-insc-accent {
    background-color: var(--ed-success);
}

.ed-insc-card--pending .ed-insc-accent {
    background-color: var(--ed-warning);
}

.ed-insc-card--rejected .ed-insc-accent {
    background-color: var(--ed-error);
}

.ed-insc-card:hover .ed-insc-accent {
    background-color: var(--ed-secondary);
}

.ed-insc-inner {
    flex: 1;
    padding: 18px 18px 16px 22px;
    display: flex;
    flex-direction: column;
    gap: 12px;
}

.ed-insc-avatar {
    width: 36px;
    height: 36px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-secondary);
    font-family: var(--ed-font-display);
    font-size: 16px;
    font-weight: 700;
    display: flex;
    align-items: center;
    justify-content: center;
}

/* ── Chips Editoriais ──────────────────────────────────── */
.ed-chip {
    display: inline-flex;
    align-items: center;
    padding: 3px 8px;
    border-radius: 2px;
    white-space: nowrap;
}

.ed-chip--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-chip--neutral {
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-chip--turno {
    background-color: var(--ed-surface-container);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface);
}

/* ── Conteúdo ──────────────────────────────────────────── */
.ed-insc-name {
    font-family: var(--ed-font-body);
    font-size: 16px;
    line-height: 22px;
    letter-spacing: -0.01em;
    font-weight: 600;
    color: var(--ed-on-surface);
}

.ed-insc-date {
    font-family: var(--ed-font-body);
    font-size: 12px;
    line-height: 18px;
    color: var(--ed-on-surface-variant);
    margin-top: 2px;
}

/* ── Etapas de Status ──────────────────────────────────── */
.ed-stage-pill {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 3px 8px;
    border-radius: 2px;
    border: 1px solid transparent;
    white-space: nowrap;
}

.ed-stage-dot {
    width: 6px;
    height: 6px;
    border-radius: 9999px;
    flex-shrink: 0;
}

.ed-stage-pill--approved {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
    border-color: color-mix(in srgb, var(--ed-success) 25%, transparent);
}
.ed-stage-pill--approved .ed-stage-dot {
    background-color: var(--ed-success);
}

.ed-stage-pill--pending {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border-color: color-mix(in srgb, var(--ed-warning) 25%, transparent);
}
.ed-stage-pill--pending .ed-stage-dot {
    background-color: var(--ed-warning);
}

.ed-stage-pill--rejected {
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    border-color: color-mix(in srgb, var(--ed-error) 25%, transparent);
}
.ed-stage-pill--rejected .ed-stage-dot {
    background-color: var(--ed-error);
}

.ed-stage-pill--neutral {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
    border-color: var(--ed-outline-variant);
}
.ed-stage-pill--neutral .ed-stage-dot {
    background-color: var(--ed-outline);
}

/* ── Rodapé de Ações ───────────────────────────────────── */
.ed-insc-footer {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    justify-content: flex-end;
    gap: 8px;
    padding-top: 12px;
    margin-top: auto;
    border-top: 1px solid var(--ed-outline-variant);
}

.ed-card-btn {
    font-size: 12px;
    line-height: 16px;
}
</style>
