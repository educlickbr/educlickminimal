<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import { useDocentesCore } from "~/composables/docentes/useDocentesCore";
import { useDocentesEditais } from "~/composables/docentes/useDocentesEditais";
import { useDocentesSelecao } from "~/composables/docentes/useDocentesSelecao";
import { useDocentesLista } from "~/composables/docentes/useDocentesLista";
import { useDocentesCurriculos } from "~/composables/docentes/useDocentesCurriculos";
import { useDocentesDashboard } from "~/composables/docentes/useDocentesDashboard";

import DocentesTabEditais from "~/components/docentes/DocentesTabEditais.vue";
import DocentesTabSelecao from "~/components/docentes/DocentesTabSelecao.vue";
import DocentesTabDocentes from "~/components/docentes/DocentesTabDocentes.vue";
import DocentesTabCurriculos from "~/components/docentes/DocentesTabCurriculos.vue";
import DocentesDashboardSidebar from "~/components/docentes/DocentesDashboardSidebar.vue";
import ModalEdital from "~/components/docentes/ModalEdital.vue";
import ModalDocente from "~/components/docentes/ModalDocente.vue";
import ModalVinculosDocente from "~/components/docentes/ModalVinculosDocente.vue";
import ModalAvaliarCandidato from "~/components/docentes/ModalAvaliarCandidato.vue";

definePageMeta({ layout: false });

const core = useDocentesCore();
const { TABS, activeTab, setActiveTab } = core;

const tabOptions = computed(() =>
    TABS.map((t) => ({ key: t.id, label: t.label.toUpperCase() })),
);

// ── Composables de cada aba + Dashboard ─────────────────
const editaisCtx = useDocentesEditais(core.idEntidade);
const selecaoCtx = useDocentesSelecao(core.idEntidade);
const listaCtx = useDocentesLista(core.idEntidade);
const curriculosCtx = useDocentesCurriculos(core.idEntidade);
const dashboard = useDocentesDashboard();

// ── Modal: Edital ────────────────────────────────────────
const showModalEdital = ref(false);
const editalEditando = ref<any>(null);

async function abrirNovoEdital() {
    editalEditando.value = null;
    await editaisCtx.fetchFormularios();
    showModalEdital.value = true;
}

async function abrirEditarEdital(edital: any) {
    editalEditando.value = edital;
    await editaisCtx.fetchFormularios();
    showModalEdital.value = true;
}

async function salvarEdital(dados: any): Promise<boolean> {
    if (editalEditando.value?.id) dados.id = editalEditando.value.id;
    const ok = await editaisCtx.salvarEdital(dados);
    if (ok) void dashboard.fetchDashboard();
    return ok;
}

// ── Modal: Docente ───────────────────────────────────────
const showModalDocente = ref(false);
const editDocenteId = ref<string | null>(null);

function abrirNovoDocente() {
    editDocenteId.value = null;
    showModalDocente.value = true;
}

function abrirEditarDocente(docente: any) {
    editDocenteId.value = docente.id;
    showModalDocente.value = true;
}

// ── Modal: Vínculos ──────────────────────────────────────
const showModalVinculos = ref(false);
const docenteVinculos = ref<any>(null);
const vinculosCarregados = ref<any[]>([]);

async function abrirVinculos(docente: any) {
    docenteVinculos.value = docente;
    const vinculos = await listaCtx.fetchVinculos(docente.id);
    vinculosCarregados.value = vinculos;
    showModalVinculos.value = true;
}

async function salvarVinculos(
    idDocente: string,
    vinculos: any[],
): Promise<boolean> {
    const ok = await listaCtx.salvarVinculos(idDocente, vinculos);
    if (ok) void dashboard.fetchDashboard();
    return ok;
}

// ── Modal: Avaliar Candidato ─────────────────────────────
const showModalAvaliar = ref(false);
const inscricaoAvaliar = ref<any>(null);

function abrirAvaliar(inscricao: any) {
    inscricaoAvaliar.value = inscricao;
    showModalAvaliar.value = true;
}

