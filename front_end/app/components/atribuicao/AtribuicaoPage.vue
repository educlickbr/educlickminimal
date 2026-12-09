<script setup lang="ts">
import { computed, onBeforeUnmount, ref, watch } from "vue";
import type { UseAtribuicaoReturn } from "~/composables/atribuicao/useAtribuicao";
import AtribuicaoCicloCard from "~/components/atribuicao/AtribuicaoCicloCard.vue";
import ModalAtribuirDocente from "~/components/atribuicao/ModalAtribuirDocente.vue";

const props = defineProps<{
    ctx: UseAtribuicaoReturn;
}>();

const emit = defineEmits<{
    (e: "changed"): void;
}>();

// ── Filtros (proxies para EdDropdown) ─────────────────
const opcoesAnoSemestre = computed(() => [
    { value: "", label: "Todos" },
    ...props.ctx.anoSemestres.value.map((a) => ({
        value: String(a.id),
        label: String(a.nome),
    })),
]);

const opcoesProgramas = computed(() =>
    props.ctx.programas.value.map((p: any) => ({
        value: String(p.id),
        label: String(p.descricao || "—"),
    })),
);

const anoSemestreProxy = computed({
    get: () => props.ctx.anoSemestreSelecionado.value || "",
    set: (val: string) => {
        props.ctx.anoSemestreSelecionado.value = val;
        void props.ctx.fetchDadosIniciais();
    },
});

const programaProxy = computed({
    get: () => props.ctx.programaSelecionado.value || "",
    set: (val: string) => {
        props.ctx.programaSelecionado.value = val || null;
    },
});

// Mantém somente um ciclo aberto por vez. Assim os cabeçalhos dos demais
// ciclos continuam visíveis e a rolagem fica restrita ao conteúdo aberto.
const cicloExpandidoId = ref<string | null>(null);

watch(
    () => props.ctx.ciclos.value,
    (ciclos) => {
        const cicloAtualContinuaVisivel = ciclos.some(
            (ciclo: any) => ciclo.id_ciclo === cicloExpandidoId.value,
        );

        if (!cicloAtualContinuaVisivel) {
            cicloExpandidoId.value = ciclos[0]?.id_ciclo || null;
        }
    },
    { immediate: true },
);

function alternarCiclo(idCiclo: string) {
    cicloExpandidoId.value =
        cicloExpandidoId.value === idCiclo ? null : idCiclo;
}

// ── Modal de atribuição ───────────────────────────────
const showModal = ref(false);
const modalCicloId = ref("");
const modalIdModuloComponente = ref("");
const modalIdComponente = ref<string | null>(null);
const modalComponenteNome = ref("");
const modalDocentes = ref<any[]>([]);
const modalDocentesAtuais = ref<any[]>([]);
const modalJaTemTitular = ref(false);

function abrirModal(ciclo: any, comp: any) {
    modalCicloId.value = ciclo.id_ciclo;
    modalIdModuloComponente.value = comp.id_modulo_componente;
    modalIdComponente.value = comp.id_componente || null;
    modalComponenteNome.value = comp.componente_nome;
    modalDocentes.value = props.ctx.getDocentesElegiveis(
        comp.id_componente || null,
    );
    modalDocentesAtuais.value = comp.docentes || [];
    modalJaTemTitular.value = (comp.docentes || []).some(
        (d: any) => d.tipo === "titular",
    );
    showModal.value = true;
}

async function salvarModal(idDocente: string, tipo: string) {
    const ok = await props.ctx.atribuirDocente(
        modalCicloId.value,
        modalIdModuloComponente.value,
        idDocente,
        tipo,
    );
    if (ok) {
        showModal.value = false;
        showToast("Atribuição salva!", "success");
        emit("changed");
    } else {
        showToast("Erro ao salvar atribuição", "error");
    }
}

async function remover(idAtribuicao: string) {
    const ok = await props.ctx.removerAtribuicao(idAtribuicao);
    if (ok) {
        showToast("Atribuição removida", "success");
        emit("changed");
    } else {
        showToast("Erro ao remover atribuição", "error");
    }
}

// ── Toast ─────────────────────────────────────────────
const toastMsg = ref("");
const toastType = ref<"success" | "error">("success");
const toastVisible = ref(false);
let toastTimer: ReturnType<typeof setTimeout> | null = null;

function showToast(msg: string, type: "success" | "error") {
    toastMsg.value = msg;
    toastType.value = type;
    toastVisible.value = true;
    if (toastTimer) clearTimeout(toastTimer);
    toastTimer = setTimeout(() => {
        toastVisible.value = false;
    }, 3000);
}

onBeforeUnmount(() => {
    if (toastTimer) clearTimeout(toastTimer);
});
</script>

