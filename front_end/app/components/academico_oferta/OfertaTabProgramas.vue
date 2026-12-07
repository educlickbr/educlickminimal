<script setup lang="ts">
import { onMounted } from "vue";
import { useOfertaCore } from "~/composables/academico_oferta/useOfertaCore";
import { useOfertaProgramas } from "~/composables/academico_oferta/useOfertaProgramas";
import { useProgramaForm } from "~/composables/academico_oferta/useProgramaForm";
import { useToast } from "~/composables/useToast";
import ModalPrograma from "./ModalPrograma.vue";

const { getEntidadeAtivaId, garantirEntidade } = useOfertaCore();
const toast = useToast();

const {
    programas,
    cursosDisponiveis,
    loading,
    showModal,
    isEdit,
    editData,
    fetchProgramas,
    openNovo,
    openEditar,
    handleSaved,
} = useOfertaProgramas({ getEntidadeAtivaId, garantirEntidade, toast });

const programaFormCtx = useProgramaForm({
    getEntidadeAtivaId,
    garantirEntidade,
    toast,
});

onMounted(() => fetchProgramas());
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Toolbar -->
        <div class="flex flex-wrap items-center justify-between gap-3">
            <span
                class="ed-label-sm uppercase tabular-nums"
                style="color: var(--ed-on-surface-variant)"
            >
                {{
                    loading
                        ? "CARREGANDO..."
                        : `${programas.length} PROGRAMA(S)`
                }}
            </span>
            <button
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="openNovo"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Novo Programa</span>
            </button>
        </div>

        <!-- Loading -->
        <div
            v-if="loading"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando programas...
            </span>
        </div>

        <!-- Empty -->
        <div v-else-if="programas.length === 0" class="ed-empty-box">
            <Icon
                name="ph:books-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhum programa cadastrado</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Agrupe ciclos e processos seletivos criando sua primeira oferta
            </p>
            <button
                type="button"
                class="ed-btn-primary mt-5 inline-flex items-center gap-2 px-5 py-2.5"
                @click="openNovo"
            >
                <Icon name="ph:plus-bold" class="w-4 h-4" />
                <span>Criar Primeiro Programa</span>
            </button>
        </div>

        <!-- Grid -->
        <div v-else class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
            <article
                v-for="p in programas"
                :key="p.id"
                class="ed-oferta-card"
                @click="openEditar(p)"
            >
                <header
                    class="flex items-center justify-between gap-3 pb-3 border-b"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex items-center gap-2.5 min-w-0">
                        <div class="ed-oferta-avatar">
                            {{ (p.descricao || "?").charAt(0).toUpperCase() }}
                        </div>
                        <span
                            class="ed-badge ed-badge--neutral ed-label-sm uppercase tabular-nums inline-flex items-center gap-1"
                        >
                            <Icon name="ph:clock-bold" class="w-3 h-3" />
                            {{ p.qtd_ciclos || 0 }} CICLO{{
                                p.qtd_ciclos !== 1 ? "S" : ""
                            }}
                        </span>
                    </div>

                    <div class="flex items-center gap-1 shrink-0" @click.stop>
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Editar"
                            aria-label="Editar programa"
                            @click="openEditar(p)"
                        >
                            <Icon name="ph:pencil-simple-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </header>

                <div class="flex flex-col gap-1.5 min-w-0">
                    <h3 class="text-base font-semibold leading-snug truncate">
                        {{ p.descricao || "—" }}
                    </h3>
                    <p
                        v-if="p.nome_curso"
                        class="text-xs flex items-center gap-1.5 min-w-0"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        <span class="ed-label-sm uppercase shrink-0">CURSO</span>
                        <span class="truncate font-medium" style="color: var(--ed-on-surface)">
                            {{ p.nome_curso }}
                        </span>
                    </p>
                </div>

                <div
                    class="pt-3 border-t flex flex-wrap items-center gap-1.5"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <EdStatusPill
                        :label="p.gratuito ? 'GRATUITO' : 'PAGO'"
                        :variant="p.gratuito ? 'success' : 'warning'"
                        :dot="false"
                    />
                    <span
                        class="ed-badge ed-label-sm uppercase"
                        :class="
                            p.exige_processo_seletivo
                                ? 'ed-badge--accent'
                                : 'ed-badge--neutral'
                        "
                    >
                        {{
                            p.exige_processo_seletivo
                                ? "C/ SELEÇÃO"
                                : "MATRÍCULA DIRETA"
                        }}
                    </span>
                </div>
            </article>
        </div>

        <ModalPrograma
            v-model="showModal"
            :isEdit="isEdit"
            :programaId="editData?.id"
            :initialData="editData"
            :cursos="cursosDisponiveis"
            :programaCtx="{
                loading: programaFormCtx.loading,
                listCursos: programaFormCtx.listCursos,
                listModulos: programaFormCtx.listModulos,
                listAreas: programaFormCtx.listAreas,
                loadingCiclos: programaFormCtx.loadingCiclos,
                ciclosEncontrados: programaFormCtx.ciclosEncontrados,
                modulosPendentesCurso: programaFormCtx.modulosPendentesCurso,
                temOverlapping: programaFormCtx.temOverlapping,
                fetchBaseLists: programaFormCtx.fetchBaseLists,
                fetchCursoCiclos: programaFormCtx.fetchCursoCiclos,
                fetchAllCiclos: programaFormCtx.fetchAllCiclos,
                checkOverlapping: programaFormCtx.checkOverlapping,
                toDateMs: programaFormCtx.toDateMs,
                handleSave: programaFormCtx.handleSave,
                initEdit: programaFormCtx.initEdit,
            }"
            @saved="handleSaved"
        />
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

.ed-oferta-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 16px 20px;
    display: flex;
    flex-direction: column;
    gap: 12px;
    min-width: 0;
    cursor: pointer;
    transition: border-color 100ms ease-out;
}

.ed-oferta-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-oferta-avatar {
    width: 34px;
    height: 34px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    font-family: var(--ed-font-display);
    font-weight: 700;
    font-size: 14px;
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

.ed-badge--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-badge--neutral {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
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
    transition: border-color 100ms ease-out, color 100ms ease-out,
        background-color 100ms ease-out;
}

.ed-mini-btn:hover {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}
</style>
