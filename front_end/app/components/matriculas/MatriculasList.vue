<script setup lang="ts">
import { computed, ref } from "vue";
import type { useMatriculas } from "~/composables/matriculas/useMatriculas";

const props = defineProps<{
    ctx: ReturnType<typeof useMatriculas>;
    semestreReferencia?: string | null;
}>();

const emit = defineEmits<{
    (e: "verDetalhes", idMatricula: string): void;
    (e: "inativar", idMatricula: string, dados: any): void;
}>();

const ctx = props.ctx;
const inscricoesVisiveis = ctx.matriculasVisiveis;
const filtrosAbertosMobile = ref(false);

const filtrosAtivosCount = computed(() => {
    let count = 0;
    if (ctx.filtroAnoSemestre.value) count += 1;
    if (ctx.filtroPrograma.value) count += 1;
    if (ctx.filtroTurma.value) count += 1;
    if (ctx.filtroStatus.value) count += 1;
    return count;
});

const opcoesSemestreDropdown = computed(() => [
    { value: "", label: "TODOS OS SEMESTRES" },
    ...ctx.opcoesAnoSemestre.value.map((as: string) => ({
        value: as,
        label: as,
    })),
]);

const opcoesProgramaDropdown = computed(() => [
    { value: "", label: "TODOS OS PROGRAMAS" },
    ...ctx.opcoesProgramas.value.map((programa: any) => ({
        value: programa.id,
        label: programa.nome,
    })),
]);

const opcoesTurmaDropdown = computed(() => [
    { value: "", label: "TODOS OS CICLOS" },
    ...ctx.opcoesTurmas.value.map((t: any) => ({
        value: t.id,
        label: t.ano_semestre ? `${t.nome} (${t.ano_semestre})` : t.nome,
    })),
]);

const opcoesStatusDropdown = [
    { value: "", label: "TODOS OS STATUS" },
    { value: "ativa", label: "ATIVA" },
    { value: "inativa", label: "INATIVA" },
    { value: "cancelada", label: "CANCELADA" },
];

function badgeAreaVariant(nomeArea: string | undefined) {
    if (!nomeArea) return "ed-badge--neutral";
    const norm = nomeArea.toLowerCase();
    if (norm.includes("saúde") || norm.includes("saude")) {
        return "ed-badge--neutral";
    }
    return "ed-badge--accent";
}

function statusVariant(
    status: string | undefined,
): "success" | "warning" | "danger" | "neutral" {
    switch (status) {
        case "ativa":
            return "success";
        case "inativa":
            return "neutral";
        case "cancelada":
            return "danger";
        default:
            return "warning";
    }
}
</script>

