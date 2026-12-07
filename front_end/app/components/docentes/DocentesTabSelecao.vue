<script setup lang="ts">
import { computed } from "vue";
import type { UseDocentesSelecaoReturn } from "~/composables/docentes/useDocentesSelecao";

const props = defineProps<{
    ctx: UseDocentesSelecaoReturn;
}>();

const emit = defineEmits<{
    (e: "avaliar", inscricao: any): void;
}>();

const STATUS_MAP: Record<
    string,
    { label: string; variant: "success" | "warning" | "danger" | "neutral" }
> = {
    aguardando: { label: "Aguardando", variant: "warning" },
    aprovado: { label: "Aprovado", variant: "success" },
    recusado: { label: "Recusado", variant: "danger" },
    suplente: { label: "Suplente", variant: "neutral" },
};

const opcoesEditais = computed(() =>
    props.ctx.editaisDisponiveis.value.map((e: any) => ({
        value: String(e.id),
        label: String(e.nome || "—").toUpperCase(),
    })),
);

function getStatusInfo(status: string): {
    label: string;
    variant: "success" | "warning" | "danger" | "neutral";
} {
    return STATUS_MAP[status] ?? { label: "Aguardando", variant: "warning" };
}

function formatDate(d: string) {
    if (!d) return "—";
    return new Date(d).toLocaleDateString("pt-BR");
}

function mudarPagina(p: number) {
    props.ctx.irParaPagina(p);
    void props.ctx.fetchInscricoes();
}
</script>

<template>
    <div class="flex flex-col gap-5 flex-1">
        <!-- Filter Matrix -->
        <section
            aria-label="Filtros de seleção"
            class="ed-filter-box shrink-0"
        >
            <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
                <div class="ed-select-cell flex-1 sm:max-w-sm">
                    <EdDropdown
                        :modelValue="ctx.editalSelecionado.value"
                        :options="opcoesEditais"
                        placeholder="SELECIONE UM EDITAL"
                        ariaLabel="Filtrar por edital"
                        variant="inline"
                        @update:modelValue="(v) => ctx.selecionarEdital(v)"
                    />
                </div>

                <div class="px-3.5 py-2 sm:py-0 flex items-center justify-end">
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ ctx.total.value }} CANDIDATO(S)
                    </span>
                </div>
            </div>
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
                Carregando inscrições...
            </span>
        </div>

        <!-- Nenhum edital selecionado -->
        <div v-else-if="!ctx.editalSelecionado.value" class="ed-empty-box">
            <Icon
                name="ph:funnel-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Selecione um edital</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Escolha um edital no filtro acima para ver os candidatos
            </p>
        </div>

        <!-- Empty -->
        <div
            v-else-if="ctx.inscricoes.value.length === 0"
            class="ed-empty-box"
        >
            <Icon
                name="ph:users-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhuma inscrição</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Nenhum candidato se inscreveu neste edital ainda
            </p>
        </div>

        <!-- Cards -->
        <div v-else class="grid grid-cols-1 lg:grid-cols-2 gap-4">
            <article
                v-for="insc in ctx.inscricoes.value"
                :key="insc.id"
                class="ed-card"
            >
                <div class="flex items-start justify-between gap-4">
                    <div class="flex items-center gap-3.5 min-w-0 flex-1">
                        <div class="ed-avatar">
                            {{ (insc.nome_completo || "?")[0].toUpperCase() }}
                        </div>
                        <div class="flex flex-col gap-0.5 min-w-0 flex-1">
                            <h3 class="text-base font-semibold truncate">
                                {{ insc.nome_completo || "—" }}
                            </h3>
                            <p
                                class="text-xs truncate"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ insc.email || "—" }}
                            </p>
                        </div>
                    </div>

                    <button
                        type="button"
                        class="ed-btn-secondary px-3 py-1.5 ed-label-sm uppercase shrink-0"
                        @click="emit('avaliar', insc)"
                    >
                        Avaliar
                    </button>
                </div>

                <footer
                    class="flex items-center justify-between gap-3 pt-3 border-t flex-wrap"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <EdStatusPill
                        :label="getStatusInfo(insc.status).label"
                        :variant="getStatusInfo(insc.status).variant"
                    />
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Inscrito em {{ formatDate(insc.criado_em) }}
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
    overflow: visible;
    position: relative;
    z-index: 10;
}

.ed-select-cell {
    border-bottom: 1px solid var(--ed-outline-variant);
}

@media (min-width: 640px) {
    .ed-select-cell {
        border-bottom: none;
        border-right: 1px solid var(--ed-outline-variant);
    }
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

.ed-avatar {
    width: 40px;
    height: 40px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    font-family: var(--ed-font-display);
    font-weight: 700;
    font-size: 15px;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}
</style>
