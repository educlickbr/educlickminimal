<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
    modelValue: boolean;
    report: any | null;
    student: any | null;
    loading: boolean;
    error: string;
    formatDate: (value: string | null | undefined) => string;
}>();

const emit = defineEmits<{ (event: "update:modelValue", value: boolean): void }>();

const periodos = computed(() => {
    const registros = Array.isArray(props.report?.registros) ? props.report.registros : [];
    const quantidade = registros.reduce(
        (max: number, registro: any) => Math.max(max, Array.isArray(registro?.periodos) ? registro.periodos.length : 0),
        0,
    );
    return Array.from({ length: Math.max(quantidade, Number(props.report?.ciclo?.quantidade_periodos || 1)) }, (_, index) => index + 1);
});

const nomeAluno = computed(() => props.report?.aluno?.nome || props.student?.nome_estudante || "Aluno");

function periodo(registro: any, numero: number) {
    return (Array.isArray(registro?.periodos) ? registro.periodos : []).find((item: any) => Number(item.periodo) === numero) || null;
}

function statusLabel(status: string | null | undefined) {
    return {
        P: "PRESENTE",
        F: "FALTOU",
        J: "JUSTIFICADO",
        A: "ABONADO",
        AGUARDANDO: "AGUARDANDO",
    }[String(status || "").toUpperCase()] || "—";
}

function statusVariant(status: string | null | undefined): "success" | "warning" | "danger" | "neutral" {
    switch (String(status || "").toUpperCase()) {
        case "P": return "success";
        case "F": return "danger";
        case "J":
        case "A": return "warning";
        default: return "neutral";
    }
}

function percentual(value: unknown) {
    return `${Number(value || 0).toFixed(2).replace(".", ",")}%`;
}

function horas(value: unknown) {
    return `${(Number(value || 0) / 60).toFixed(1).replace(".", ",")} h`;
}
</script>

<template>
    <EdModal
        :model-value="props.modelValue"
        eyebrow="DIÁRIO DE CLASSE · RELATÓRIO"
        :title="`Frequência de ${nomeAluno}`"
        :subtitle="props.report?.aluno?.programa || props.student?.programa || ''"
        size="lg"
        tall
        @update:model-value="emit('update:modelValue', $event)"
    >
        <div v-if="props.loading" class="diario-relatorio-loading">
            <EdStatusPill label="CARREGANDO RELATÓRIO" variant="neutral" />
            <p>Consultando o histórico completo do aluno.</p>
        </div>

        <div v-else-if="props.error" class="diario-relatorio-error" role="alert">
            <Icon name="ph:warning-circle-bold" class="w-5 h-5" />
            {{ props.error }}
        </div>

        <template v-else-if="props.report">
            <div class="diario-relatorio-context">
                <div>
                    <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">CICLO</span>
                    <strong>{{ props.report.ciclo?.descricao || "Ciclo sem descrição" }}</strong>
                </div>
                <span class="ed-label-sm uppercase">{{ props.report.ciclo?.ano_semestre || "—" }}</span>
            </div>

            <div class="diario-relatorio-summary">
                <div class="diario-relatorio-kpi diario-relatorio-kpi--presence">
                    <span class="ed-label-sm uppercase">PRESENÇA</span>
                    <strong>{{ percentual(props.report.resumo?.percentual_presenca) }}</strong>
                </div>
                <div class="diario-relatorio-kpi diario-relatorio-kpi--absence">
                    <span class="ed-label-sm uppercase">FALTAS</span>
                    <strong>{{ percentual(props.report.resumo?.percentual_faltas) }}</strong>
                    <small>{{ horas(props.report.resumo?.minutos_faltados) }}</small>
                </div>
                <div class="diario-relatorio-kpi">
                    <span class="ed-label-sm uppercase">JUSTIFICADAS</span>
                    <strong>{{ props.report.resumo?.justificadas || 0 }}</strong>
                </div>
                <div class="diario-relatorio-kpi">
                    <span class="ed-label-sm uppercase">ABONADAS</span>
                    <strong>{{ props.report.resumo?.abonadas || 0 }}</strong>
                </div>
                <div class="diario-relatorio-kpi">
                    <span class="ed-label-sm uppercase">AGUARDANDO</span>
                    <strong>{{ props.report.resumo?.aguardando || 0 }}</strong>
                </div>
            </div>

            <div class="diario-relatorio-table-wrap ed-scrollbar">
                <table class="diario-relatorio-table">
                    <thead>
                        <tr>
                            <th>DATA</th>
                            <th v-for="numero in periodos" :key="numero">P{{ numero }}</th>
                        </tr>
                    </thead>
                    <tbody>
                        <tr v-for="registro in props.report.registros" :key="registro.data_aula">
                            <td class="diario-relatorio-date">
                                <strong>{{ props.formatDate(registro.data_aula) }}</strong>
                                <span>{{ horas(registro.carga_horaria_dia_minutos) }}</span>
                            </td>
                            <td v-for="numero in periodos" :key="numero">
                                <span v-if="periodo(registro, numero)" class="diario-relatorio-status">
                                    <EdStatusPill
                                        :label="statusLabel(periodo(registro, numero)?.status)"
                                        :variant="statusVariant(periodo(registro, numero)?.status)"
                                    />
                                    <Icon
                                        v-if="periodo(registro, numero)?.observacao"
                                        name="ph:note-bold"
                                        class="w-3.5 h-3.5 diario-relatorio-note"
                                        :title="periodo(registro, numero)?.observacao"
                                    />
                                </span>
                                <span v-else class="ed-label-sm" style="color: var(--ed-outline)">—</span>
                            </td>
                        </tr>
                    </tbody>
                </table>
            </div>
        </template>

        <template #footer>
            <button type="button" class="ed-btn-secondary px-4 py-2.5" @click="emit('update:modelValue', false)">Fechar</button>
        </template>
    </EdModal>
