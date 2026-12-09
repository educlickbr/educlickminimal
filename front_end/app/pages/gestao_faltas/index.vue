<script setup lang="ts">
import { onMounted, ref } from "vue";
import type { GestaoFaltasPeriodo, GestaoFaltasTab } from "~/composables/gestao_faltas/useGestaoFaltasAluno";
import { useGestaoFaltasAluno } from "~/composables/gestao_faltas/useGestaoFaltasAluno";

definePageMeta({ layout: false });

const gestao = useGestaoFaltasAluno();
const observacaoLeitura = ref<{ dataAula: string; periodo: GestaoFaltasPeriodo } | null>(null);
const observacaoLeituraOpen = ref(false);

const abas: Array<{ key: GestaoFaltasTab; label: string }> = [
    { key: "diario", label: "Diário" },
    { key: "justificativas", label: "Justificativas" },
    { key: "atestados", label: "Atestados" },
];

function abrirNova(tipo: "justificativa" | "atestado") {
    gestao.abrirModal(tipo);
}

function abrirObservacaoLeitura(payload: { dataAula: string; periodo: GestaoFaltasPeriodo }) {
    observacaoLeitura.value = payload;
    observacaoLeituraOpen.value = true;
}

async function salvarSolicitacao(payload: Parameters<typeof gestao.criarSolicitacao>[0]) {
    try {
        await gestao.criarSolicitacao(payload);
    } catch (cause: any) {
        gestao.error.value = cause?.data?.message || cause?.message || "Não foi possível enviar a solicitação.";
    }
}

onMounted(() => void gestao.carregar());
</script>

<template>
    <NuxtLayout name="base-02">
        <template #header-tabs>
            <EdTabs
                v-model="gestao.activeTab.value"
                :options="abas"
                compact
                aria-label="Seções da gestão de faltas"
            />
        </template>

        <template #default>
            <section class="gestao-faltas-page">
                <div v-if="gestao.activeTab.value === 'diario'" class="gestao-faltas-filter-box">
                    <label class="gestao-faltas-filter">
                        <span class="ed-label-sm uppercase">Ano / semestre</span>
                        <EdDropdown
                            :model-value="gestao.anoSemestre.value"
                            :options="gestao.anoSemestreOptions.value"
                            placeholder="TODOS OS ANOS"
                            aria-label="Filtrar por ano e semestre"
                            @update:model-value="gestao.selecionarAnoSemestre"
                        />
                    </label>
                    <label class="gestao-faltas-filter gestao-faltas-filter--cycle">
                        <span class="ed-label-sm uppercase">Ciclo</span>
                        <EdDropdown
                            :model-value="gestao.cicloId.value"
                            :options="gestao.cicloOptions.value"
                            placeholder="TODOS OS CICLOS"
                            aria-label="Filtrar por ciclo"
                            @update:model-value="gestao.selecionarCiclo"
                        />
                    </label>
                    <button type="button" class="ed-icon-btn gestao-faltas-refresh" title="Atualizar frequência" aria-label="Atualizar frequência" :disabled="gestao.loading.value" @click="gestao.carregar()">
                        <Icon name="ph:arrow-clockwise-bold" class="w-4 h-4" :class="{ 'gestao-faltas-spin': gestao.loading.value }" />
                    </button>
                </div>

                <div v-if="gestao.error.value" class="gestao-faltas-error" role="alert">
                    <Icon name="ph:warning-circle-bold" class="w-4 h-4" />
                    {{ gestao.error.value }}
                </div>

                <GestaoFaltasAlunoDiario
                    v-if="gestao.activeTab.value === 'diario'"
                    :matriculas="gestao.matriculas.value"
                    :loading="gestao.loading.value"
                    :format-date="gestao.formatDate"
                    :status-label="gestao.statusLabel"
                    :status-variant="gestao.statusVariant"
                    @view-observation="abrirObservacaoLeitura"
                />
                <GestaoFaltasAlunoSolicitacoes
                    v-else-if="gestao.activeTab.value === 'justificativas'"
                    :items="gestao.justificativas.value"
                    type="justificativa"
                    :format-date="gestao.formatDate"
                    :format-date-time="gestao.formatDateTime"
                    :status-label="gestao.solicitacaoStatusLabel"
                    :status-variant="gestao.solicitacaoStatusVariant"
                    @new="abrirNova('justificativa')"
                />
                <GestaoFaltasAlunoSolicitacoes
                    v-else
                    :items="gestao.atestados.value"
                    type="atestado"
                    :format-date="gestao.formatDate"
                    :format-date-time="gestao.formatDateTime"
                    :status-label="gestao.solicitacaoStatusLabel"
                    :status-variant="gestao.solicitacaoStatusVariant"
                    @new="abrirNova('atestado')"
                />

                <GestaoFaltasAlunoModal
                    v-model="gestao.modalOpen.value"
                    :type="gestao.modalTipo.value"
                    :submitting="gestao.submitting.value"
                    @save="salvarSolicitacao"
                />
                <GestaoFaltasAlunoObservacaoModal
                    v-model="observacaoLeituraOpen"
                    :data-aula="observacaoLeitura?.dataAula || null"
                    :periodo="observacaoLeitura?.periodo || null"
                    :format-date="gestao.formatDate"
                    :status-label="gestao.statusLabel"
                    :status-variant="gestao.statusVariant"
                />
            </section>
        </template>

        <template #sidebar>
            <GestaoFaltasAlunoSidebar
                :percentual-faltas="gestao.percentualFaltas.value"
                :percentual-presenca="gestao.percentualPresenca.value"
                :resumo="gestao.resumoGeral.value"
                :ciclo-label="gestao.cicloSelecionado.value?.descricao || ''"
            />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.gestao-faltas-page { display: flex; flex-direction: column; gap: 18px; min-height: 0; flex: 1; }
.gestao-faltas-filter-box { display: grid; grid-template-columns: minmax(200px, .8fr) minmax(260px, 1fr) auto; align-items: end; gap: 14px; padding: 14px; border: 1px solid var(--ed-outline-variant); background: var(--ed-surface-low); }
.gestao-faltas-filter { display: flex; flex-direction: column; gap: 7px; min-width: 0; }
.gestao-faltas-refresh { height: 42px; width: 42px; }
.gestao-faltas-error { display: flex; align-items: center; gap: 8px; padding: 11px 13px; border: 1px solid color-mix(in srgb, var(--ed-error) 40%, var(--ed-outline-variant)); color: var(--ed-error); font-size: 13px; }
.gestao-faltas-spin { animation: gestao-faltas-spin 900ms linear infinite; }
@keyframes gestao-faltas-spin { to { transform: rotate(360deg); } }
@media (max-width: 720px) { .gestao-faltas-filter-box { grid-template-columns: 1fr; } .gestao-faltas-refresh { width: 100%; } }
</style>