<template>
    <!-- Structured Filter Matrix -->
    <section
        aria-label="Filtros de matrículas"
        class="flex flex-col gap-2 shrink-0"
    >
        <div class="ed-filter-box">
            <!-- Mobile: Busca + Toggle FILTROS na primeira linha -->
            <div class="ed-search-bar-mobile md:hidden">
                <label class="relative flex items-center flex-1 min-w-0">
                    <Icon
                        name="ph:magnifying-glass-bold"
                        class="ed-search-icon w-4 h-4"
                    />
                    <input
                        v-model="ctx.filtroBusca.value"
                        type="search"
                        placeholder="Buscar por nome ou email..."
                        aria-label="Buscar por nome ou email"
                        class="ed-search-input"
                    />
                </label>

                <button
                    type="button"
                    class="ed-filter-toggle ed-label-sm uppercase"
                    :class="{
                        'ed-filter-toggle--active': filtrosAbertosMobile,
                    }"
                    :aria-expanded="filtrosAbertosMobile"
                    @click="filtrosAbertosMobile = !filtrosAbertosMobile"
                >
                    <Icon
                        name="ph:sliders-horizontal-bold"
                        class="w-3.5 h-3.5"
                    />
                    <span>FILTROS</span>
                    <span
                        v-if="filtrosAtivosCount > 0"
                        class="ed-filter-badge tabular-nums"
                    >
                        {{ filtrosAtivosCount }}
                    </span>
                </button>
            </div>

            <!-- Filtros independentes; o semestre restringe as opções de programa e ciclo. -->
            <div
                class="ed-filter-grid"
                :class="filtrosAbertosMobile ? 'grid' : 'hidden md:grid'"
            >
                <!-- Semestre -->
                <div class="ed-select-cell">
                    <EdDropdown
                        v-model="ctx.filtroAnoSemestre.value"
                        :options="opcoesSemestreDropdown"
                        aria-label="Filtrar por semestre"
                        variant="inline"
                    />
                </div>

                <!-- Programa -->
                <div class="ed-select-cell">
                    <EdDropdown
                        v-model="ctx.filtroPrograma.value"
                        :options="opcoesProgramaDropdown"
                        aria-label="Filtrar por programa"
                        variant="inline"
                    />
                </div>

                <!-- Ciclo -->
                <div class="ed-select-cell">
                    <EdDropdown
                        v-model="ctx.filtroTurma.value"
                        :options="opcoesTurmaDropdown"
                        aria-label="Filtrar por ciclo"
                        variant="inline"
                    />
                </div>

                <!-- Status -->
                <div class="ed-select-cell">
                    <EdDropdown
                        v-model="ctx.filtroStatus.value"
                        :options="opcoesStatusDropdown"
                        aria-label="Filtrar por status"
                        variant="inline"
                    />
                </div>
            </div>

            <!-- Desktop: Linha de busca abaixo dos 3 dropdowns -->
            <div class="ed-search-row hidden md:block">
                <label class="relative flex items-center w-full">
                    <Icon
                        name="ph:magnifying-glass-bold"
                        class="ed-search-icon w-4 h-4"
                    />
                    <input
                        v-model="ctx.filtroBusca.value"
                        type="search"
                        placeholder="Buscar por nome ou email..."
                        aria-label="Buscar por nome ou email"
                        class="ed-search-input"
                    />
                </label>
            </div>
        </div>

        <!-- Resumo compacto no mobile (quando a sidebar está recolhida) -->
        <div
            class="flex lg:hidden items-center justify-between gap-2 px-1"
        >
            <span class="ed-label-sm uppercase tabular-nums">
                {{ ctx.total.value }} MATRÍCULA(S)
            </span>
            <span
                v-if="semestreReferencia"
                class="ed-label-sm uppercase tabular-nums"
                style="color: var(--ed-on-surface-variant)"
            >
                {{ semestreReferencia }}
            </span>
        </div>
    </section>

    <!-- Lista de Matrículas (área interna rolável) -->
    <section
        aria-label="Lista de matrículas"
        class="flex-1 min-h-0 lg:overflow-y-auto ed-scrollbar flex flex-col gap-4 pr-0.5"
    >
        <!-- Skeleton -->
        <template v-if="ctx.loading.value">
            <div
                v-for="i in 5"
                :key="i"
                class="ed-card p-6 flex flex-col gap-4"
            >
                <div class="flex items-center justify-between gap-4 pb-4 border-b" style="border-color: var(--ed-outline-variant)">
                    <div class="flex items-center gap-4">
                        <div class="ed-skeleton w-14 h-16 rounded" />
                        <div class="flex flex-col gap-2">
                            <div class="ed-skeleton h-4 w-40" />
                            <div class="ed-skeleton h-3 w-52" />
                        </div>
                    </div>
                    <div class="flex gap-2">
                        <div class="ed-skeleton h-6 w-24" />
                        <div class="ed-skeleton h-6 w-32" />
                    </div>
                </div>
                <div class="flex items-center justify-between">
                    <div class="ed-skeleton h-4 w-48" />
                    <div class="ed-skeleton h-4 w-36" />
                </div>
            </div>
        </template>

        <!-- Empty state -->
        <div
            v-else-if="inscricoesVisiveis.length === 0"
            class="ed-empty-state"
        >
            <Icon
                name="ph:magnifying-glass-bold"
                class="w-8 h-8 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhuma matrícula encontrada</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Tente ajustar os filtros ou selecionar outra área
            </p>
        </div>

        <!-- Cards -->
        <template v-else>
            <article
                v-for="mat in inscricoesVisiveis"
                :key="mat.id"
                class="ed-card p-5 sm:p-6 flex flex-col gap-4 cursor-pointer"
                @click="emit('verDetalhes', mat.id)"
            >
                <!-- Header do card -->
                <header
                    class="flex flex-col sm:flex-row sm:items-center justify-between gap-4 pb-4 border-b"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex items-center gap-4 min-w-0">
                        <div class="ed-avatar">
                            <img
                                v-if="ctx.fotos.value[mat.id]"
                                :src="ctx.fotos.value[mat.id]"
                                :alt="`Foto de ${mat.nome_completo || 'aluno'}`"
                                class="w-full h-full object-cover"
                            />
                            <span v-else>{{
                                ctx.getInitial(mat.nome_completo)
                            }}</span>
                        </div>

                        <div class="flex flex-col min-w-0">
                            <h2 class="ed-card-name truncate">
                                {{ mat.nome_completo || "—" }}
                            </h2>
                            <p class="ed-card-email truncate">
                                {{ mat.email || "—" }}
                            </p>
                        </div>
                    </div>

                    <div class="flex flex-wrap items-center gap-2 shrink-0">
                        <span
                            v-if="mat.nome_area"
                            class="ed-badge ed-label-sm uppercase"
                            :class="badgeAreaVariant(mat.nome_area)"
                        >
                            {{ mat.nome_area }}
                        </span>
                        <span
                            v-if="mat.turma?.nome_turma"
                            class="ed-badge ed-badge--warning ed-label-sm uppercase"
                        >
                            {{ mat.turma.nome_turma }}
                        </span>

                        <!-- Ações diretas -->
                        <div class="ed-card-actions" @click.stop>
                            <button
                                type="button"
                                class="ed-act-btn"
                                title="Detalhes"
                                aria-label="Detalhes"
                                @click="emit('verDetalhes', mat.id)"
                            >
                                <Icon name="ph:info-bold" class="w-3.5 h-3.5" />
                            </button>
                            <button
                                type="button"
                                class="ed-act-btn ed-act-btn--danger"
                                title="Inativar"
                                aria-label="Inativar"
                                :disabled="
                                    mat.status === 'inativa' ||
                                    mat.status === 'cancelada'
                                "
                                @click="emit('inativar', mat.id, mat)"
                            >
                                <Icon
                                    name="ph:prohibit-bold"
                                    class="w-3.5 h-3.5"
                                />
                            </button>
                        </div>
                    </div>
                </header>

                <!-- Rodapé do card -->
                <div
                    class="flex flex-col sm:flex-row sm:items-center justify-between gap-3"
                >
                    <div class="flex flex-wrap items-center gap-3 min-w-0">
                        <span class="ed-program-name ed-label-md uppercase">
                            {{ mat.programa_descricao || "—" }}
                        </span>
                        <EdStatusPill
                            :label="ctx.statusConfig(mat.status).label"
                            :variant="statusVariant(mat.status)"
                        />
                    </div>

                    <div class="flex items-center gap-2 shrink-0">
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            MATRÍCULA EM
                        </span>
                        <time
                            :datetime="mat.criado_em"
                            class="ed-label-sm tabular-nums"
                            style="color: var(--ed-on-surface)"
                        >
                            {{ ctx.formatDateTime(mat.criado_em) }}
                        </time>
                    </div>
                </div>
            </article>
        </template>
    </section>

    <!-- Paginação (ancorada no bottom) -->
    <EdPagination
        v-if="ctx.total.value > 0 && !ctx.loading.value"
        :pagina="ctx.pagina.value"
        :totalPaginas="ctx.totalPaginas.value"
        @change="ctx.irParaPagina"
    />