</template>

<style scoped>
.diario-relatorio-loading, .diario-relatorio-error { display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 12px; min-height: 220px; text-align: center; color: var(--ed-on-surface-variant); }
.diario-relatorio-error { flex-direction: row; color: var(--ed-error); }
.diario-relatorio-context { display: flex; align-items: center; justify-content: space-between; gap: 16px; padding-bottom: 14px; border-bottom: 1px solid var(--ed-outline-variant); }
.diario-relatorio-context div { display: flex; flex-direction: column; gap: 5px; min-width: 0; }
.diario-relatorio-context strong { color: var(--ed-on-surface); font-family: var(--ed-font-display); font-size: 16px; }
.diario-relatorio-summary { display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 8px; }
.diario-relatorio-kpi { display: flex; flex-direction: column; gap: 6px; padding: 12px; border: 1px solid var(--ed-outline-variant); background: var(--ed-surface-low); }
.diario-relatorio-kpi strong { color: var(--ed-on-surface); font: 700 22px/1 var(--ed-font-display); }
.diario-relatorio-kpi small { color: var(--ed-on-surface-variant); font: 11px var(--ed-font-mono); }
.diario-relatorio-kpi--presence strong { color: var(--ed-success); }
.diario-relatorio-kpi--absence strong { color: var(--ed-error); }
.diario-relatorio-table-wrap { overflow-x: auto; }
.diario-relatorio-table { width: 100%; border-collapse: collapse; min-width: 560px; }
.diario-relatorio-table th { padding: 9px 12px; color: var(--ed-on-surface-variant); font: 500 11px/1 var(--ed-font-mono); letter-spacing: .08em; text-align: left; white-space: nowrap; }
.diario-relatorio-table td { padding: 10px 12px; border-top: 1px solid var(--ed-outline-variant); vertical-align: middle; }
.diario-relatorio-date { display: flex; flex-direction: column; gap: 3px; white-space: nowrap; }
.diario-relatorio-date strong { color: var(--ed-on-surface); font-size: 13px; }
.diario-relatorio-date span { color: var(--ed-on-surface-variant); font: 11px var(--ed-font-mono); }
.diario-relatorio-status { display: inline-flex; align-items: center; gap: 6px; }
.diario-relatorio-note { color: var(--ed-secondary); }
@media (max-width: 640px) { .diario-relatorio-summary { grid-template-columns: repeat(2, minmax(0, 1fr)); } .diario-relatorio-kpi:first-child { grid-column: span 2; } }
</style>
