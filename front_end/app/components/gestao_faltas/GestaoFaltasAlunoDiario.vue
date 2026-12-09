<script setup lang="ts">
import type {
    GestaoFaltasMatricula,
    GestaoFaltasPeriodo,
} from "~/composables/gestao_faltas/useGestaoFaltasAluno";

const props = defineProps<{
    matriculas: GestaoFaltasMatricula[];
    loading: boolean;
    formatDate: (value: string | null | undefined) => string;
    statusLabel: (value: string | null | undefined) => string;
    statusVariant: (value: string | null | undefined) => "success" | "warning" | "danger" | "neutral";
}>();

const emit = defineEmits<{
    (event: "view-observation", payload: { dataAula: string; periodo: GestaoFaltasPeriodo }): void;
}>();

function periodos(matricula: GestaoFaltasMatricula) {
    const qtd = matricula.registros.reduce(
        (max, registro) => Math.max(max, registro.periodos.length),
        0,
    );
    return Array.from({ length: Math.max(qtd, 1) }, (_, index) => index + 1);
}

function getPeriodo(registro: { periodos: GestaoFaltasPeriodo[] }, periodo: number) {
    return registro.periodos.find((item) => Number(item.periodo) === periodo) || null;
}

function nota(periodo: GestaoFaltasPeriodo | null) {
    if (!periodo) return ""
    return periodo.observacao || periodo.solicitacao?.observacao_admin || periodo.solicitacao?.motivo || "Ver detalhes da solicitação"
}

function abrirObservacao(dataAula: string, periodo: GestaoFaltasPeriodo | null) {
    if (periodo) emit("view-observation", { dataAula, periodo });
}

function cargaLabel(minutes: number) {
    const value = Number(minutes || 0);
    if (!value) return "—";
    return `${(value / 60).toFixed(1).replace(".", ",")} h`;
}
</script>

<template>
    <div v-if="props.loading" class="ed-empty-state">
        <EdStatusPill label="CARREGANDO" variant="neutral" />
        <p class="mt-3 text-sm" style="color: var(--ed-on-surface-variant)">Consultando seu diário.</p>
    </div>

    <div v-else-if="!props.matriculas.length" class="ed-empty-state">
        <EdStatusPill label="SEM REGISTROS" variant="neutral" />
        <h2 class="mt-3 text-lg ed-font-headline">Nenhuma matrícula neste filtro</h2>
        <p class="mt-1 text-sm" style="color: var(--ed-on-surface-variant)">
            Selecione outro ano-semestre ou ciclo para consultar sua frequência.
        </p>
    </div>

    <div v-else class="gestao-aluno-diario-list">
        <article v-for="matricula in props.matriculas" :key="matricula.id_matricula" class="gestao-aluno-matricula-card">
            <header class="gestao-aluno-matricula-head">
                <div class="min-w-0">
                    <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">MATRÍCULA</span>
                    <h2 class="gestao-aluno-programa truncate">{{ matricula.programa }}</h2>
                    <span class="ed-label-sm uppercase" style="color: var(--ed-on-surface-variant)">
                        {{ matricula.status_matricula || "STATUS NÃO INFORMADO" }}
                    </span>
                </div>
                <div class="gestao-aluno-matricula-summary">
                    <div class="gestao-aluno-presence-summary">
                        <span class="ed-label-sm uppercase">PRESENÇA</span>
                        <strong>{{ matricula.resumo.percentual_presenca.toFixed(2).replace('.', ',') }}%</strong>
                    </div>
                    <span class="ed-label-sm uppercase">{{ cargaLabel(matricula.resumo.carga_total_minutos) }} totais</span>
                    <span class="ed-label-sm uppercase" style="color: var(--ed-error)">
                        {{ cargaLabel(matricula.resumo.minutos_faltados) }} de faltas
                    </span>
                </div>
            </header>

            <div v-if="!matricula.registros.length" class="gestao-aluno-no-records">
                Nenhum dia de aula encontrado para este ciclo.
            </div>

            <div v-else class="gestao-aluno-table-wrap ed-scrollbar">
                <table class="gestao-aluno-table">
                    <thead>
                        <tr>
                            <th>DATA</th>
                            <th v-for="periodo in periodos(matricula)" :key="periodo">P{{ periodo }}</th>
                        </tr>
                    </thead>
                    <tbody>
                        <tr v-for="registro in matricula.registros" :key="registro.data_aula">
                            <td class="gestao-aluno-date-cell">
                                <strong>{{ props.formatDate(registro.data_aula) }}</strong>
                                <span>{{ cargaLabel(registro.carga_horaria_dia_minutos) }}</span>
                            </td>
                            <td v-for="periodo in periodos(matricula)" :key="periodo" class="gestao-aluno-status-cell">
                                <template v-if="getPeriodo(registro, periodo)">
                                    <span class="gestao-aluno-status-inline">
                                        <EdStatusPill
                                            :label="props.statusLabel(getPeriodo(registro, periodo)?.status)"
                                            :variant="props.statusVariant(getPeriodo(registro, periodo)?.status)"
                                        />
                                        <button
                                            v-if="['J', 'A'].includes(getPeriodo(registro, periodo)?.status || '')"
                                            type="button"
                                            class="gestao-aluno-note-btn"
                                            :title="nota(getPeriodo(registro, periodo))"
                                            :aria-label="`Ler observação de P${periodo}`"
                                            @click="abrirObservacao(registro.data_aula, getPeriodo(registro, periodo))"
                                        >
                                            <Icon name="ph:note-bold" class="w-3.5 h-3.5" />
                                        </button>
                                    </span>
                                </template>
                                <span v-else class="ed-label-sm" style="color: var(--ed-outline)">—</span>
                            </td>
                        </tr>
                    </tbody>
                </table>
            </div>
        </article>
    </div>
