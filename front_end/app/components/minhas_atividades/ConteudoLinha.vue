<script setup lang="ts">
defineProps<{
    item: any;
    ativo?: boolean;
}>();

defineEmits<{
    select: [];
}>();

const tipoLabel: Record<string, string> = {
    material: "Mat",
    atividade: "Atv",
    avaliacao: "Ava",
};

function disponivel(item: any): boolean {
    return item.status_visibilidade === "disponivel";
}

function temNota(item: any): boolean {
    return (
        (item.atividade_nota !== null && item.atividade_nota !== undefined) ||
        (item.avaliacao_nota !== null && item.avaliacao_nota !== undefined)
    );
}

function notaExibida(item: any): string {
    const n = item.atividade_nota ?? item.avaliacao_nota;
    return n !== null && n !== undefined ? String(n) : "";
}

function formatData(d: string | null): string {
    if (!d) return "";
    return new Date(d).toLocaleDateString("pt-BR", {
        day: "2-digit",
        month: "2-digit",
    });
}

function tooltipNota(item: any): string {
    const n = item.atividade_nota ?? item.avaliacao_nota;
    const c = item.atividade_comentario ?? item.avaliacao_comentario;
    const corrigidoEm =
        item.atividade_corrigido_em ?? item.avaliacao_corrigido_em;
    const corrigidoPor =
        item.atividade_corrigido_por_nome ?? item.avaliacao_corrigido_por_nome;
    let t = "Nota: " + n;
    if (corrigidoPor || corrigidoEm) {
        t +=
            " · Corrigido" +
            (corrigidoPor ? " por " + corrigidoPor : "") +
            (corrigidoEm ? " em " + formatData(corrigidoEm) : "");
    }
    if (c) t += "\nComentário: " + c;
    return t;
}
</script>

<template>
    <button
        type="button"
        class="ed-conteudo-linha"
        :class="{
            'ed-conteudo-linha--ativa': ativo,
            'ed-conteudo-linha--off': !disponivel(item),
        }"
        @click="$emit('select')"
    >
        <span
            class="ed-tipo-chip ed-label-sm uppercase"
            :class="`ed-tipo--${item.tipo}`"
        >
            {{ tipoLabel[item.tipo] || item.tipo }}
        </span>
        <span class="ed-linha-titulo">{{ item.titulo }}</span>

        <!-- Badges de status -->
        <div class="ed-badges">
            <span
                v-if="item.concluido"
                class="ed-mini-badge ed-mini-badge--ok"
                title="Concluído"
            >
                <Icon name="ph:check-bold" class="w-2.5 h-2.5" />
            </span>
            <span
                v-if="item.status_visibilidade === 'agendado'"
                class="ed-mini-badge ed-mini-badge--agendado"
                :title="'Disponível a partir de ' + formatData(item.data_disponivel)"
            >
                <Icon name="ph:clock-bold" class="w-2.5 h-2.5" />
            </span>
            <span
                v-if="item.status_visibilidade === 'prazo_encerrado'"
                class="ed-mini-badge ed-mini-badge--prazo"
                title="Prazo encerrado"
            >
                <Icon name="ph:x-bold" class="w-2.5 h-2.5" />
            </span>
            <span
                v-if="item.atividade_status === 'rascunho'"
                class="ed-mini-badge ed-mini-badge--rascunho"
                title="Rascunho salvo"
            >
                R
            </span>
            <span
                v-if="
                    item.atividade_status === 'entregue' ||
                    item.avaliacao_status === 'entregue'
                "
                class="ed-mini-badge ed-mini-badge--entregue"
                title="Entregue"
            >
                E
            </span>
            <span
                v-if="temNota(item)"
                class="ed-mini-badge ed-mini-badge--nota tabular-nums"
                :title="tooltipNota(item)"
            >
                {{ notaExibida(item) }}
            </span>
        </div>
    </button>
</template>

<style scoped>
.ed-conteudo-linha {
    display: flex;
    align-items: center;
    gap: 8px;
    width: 100%;
    padding: 8px 10px;
    border-radius: 4px;
    border: 1px solid transparent;
    background: transparent;
    cursor: pointer;
    transition:
        background-color 140ms ease-out,
        border-color 140ms ease-out;
    text-align: left;
}

.ed-conteudo-linha:hover {
    background-color: var(--ed-surface-low);
    border-color: var(--ed-outline-variant);
}

.ed-conteudo-linha--ativa {
    background-color: var(--ed-secondary-container);
    border-color: var(--ed-secondary);
}

.ed-conteudo-linha--off {
    opacity: 0.55;
}

.ed-tipo-chip {
    font-size: 9px;
    line-height: 12px;
    padding: 2px 6px;
    border-radius: 2px;
    flex-shrink: 0;
}

.ed-tipo--material {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-tipo--atividade {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}

.ed-tipo--avaliacao {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.ed-linha-titulo {
    font-size: 12px;
    font-weight: 600;
    color: var(--ed-on-surface);
    flex: 1;
    min-width: 0;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.ed-badges {
    display: flex;
    align-items: center;
    gap: 4px;
    flex-shrink: 0;
}

.ed-mini-badge {
    font-family: var(--ed-font-mono);
    font-size: 9px;
    font-weight: 700;
    min-width: 18px;
    height: 18px;
    border-radius: 2px;
    display: inline-flex;
    align-items: center;
    justify-content: center;
}

.ed-mini-badge--ok {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}

.ed-mini-badge--agendado {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}

.ed-mini-badge--prazo {
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.ed-mini-badge--rascunho {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
    border: 1px solid var(--ed-outline-variant);
}

.ed-mini-badge--entregue {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-mini-badge--nota {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border: 1px solid var(--ed-secondary);
    padding: 0 6px;
}
</style>