<template>
    <div class="w-full flex-1 min-h-0 flex flex-col gap-4 sm:gap-5">
        <!-- ── Barra de Filtros Editorial ───────────────── -->
        <section aria-label="Filtros de atribuição" class="shrink-0">
            <div class="ed-filter-box">
                <div class="ed-filter-grid">
                    <!-- Ano/Semestre -->
                    <div class="ed-filter-cell">
                        <span class="ed-filter-label ed-label-sm">
                            Ano/Semestre
                        </span>
                        <EdDropdown
                            v-model="anoSemestreProxy"
                            :options="opcoesAnoSemestre"
                            placeholder="Todos"
                            ariaLabel="Ano/Semestre"
                            variant="inline"
                        />
                    </div>

                    <!-- Programa / Oferta -->
                    <div class="ed-filter-cell ed-filter-cell--grow">
                        <span class="ed-filter-label ed-label-sm">
                            Programa / Oferta
                        </span>
                        <EdDropdown
                            v-model="programaProxy"
                            :options="opcoesProgramas"
                            placeholder="— Selecione um Programa —"
                            ariaLabel="Programa / Oferta"
                            variant="inline"
                            :disabled="ctx.programas.value.length === 0"
                        />
                    </div>

                    <!-- Contador -->
                    <div class="ed-filter-counter">
                        <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                            {{ ctx.totalAtribuicoes.value }} atribuição{{
                                ctx.totalAtribuicoes.value !== 1 ? "ões" : ""
                            }}
                        </span>
                    </div>
                </div>
            </div>
        </section>

        <!-- Loading inicial -->
        <div
            v-if="ctx.loading.value"
            class="flex-1 flex flex-col items-center justify-center gap-3 py-16"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando programas...
            </span>
        </div>

        <!-- Sem programa -->
        <div
            v-else-if="!ctx.programaSelecionado.value"
            class="ed-empty-state"
        >
            <Icon
                name="ph:users-three-light"
                class="w-10 h-10 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Selecione um programa</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Escolha uma oferta para atribuir docentes aos componentes
            </p>
        </div>

        <!-- Loading ciclos -->
        <div
            v-else-if="ctx.loadingCiclos.value"
            class="flex-1 flex flex-col items-center justify-center gap-3 py-16"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando ciclos...
            </span>
        </div>

        <!-- Ciclos vazios -->
        <div v-else-if="ctx.ciclos.value.length === 0" class="ed-empty-state">
            <Icon
                name="ph:folder-simple-dashed-light"
                class="w-10 h-10 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhum ciclo encontrado</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Este programa não possui ciclos com módulos e componentes
            </p>
        </div>

        <!-- ── Acordeão de ciclos (rolagem somente no ciclo aberto) ── -->
        <section
            v-else
            aria-label="Ciclos e componentes do programa"
            class="flex-1 min-h-0 lg:overflow-hidden flex flex-col gap-4 pr-0.5"
        >
            <AtribuicaoCicloCard
                v-for="ciclo in ctx.ciclos.value"
                :key="ciclo.id_ciclo"
                :ciclo="ciclo"
                :expanded="cicloExpandidoId === ciclo.id_ciclo"
                @atribuir="abrirModal"
                @remover="remover"
                @toggle="alternarCiclo"
            />
        </section>

        <!-- Toast editorial (dentro de .ed-shell para herdar tokens --ed-*) -->
        <Transition name="ed-toast-slide">
            <div
                v-if="toastVisible"
                role="status"
                aria-live="polite"
                class="ed-toast ed-label-sm uppercase"
                :class="
                    toastType === 'success'
                        ? 'ed-toast--success'
                        : 'ed-toast--error'
                "
            >
                <Icon
                    :name="
                        toastType === 'success'
                            ? 'ph:check-circle-bold'
                            : 'ph:warning-circle-bold'
                    "
                    class="w-4 h-4 shrink-0"
                />
                <span>{{ toastMsg }}</span>
            </div>
        </Transition>

        <!-- Modal Atribuir -->
        <ModalAtribuirDocente
            v-model="showModal"
            :cicloId="modalCicloId"
            :idModuloComponente="modalIdModuloComponente"
            :idComponente="modalIdComponente"
            :componenteNome="modalComponenteNome"
            :docentesElegiveis="modalDocentes"
            :docentesAtuais="modalDocentesAtuais"
            :jaTemTitular="modalJaTemTitular"
            :saving="ctx.savingId.value !== null"
            @save="salvarModal"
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

.ed-filter-grid {
    display: grid;
    grid-template-columns: minmax(0, 1fr);
}

@media (min-width: 768px) {
    .ed-filter-grid {
        grid-template-columns: minmax(190px, 240px) minmax(0, 1fr) auto;
    }
}

.ed-filter-cell {
    display: flex;
    flex-direction: column;
    min-width: 0;
    border-bottom: 1px solid var(--ed-outline-variant);
}

@media (min-width: 768px) {
    .ed-filter-cell {
        border-bottom: none;
        border-right: 1px solid var(--ed-outline-variant);
    }
}

.ed-filter-label {
    padding: 8px 14px 0;
    font-size: 10px;
    line-height: 12px;
    text-transform: uppercase;
    color: var(--ed-on-surface-variant);
}

.ed-filter-counter {
    display: flex;
    align-items: center;
    justify-content: flex-start;
    padding: 10px 14px;
    background-color: var(--ed-surface-low);
}

@media (min-width: 768px) {
    .ed-filter-counter {
        justify-content: flex-end;
        background-color: transparent;
    }
}

.ed-count-pill {
    padding: 4px 10px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
    white-space: nowrap;
}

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

.ed-toast {
    position: fixed;
    bottom: 24px;
    right: 24px;
    z-index: 70;
    display: inline-flex;
    align-items: center;
    gap: 8px;
    padding: 10px 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-border-strong);
}

.ed-toast--success {
    background-color: var(--ed-success-container);
    border-color: var(--ed-success);
    color: var(--ed-on-success-container);
}

.ed-toast--error {
    background-color: var(--ed-error-container);
    border-color: var(--ed-error);
    color: var(--ed-on-error-container);
}

.ed-toast-slide-enter-active,
.ed-toast-slide-leave-active {
    transition: opacity 180ms ease-out, transform 180ms ease-out;
}
.ed-toast-slide-enter-from {
    opacity: 0;
    transform: translateY(10px);
}
.ed-toast-slide-leave-to {
    opacity: 0;
    transform: translateY(6px);
}
</style>
