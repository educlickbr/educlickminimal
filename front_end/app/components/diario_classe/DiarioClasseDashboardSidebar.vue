<script setup lang="ts">
import { computed } from "vue";
import type { useDiarioClasse } from "~/composables/diario_classe/useDiarioClasse";

const props = withDefaults(
    defineProps<{
        diario: ReturnType<typeof useDiarioClasse>;
        periodoSelecionado?: string;
    }>(),
    {
        periodoSelecionado: "all",
    },
);

const painelTitulo = computed(() => {
    if (
        props.diario.quantidadePeriodos.value > 1 &&
        props.periodoSelecionado &&
        props.periodoSelecionado !== "all"
    ) {
        return `PAINEL · P${props.periodoSelecionado}`;
    }
    return "PAINEL · DIÁRIO";
});

const resumo = computed(() => {
    const itens = props.diario.itens.value;
    const filtroPeriodo =
        props.diario.quantidadePeriodos.value > 1 &&
        props.periodoSelecionado &&
        props.periodoSelecionado !== "all"
            ? Number(props.periodoSelecionado)
            : null;

    const periodos = itens.flatMap((item) => {
        const lista = item.periodos || [];
        return filtroPeriodo
            ? lista.filter((p) => Number(p.periodo) === filtroPeriodo)
            : lista;
    });

    const total = periodos.length;
    const contar = (status: string) =>
        periodos.filter((periodo) => periodo.status === status).length;

    const presentes = contar("P");
    const faltas = contar("F");
    const justificados = contar("J");
    const abonados = contar("A");
    const presencasValidas = presentes + justificados + abonados;

    return {
        alunos: itens.length,
        total,
        presentes,
        faltas,
        justificados,
        abonados,
        presencasValidas,
        aguardando: periodos.filter((periodo) => !periodo.status).length,
    };
});

const percentualPresenca = computed(() => {
    if (!resumo.value.total) return 0;
    return Math.round((resumo.value.presencasValidas / resumo.value.total) * 100);
});
</script>

<template>
    <div class="ed-aside-box diario-aside-box p-6 flex flex-col gap-4">
        <div
            class="flex items-center justify-between gap-2 pb-2 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">
                {{ painelTitulo }}
            </span>
            <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                {{ resumo.alunos }} ALUNO(S)
            </span>
        </div>

        <div class="diario-aside-context">
            <span class="ed-label-sm uppercase">DATA DA AULA</span>
            <strong class="tabular-nums">{{ diario.formatDataBr(diario.dataAula.value) }}</strong>
        </div>

        <div class="diario-presence-meter">
            <div class="flex items-center justify-between gap-2">
                <span class="ed-label-sm uppercase">PRESENÇA REGISTRADA</span>
                <span class="diario-aside-percent tabular-nums">{{ percentualPresenca }}%</span>
            </div>
            <div class="diario-meter-track" aria-hidden="true">
                <span class="diario-meter-value" :style="{ width: `${percentualPresenca}%` }" />
            </div>
            <span class="diario-meter-hint tabular-nums">
                {{ resumo.presencasValidas }}/{{ resumo.total }} registros (P + J + A)
            </span>
        </div>
    </div>

    <section aria-label="Indicadores do diário" class="ed-aside-box diario-kpi-stack">
        <div class="diario-kpi-cell">
            <span class="ed-label-sm uppercase">PRESENTES</span>
            <strong class="diario-kpi-number diario-kpi-number--success tabular-nums">
                {{ resumo.presentes }}
            </strong>
        </div>
        <div class="diario-kpi-cell">
            <span class="ed-label-sm uppercase">FALTAS</span>
            <strong class="diario-kpi-number diario-kpi-number--danger tabular-nums">
                {{ resumo.faltas }}
            </strong>
        </div>
        <div class="diario-kpi-cell">
            <span class="ed-label-sm uppercase">JUSTIFICADOS / ABONADOS</span>
            <div class="flex items-baseline justify-between gap-2">
                <strong class="diario-kpi-number diario-kpi-number--warning tabular-nums">
                    {{ resumo.justificados + resumo.abonados }}
                </strong>
                <span class="diario-kpi-detail tabular-nums">
                    {{ resumo.justificados }} just. · {{ resumo.abonados }} abon.
                </span>
            </div>
        </div>
        <div class="diario-kpi-cell">
            <span class="ed-label-sm uppercase">AGUARDANDO</span>
            <strong class="diario-kpi-number tabular-nums">{{ resumo.aguardando }}</strong>
        </div>
    </section>
</template>

<style scoped>
.diario-aside-box {
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

.ed-count-pill {
    padding: 4px 8px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface);
}

.diario-aside-context {
    display: flex;
    flex-direction: column;
    gap: 5px;
    color: var(--ed-on-surface-variant);
}

.diario-aside-context strong {
    color: var(--ed-on-surface);
    font-family: var(--ed-font-mono);
    font-size: 14px;
}

.diario-presence-meter {
    display: flex;
    flex-direction: column;
    gap: 7px;
    color: var(--ed-on-surface-variant);
}

.diario-aside-percent {
    color: var(--ed-success);
    font-size: 13px;
    font-weight: 600;
}

.diario-meter-track {
    width: 100%;
    height: 7px;
    overflow: hidden;
    border-radius: 2px;
    background: var(--ed-surface-container);
}

.diario-meter-value {
    display: block;
    height: 100%;
    border-radius: inherit;
    background: var(--ed-success);
    transition: width 180ms ease-out;
}

.diario-meter-hint {
    font-size: 11px;
    color: var(--ed-on-surface-variant);
}

.diario-kpi-stack {
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

.diario-kpi-cell {
    display: flex;
    flex-direction: column;
    gap: 4px;
    padding: 20px 24px;
    border-bottom: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.diario-kpi-cell:last-child {
    border-bottom: none;
}

.diario-kpi-number {
    color: var(--ed-on-surface);
    font-family: var(--ed-font-display);
    font-size: 36px;
    line-height: 42px;
    letter-spacing: -0.75px;
    font-weight: 700;
}

.diario-kpi-number--success {
    color: var(--ed-success);
}

.diario-kpi-number--danger {
    color: var(--ed-error);
}

.diario-kpi-number--warning {
    color: var(--ed-warning);
}

.diario-kpi-detail {
    color: var(--ed-on-surface-variant);
    font-size: 12px;
}
</style>