</template>

<style scoped>
.ed-empty-state { display: flex; flex-direction: column; align-items: center; justify-content: center; min-height: 220px; padding: 32px 20px; text-align: center; border: 1px dashed var(--ed-outline-variant); }
.gestao-aluno-diario-list { display: flex; flex-direction: column; gap: 16px; min-height: 0; }
.gestao-aluno-matricula-card { border: 1px solid var(--ed-outline-variant); background: var(--ed-card-bg); border-radius: 4px; overflow: hidden; }
.gestao-aluno-matricula-head { display: flex; align-items: center; justify-content: space-between; gap: 16px; padding: 16px 18px; border-bottom: 1px solid var(--ed-outline-variant); }
.gestao-aluno-program { margin-top: 4px; font-family: var(--ed-font-display); font-size: 17px; font-weight: 700; color: var(--ed-on-surface); }
.gestao-aluno-matricula-summary { display: flex; flex-direction: column; align-items: flex-end; gap: 4px; white-space: nowrap; }
.gestao-aluno-presence-summary { display: flex; align-items: baseline; gap: 7px; color: var(--ed-on-surface-variant); }
.gestao-aluno-presence-summary strong { color: var(--ed-success); font: 700 19px/1 var(--ed-font-display); }
.gestao-aluno-table-wrap { overflow-x: auto; }
.gestao-aluno-table { width: 100%; border-collapse: collapse; min-width: 640px; }
.gestao-aluno-table th { padding: 10px 14px; color: var(--ed-on-surface-variant); font: 500 11px/1 var(--ed-font-mono); letter-spacing: .08em; text-align: left; white-space: nowrap; }
.gestao-aluno-table td { padding: 10px 14px; border-top: 1px solid var(--ed-outline-variant); vertical-align: middle; }
.gestao-aluno-date-cell { display: flex; flex-direction: column; gap: 3px; white-space: nowrap; }
.gestao-aluno-date-cell strong { font-size: 13px; color: var(--ed-on-surface); }
.gestao-aluno-date-cell span { color: var(--ed-on-surface-variant); font: 11px var(--ed-font-mono); }
.gestao-aluno-status-inline { display: inline-flex; align-items: center; gap: 5px; }
.gestao-aluno-note-btn { width: 22px; height: 22px; display: inline-flex; align-items: center; justify-content: center; color: var(--ed-secondary); border: 1px solid var(--ed-outline-variant); border-radius: 2px; }
.gestao-aluno-note-btn:hover { color: var(--ed-on-surface); background: var(--ed-surface-container); }
.gestao-aluno-no-records { padding: 20px; color: var(--ed-on-surface-variant); font-size: 13px; }
@media (max-width: 640px) { .gestao-aluno-matricula-head { align-items: flex-start; flex-direction: column; } .gestao-aluno-matricula-summary { align-items: flex-start; } }
</style>