async function avaliarEAtualizar(id: string, status: string): Promise<boolean> {
    const ok = await selecaoCtx.avaliarInscricao(id, status);
    if (ok) void dashboard.fetchDashboard();
    return ok;
}

onMounted(async () => {
    await core.garantirEntidade();
    void dashboard.fetchDashboard();
    if (activeTab.value === "editais") await editaisCtx.fetchEditais();
    if (activeTab.value === "selecao") {
        await selecaoCtx.fetchEditaisDropdown();
        if (selecaoCtx.editalSelecionado.value) {
            await selecaoCtx.fetchInscricoes();
        }
    }
    if (activeTab.value === "docentes") {
        await listaCtx.fetchDocentes();
        await listaCtx.fetchComponentes();
    }
    if (activeTab.value === "curriculos") await curriculosCtx.fetchPropostas();
});

watch(activeTab, async (tab) => {
    if (tab === "editais") await editaisCtx.fetchEditais();
    if (tab === "selecao") {
        await selecaoCtx.fetchEditaisDropdown();
        if (selecaoCtx.editalSelecionado.value) {
            await selecaoCtx.fetchInscricoes();
        }
    }
    if (tab === "docentes") {
        await listaCtx.fetchDocentes();
        await listaCtx.fetchComponentes();
    }
    if (tab === "curriculos") await curriculosCtx.fetchPropostas();
});
</script>

<template>
    <NuxtLayout name="base-02">
        <template #header-tabs>
            <EdTabs
                :modelValue="activeTab"
                :options="tabOptions"
                ariaLabel="Seções de docentes"
                @update:modelValue="setActiveTab"
            />
        </template>

        <template #default>
            <div class="ed-docentes-workspace ed-scrollbar">
                <DocentesTabEditais
                    v-if="activeTab === 'editais'"
                    :ctx="editaisCtx"
                    @novo-edital="abrirNovoEdital"
                    @editar-edital="abrirEditarEdital"
                />
                <DocentesTabSelecao
                    v-if="activeTab === 'selecao'"
                    :ctx="selecaoCtx"
                    @avaliar="abrirAvaliar"
                />
                <DocentesTabDocentes
                    v-if="activeTab === 'docentes'"
                    :ctx="listaCtx"
                    :idEntidade="core.idEntidade()"
                    @novo-docente="abrirNovoDocente"
                    @editar-docente="abrirEditarDocente"
                    @editar-vinculos="abrirVinculos"
                />
                <DocentesTabCurriculos
                    v-if="activeTab === 'curriculos'"
                    :ctx="curriculosCtx"
                />
            </div>

            <!-- Modais dentro do layout para herdar .ed-shell e --ed-* -->
            <ModalEdital
                v-model="showModalEdital"
                :edital="editalEditando"
                :idEntidade="core.idEntidade()"
                :formsDisponiveis="editaisCtx.formsDisponiveis.value"
                :loadingForms="editaisCtx.loadingForms.value"
                :onSave="salvarEdital"
            />

            <ModalDocente
                v-model="showModalDocente"
                :idEntidade="core.idEntidade()"
                :editDocenteId="editDocenteId"
                :onSave="
                    async () => {
                        await listaCtx.fetchDocentes();
                        void dashboard.fetchDashboard();
                        return true;
                    }
                "
            />

            <ModalVinculosDocente
                v-model="showModalVinculos"
                :docente="docenteVinculos"
                :componentesDisponiveis="listaCtx.componentesDisponiveis.value"
                :vinculosAtuais="vinculosCarregados"
                :onSave="salvarVinculos"
            />

            <ModalAvaliarCandidato
                v-model="showModalAvaliar"
                :inscricao="inscricaoAvaliar"
                :onAvaliar="avaliarEAtualizar"
            />
        </template>

        <template #sidebar>
            <DocentesDashboardSidebar :dashboard="dashboard" />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-docentes-workspace {
    display: flex;
    flex-direction: column;
    flex: 1 1 0%;
    min-width: 0;
    min-height: 0;
    overflow-y: auto;
    padding-right: 2px;
}
</style>