</template>

<style scoped>
/* ── Filter Matrix ─────────────────────────────────────── */
.ed-filter-box {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: visible;
    position: relative;
    z-index: 10;
}

.ed-filter-grid {
    border-top: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    width: 100%;
    grid-template-columns: 1fr;
}

@media (min-width: 768px) {
    .ed-filter-grid {
        border-top: none;
        border-bottom: 1px solid var(--ed-outline-variant);
        background-color: transparent;
        width: 100%;
        max-width: 100%;
        grid-template-columns: repeat(2, minmax(180px, 1fr));
    }
}

@media (min-width: 1280px) {
    .ed-filter-grid {
        /* Semestre e status são compactos; programa e ciclo recebem o espaço. */
        grid-template-columns:
            minmax(128px, 0.75fr)
            minmax(220px, 1.35fr)
            minmax(220px, 1.35fr)
            minmax(145px, 0.85fr);
    }
}

.ed-search-bar-mobile {
    display: flex;
    align-items: stretch;
    padding: 2px 0;
}

.ed-filter-toggle {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 8px 12px;
    border: none;
    border-left: 1px solid var(--ed-outline-variant);
    background-color: transparent;
    color: var(--ed-on-surface);
    cursor: pointer;
    flex-shrink: 0;
    transition: background-color 100ms ease-out, color 100ms ease-out;
}

.ed-filter-toggle:hover {
    background-color: var(--ed-surface-low);
}

