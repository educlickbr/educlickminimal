<script setup lang="ts">
import type { UseDocentesCurriculosReturn } from "~/composables/docentes/useDocentesCurriculos";

const props = defineProps<{
    ctx: UseDocentesCurriculosReturn;
}>();

const FILTROS = [
    { key: "todas", label: "TODAS" },
    { key: "nao_vistas", label: "NÃO VISTAS" },
    { key: "vistas", label: "VISTAS" },
    { key: "consideradas", label: "CONSIDERADAS" },
];

function getStatusInfo(proposta: any): {
    label: string;
    variant: "success" | "warning" | "danger" | "neutral";
} {
    if (!proposta.visto) return { label: "Novo", variant: "warning" };
    if (proposta.considerado === true) {
        return { label: "Chamar", variant: "success" };
    }
    if (proposta.considerado === false) {
        return { label: "Dispensado", variant: "neutral" };
    }
    return { label: "Visto", variant: "neutral" };
}

function formatDate(d: string) {
    if (!d) return "—";
    return new Date(d).toLocaleDateString("pt-BR");
}

function mudarPagina(p: number) {
    props.ctx.irParaPagina(p);
    void props.ctx.fetchPropostas();
}
</script>

<template>
    <div class="flex flex-col gap-5 flex-1">
        <!-- Filter Bar -->
        <section
            aria-label="Filtros de currículos"
            class="ed-filter-box flex flex-col sm:flex-row sm:items-center justify-between gap-3 shrink-0"
        >
            <EdTabs
                :modelValue="ctx.filtro.value"
                :options="FILTROS"
                ariaLabel="Filtrar currículos"
                compact
                @update:modelValue="(k) => ctx.setFiltro(k)"
            />
            <span
                class="ed-label-sm uppercase tabular-nums px-1"
                style="color: var(--ed-on-surface-variant)"
            >
                {{ ctx.total.value }} CURRÍCULO(S)
            </span>
        </section>

        <!-- Loading -->
        <div
            v-if="ctx.loading.value"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando currículos...
            </span>
        </div>

        <!-- Empty -->
        <div
            v-else-if="ctx.propostas.value.length === 0"
            class="ed-empty-box"
        >
            <Icon
                name="ph:file-text-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhum currículo recebido</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Os currículos enviados pela página pública aparecerão aqui
            </p>
        </div>

        <!-- Cards -->
        <div v-else class="grid grid-cols-1 lg:grid-cols-2 gap-4">
            <article
                v-for="p in ctx.propostas.value"
                :key="p.id"
                class="ed-card"
            >
                <header
                    class="flex items-start justify-between gap-3 pb-3 border-b"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex flex-col gap-1.5 min-w-0 flex-1">
                        <div class="flex items-center gap-2 flex-wrap">
                            <h3 class="text-base font-semibold truncate">
                                {{ p.nome || "—" }}
                            </h3>
                            <EdStatusPill
                                :label="getStatusInfo(p).label"
                                :variant="getStatusInfo(p).variant"
                            />
                        </div>

                        <div
                            class="flex items-center gap-3 flex-wrap text-xs"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            <span class="inline-flex items-center gap-1 min-w-0 truncate">
                                <Icon
                                    name="ph:envelope-bold"
                                    class="w-3.5 h-3.5 shrink-0"
                                />
                                <span class="truncate">{{ p.email || "—" }}</span>
                            </span>
                            <span
                                v-if="p.telefone"
                                class="inline-flex items-center gap-1 tabular-nums"
                            >
                                <Icon
                                    name="ph:phone-bold"
                                    class="w-3.5 h-3.5 shrink-0"
                                />
                                <span>{{ p.telefone }}</span>
                            </span>
                        </div>
                    </div>

                    <div class="flex items-center gap-1 shrink-0 flex-wrap justify-end">
                        <a
                            v-if="p.id_curriculo"
                            :href="`/api/r2/sign?id=${p.id_curriculo}`"
                            target="_blank"
                            rel="noopener noreferrer"
                            class="ed-mini-btn"
                            title="Visualizar currículo"
                            aria-label="Visualizar currículo"
                        >
                            <Icon name="ph:file-text-bold" class="w-3.5 h-3.5" />
                        </a>

                        <button
                            v-if="!p.visto"
                            type="button"
                            class="ed-mini-btn"
                            title="Marcar como visto"
                            aria-label="Marcar como visto"
                            @click="ctx.marcarVisto(p.id)"
                        >
                            <Icon name="ph:eye-bold" class="w-3.5 h-3.5" />
                        </button>

                        <button
                            v-if="p.visto && p.considerado !== true"
                            type="button"
                            class="ed-mini-btn ed-mini-btn--success"
                            title="Chamar"
                            aria-label="Chamar candidato"
                            @click="ctx.considerar(p.id, true)"
                        >
                            <Icon name="ph:phone-call-bold" class="w-3.5 h-3.5" />
                        </button>

                        <button
                            v-if="p.visto && p.considerado !== false"
                            type="button"
                            class="ed-mini-btn"
                            title="Dispensar"
                            aria-label="Dispensar candidato"
                            @click="ctx.considerar(p.id, false)"
                        >
                            <Icon name="ph:x-bold" class="w-3.5 h-3.5" />
                        </button>

                        <button
                            type="button"
                            class="ed-mini-btn ed-mini-btn--danger"
                            title="Excluir"
                            aria-label="Excluir proposta"
                            @click="ctx.excluirProposta(p.id)"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </header>

                <p
                    v-if="p.minibio"
                    class="text-xs leading-relaxed line-clamp-2"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ p.minibio }}
                </p>

                <footer class="flex items-center justify-between gap-3 flex-wrap">
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Enviado: {{ formatDate(p.criado_em) }}
                    </span>
                    <span
                        v-if="p.edital_nome"
                        class="ed-label-sm uppercase truncate max-w-[260px]"
                        style="color: var(--ed-secondary)"
                    >
                        Edital: {{ p.edital_nome }}
                    </span>
                </footer>
            </article>
        </div>

        <!-- Paginação -->
        <EdPagination
            v-if="ctx.totalPaginas.value > 1 && !ctx.loading.value"
            :pagina="ctx.pagina.value"
            :totalPaginas="ctx.totalPaginas.value"
            @change="mudarPagina"
        />
    </div>
</template>

<style scoped>
.ed-filter-box {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    padding: 8px 12px;
}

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

.ed-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 18px 20px;
    display: flex;
    flex-direction: column;
    gap: 12px;
    transition: border-color 100ms ease-out;
}

.ed-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-mini-btn {
    width: 30px;
    height: 30px;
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

.ed-mini-btn:hover {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-mini-btn--success:hover {
    border-color: var(--ed-success);
    color: var(--ed-success);
    background-color: var(--ed-success-container);
}

.ed-mini-btn--danger:hover {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
}
</style>
