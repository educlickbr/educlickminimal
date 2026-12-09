<script setup lang="ts">
defineProps<{
    percentualFaltas: number;
    percentualPresenca: number;
    resumo: { carga_total_minutos: number; minutos_faltados: number; faltas: number; justificadas: number; abonadas: number; aguardando: number };
    cicloLabel: string;
}>();

function horas(minutes: number) {
    return `${(Number(minutes || 0) / 60).toFixed(1).replace(".", ",")} h`;
}
</script>

<template>
    <div class="gestao-faltas-aside">
        <div class="ed-aside-box gestao-faltas-highlight">
            <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">CICLO SELECIONADO</span>
            <p class="gestao-faltas-cycle">{{ cicloLabel || "Todos os ciclos" }}</p>
        </div>
        <div class="ed-aside-box gestao-faltas-rate">
            <span class="ed-label-sm uppercase">PRESENÇA</span>
            <strong>{{ percentualPresenca.toFixed(2).replace('.', ',') }}%</strong>
            <div class="gestao-faltas-progress"><span :style="{ width: `${Math.min(percentualPresenca, 100)}%` }" /></div>
            <span class="ed-label-sm uppercase" style="color: var(--ed-on-surface-variant)">FALTAS {{ percentualFaltas.toFixed(2).replace('.', ',') }}%</span>
        </div>
        <div class="ed-aside-box gestao-faltas-counts">
            <div><span>Faltas computadas</span><strong>{{ resumo.faltas }}</strong></div>
            <div><span>Justificadas</span><strong>{{ resumo.justificadas }}</strong></div>
            <div><span>Abonadas</span><strong>{{ resumo.abonadas }}</strong></div>
            <div><span>Aguardando lançamento</span><strong>{{ resumo.aguardando }}</strong></div>
            <div class="gestao-faltas-hours"><span>Carga / faltas</span><strong>{{ horas(resumo.carga_total_minutos) }} / {{ horas(resumo.minutos_faltados) }}</strong></div>
        </div>
        <p class="gestao-faltas-aside-note">O percentual considera somente registros <strong>F — Faltou</strong>. Justificativas e abonos ficam visíveis no diário, mas não aumentam a falta computada.</p>
    </div>
</template>

<style scoped>
.ed-aside-box { border: 1px solid var(--ed-aside-border); border-radius: 4px; background-color: var(--ed-card-bg); }
.gestao-faltas-aside { display: flex; flex-direction: column; gap: 16px; }
.gestao-faltas-highlight, .gestao-faltas-rate, .gestao-faltas-counts { padding: 18px; }
.gestao-faltas-cycle { margin-top: 8px; color: var(--ed-on-surface); font-family: var(--ed-font-display); font-weight: 700; line-height: 1.35; }
.gestao-faltas-rate { display: flex; flex-direction: column; gap: 9px; }
.gestao-faltas-rate strong { font: 700 34px/1 var(--ed-font-display); color: var(--ed-success); }
.gestao-faltas-progress { height: 6px; background: var(--ed-surface-container); overflow: hidden; }
.gestao-faltas-progress span { display: block; height: 100%; background: var(--ed-success); }
.gestao-faltas-counts { display: flex; flex-direction: column; gap: 10px; }
.gestao-faltas-counts div { display: flex; justify-content: space-between; gap: 10px; color: var(--ed-on-surface-variant); font-size: 12px; }
.gestao-faltas-counts strong { color: var(--ed-on-surface); font-family: var(--ed-font-mono); }
.gestao-faltas-hours { padding-top: 10px; border-top: 1px solid var(--ed-outline-variant); }
.gestao-faltas-aside-note { padding: 0 4px; color: var(--ed-on-surface-variant); font-size: 12px; line-height: 1.5; }
</style>