.ed-filter-toggle--active {
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ed-filter-toggle--active:hover {
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ed-filter-badge {
    min-width: 16px;
    height: 16px;
    padding: 0 4px;
    border-radius: 2px;
    background-color: var(--ed-secondary);
    color: var(--ed-on-secondary);
    font-size: 10px;
    line-height: 16px;
    text-align: center;
}

.ed-select-cell {
    position: relative;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-select-cell:last-child {
    border-bottom: none;
}

@media (min-width: 768px) {
    .ed-select-cell {
        border-bottom: none;
        border-right: 1px solid var(--ed-outline-variant);
    }
    .ed-select-cell:last-child {
        border-right: none;
    }
}

.ed-select {
    width: 100%;
    padding: 10px 36px 10px 16px;
    border: none !important;
    border-radius: 0 !important;
    background-color: transparent !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-mono);
    font-size: 12px;
    line-height: 16px;
    letter-spacing: 0.05em;
    font-weight: 500;
    text-transform: uppercase;
    appearance: none;
    cursor: pointer;
    box-shadow: none !important;
}

.ed-select:hover {
    background-color: var(--ed-surface-low) !important;
}

.ed-select:focus {
    outline: none !important;
    background-color: var(--ed-surface-low) !important;
    box-shadow: inset 0 0 0 2px var(--ed-secondary) !important;
}

.ed-select-caret {
    position: absolute;
    right: 12px;
    top: 50%;
    transform: translateY(-50%);
    color: var(--ed-on-surface-variant);
    pointer-events: none;
}

.ed-search-row {
    padding: 6px 8px;
    max-width: 720px;
}

.ed-search-icon {
    position: absolute;
    left: 10px;
    color: var(--ed-on-surface-variant);
    pointer-events: none;
}

.ed-search-input {
    width: 100%;
    padding: 6px 10px 6px 36px;
    border: none !important;
    background-color: transparent !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-body);
    font-size: 14px;
    line-height: 20px;
    box-shadow: none !important;
}

@media (max-width: 767px) {
    .ed-filter-grid {
        width: 100%;
        grid-template-columns: minmax(0, 1fr);
    }

    .ed-search-row {
        max-width: none;
    }
}

.ed-search-input::placeholder {
    color: var(--ed-outline) !important;
}

.ed-search-input:focus {
    outline: none !important;
    box-shadow: none !important;
}

/* ── Enrollment Cards ──────────────────────────────────── */
.ed-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-avatar {
    width: 56px;
    height: 64px;
    border-radius: 2px;
    overflow: hidden;
    flex-shrink: 0;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
    font-family: var(--ed-font-display);
    font-weight: 700;
    font-size: 16px;
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-card-name {
    font-family: var(--ed-font-body);
    font-size: 18px;
    line-height: 24px;
    letter-spacing: -0.01em;
    font-weight: 600;
    color: var(--ed-on-surface);
}

.ed-card-email {
    font-family: var(--ed-font-body);
    font-size: 12px;
    line-height: 18px;
    color: var(--ed-on-surface-variant);
}

.ed-badge {
    padding: 4px 8px;
    border-radius: 2px;
    white-space: nowrap;
}

.ed-badge--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-badge--neutral {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface);
}

.ed-badge--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.ed-card-actions {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    margin-left: 4px;
}

.ed-act-btn {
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
    transition: border-color 100ms ease-out, color 100ms ease-out,
        background-color 100ms ease-out;
}

.ed-act-btn:hover:not(:disabled) {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-act-btn--danger:hover:not(:disabled) {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
}

.ed-act-btn:disabled {
    opacity: 0.3;
    cursor: not-allowed;
}

.ed-program-name {
    color: var(--ed-secondary);
}

.ed-status-pill {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 4px 8px;
    border-radius: 2px;
}

.ed-status-dot {
    width: 6px;
    height: 6px;
    border-radius: 9999px;
    flex-shrink: 0;
}

.ed-status--ativa {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}
.ed-status--ativa .ed-status-dot {
    background-color: var(--ed-success);
}

.ed-status--pendente {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}
.ed-status--pendente .ed-status-dot {
    background-color: var(--ed-warning);
}

.ed-status--inativa {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
}
.ed-status--inativa .ed-status-dot {
    background-color: var(--ed-outline);
}

.ed-status--cancelada {
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}
.ed-status--cancelada .ed-status-dot {
    background-color: var(--ed-error);
}

/* ── Empty State ───────────────────────────────────────── */
.ed-empty-state {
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

/* ── Pagination ────────────────────────────────────────── */
.ed-pagination {
    border-color: var(--ed-outline-variant);
}

.ed-pag-nav {
    padding: 8px 14px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 2px;
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-pag-nav:hover:not(:disabled) {
    border-color: var(--ed-on-surface);
}

.ed-pag-nav:disabled {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
    opacity: 0.65;
    cursor: not-allowed;
}

.ed-pag-num {
    width: 36px;
    height: 36px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 2px;
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-pag-num:hover:not(.ed-pag-num--active) {
    border-color: var(--ed-on-surface);
}

.ed-pag-num--active {
    border-color: var(--ed-primary);
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ed-skeleton {
    border-radius: 2px;
    background-color: var(--ed-surface-container);
    animation: edPulse 1.4s ease-in-out infinite;
}

@keyframes edPulse {
    0%,
    100% {
        opacity: 0.45;
    }
    50% {
        opacity: 0.9;
    }
}
</style>
