<script setup lang="ts">
import { subDays } from "date-fns";
import type { GestaoFaltasSolicitacao } from "~/composables/gestao_faltas/useGestaoFaltasAluno";

const props = defineProps<{
    items: GestaoFaltasSolicitacao[];
    type: "justificativa" | "atestado";
    formatDate: (value: string | Date | null | undefined) => string;
    formatDateTime: (value: string | null | undefined) => string;
    statusLabel: (value: string | null | undefined) => string;
    statusVariant: (value: string | null | undefined) => "success" | "warning" | "danger" | "neutral";
}>();

const emit = defineEmits<{ (event: "new"): void }>();

function interval(item: GestaoFaltasSolicitacao) {
    const start = props.formatDateTime(item.inicio_em);
    const end = props.formatDateTime(item.fim_em);
    return item.modalidade_atestado === "horas"
        ? `${start} → ${end}`
        : `${props.formatDate(item.inicio_em)} → ${props.formatDate(subDays(new Date(item.fim_em), 1))}`;
}
</script>

<template>
    <section class="gestao-solicitacoes">
        <div class="gestao-solicitacoes-toolbar">
            <div>
                <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">{{ type === "atestado" ? "ATESTADOS" : "JUSTIFICATIVAS" }}</span>
                <h2 class="ed-font-headline text-xl mt-1">Minhas solicitações</h2>
            </div>
            <button type="button" class="ed-btn-primary px-4 py-2.5" @click="emit('new')">
                <Icon name="ph:plus-bold" class="w-4 h-4" />
                Nova {{ type === "atestado" ? "atestado" : "justificativa" }}
            </button>
        </div>

        <div v-if="!items.length" class="ed-empty-state">
            <EdStatusPill label="NENHUMA SOLICITAÇÃO" variant="neutral" />
            <h3 class="mt-3 text-lg ed-font-headline">Ainda não há registros</h3>
            <p class="mt-1 text-sm" style="color: var(--ed-on-surface-variant)">Envie sua primeira solicitação pelo botão acima.</p>
        </div>

        <template v-else>
            <article v-for="item in items" :key="item.id" class="gestao-solicitacao-card">
                <div class="gestao-solicitacao-card-head">
                    <div class="min-w-0">
                        <div class="flex flex-wrap items-center gap-2">
                            <EdStatusPill :label="statusLabel(item.status)" :variant="statusVariant(item.status)" />
                            <span v-if="item.modalidade_atestado === 'horas'" class="ed-label-sm uppercase" style="color: var(--ed-secondary)">POR HORAS</span>
                        </div>
                        <p class="gestao-solicitacao-date">{{ interval(item) }}</p>
                    </div>
                    <span class="ed-label-sm uppercase" style="color: var(--ed-on-surface-variant)">ENVIADA {{ formatDate(item.criado_em) }}</span>
                </div>
                <p class="gestao-solicitacao-motive">{{ item.motivo }}</p>
                <div class="gestao-solicitacao-meta">
                    <span>{{ item.total_diario }} registro(s) do diário relacionado(s)</span>
                    <span v-if="item.arquivos.length">{{ item.arquivos.length }} anexo(s)</span>
                    <span v-if="item.observacao_admin">Observação: {{ item.observacao_admin }}</span>
                </div>
            </article>
        </template>
    </section>
</template>

<style scoped>
.ed-empty-state { display: flex; flex-direction: column; align-items: center; justify-content: center; min-height: 220px; padding: 32px 20px; text-align: center; border: 1px dashed var(--ed-outline-variant); }
.gestao-solicitacoes { display: flex; flex-direction: column; gap: 16px; min-height: 0; }
.gestao-solicitacoes-toolbar { display: flex; align-items: center; justify-content: space-between; gap: 16px; padding: 2px 0 8px; }
.gestao-solicitacoes-toolbar button { display: inline-flex; align-items: center; gap: 8px; }
.gestao-solicitacao-card { padding: 16px 18px; border: 1px solid var(--ed-outline-variant); border-radius: 4px; background: var(--ed-card-bg); }
.gestao-solicitacao-card-head { display: flex; justify-content: space-between; align-items: flex-start; gap: 16px; }
.gestao-solicitacao-date { margin-top: 10px; color: var(--ed-on-surface); font: 12px var(--ed-font-mono); }
.gestao-solicitacao-motive { margin-top: 14px; color: var(--ed-on-surface); line-height: 1.5; white-space: pre-wrap; }
.gestao-solicitacao-meta { display: flex; flex-wrap: wrap; gap: 12px 18px; margin-top: 14px; color: var(--ed-on-surface-variant); font-size: 12px; }
@media (max-width: 640px) { .gestao-solicitacoes-toolbar, .gestao-solicitacao-card-head { align-items: flex-start; flex-direction: column; } }
</style>
