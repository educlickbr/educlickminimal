<script setup lang="ts">
import { computed } from "vue";
import UploadMini from "~/components/programacao_atividades/UploadMini.vue";

const props = defineProps<{
    item: any;
    texto: string;
    arquivo: string | null;
    saving: boolean;
    podeEntregar: boolean;
    abrirArquivo: (
        id: string,
        contexto?: {
            recurso:
                | "conteudo"
                | "atividade"
                | "avaliacao"
                | "pergunta"
                | "alternativa";
            recursoId: string;
        },
    ) => void;
}>();

const emit = defineEmits<{
    "update:texto": [value: string];
    "update:arquivo": [value: string | null];
    rascunho: [];
    entregar: [];
}>();

const texto = computed({
    get: () => props.texto,
    set: (v) => emit("update:texto", v),
});

const arquivo = computed({
    get: () => props.arquivo,
    set: (v) => emit("update:arquivo", v),
});

const temNota = computed(
    () =>
        props.item.atividade_nota !== null &&
        props.item.atividade_nota !== undefined,
);

function formatarDataHora(iso: string): string {
    const d = new Date(iso);
    return (
        d.toLocaleDateString("pt-BR") +
        " às " +
        d.toLocaleTimeString("pt-BR", { hour: "2-digit", minute: "2-digit" })
    );
}

function formatData(d: string | null): string {
    if (!d) return "";
    return new Date(d).toLocaleDateString("pt-BR", {
        day: "2-digit",
        month: "2-digit",
        year: "numeric",
    });
}
</script>

<template>
    <div
        class="flex flex-col gap-5 p-5 sm:p-6 overflow-y-auto ed-scrollbar flex-1 min-h-0"
    >
        <!-- Cabeçalho -->
        <div
            class="flex flex-col gap-1.5 pb-3 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-secondary)"
            >
                Atividade
            </span>
            <h2
                class="ed-font-headline text-lg sm:text-xl leading-snug"
                style="color: var(--ed-on-surface)"
            >
                {{ item.titulo }}
            </h2>
            <p
                v-if="item.descricao"
                class="text-xs sm:text-sm leading-relaxed whitespace-pre-wrap mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                {{ item.descricao }}
            </p>
        </div>

        <!-- Status -->
        <div class="flex gap-2 flex-wrap">
            <EdStatusPill
                v-if="item.status_visibilidade === 'agendado'"
                :label="`Disponível a partir de ${formatData(item.data_disponivel)}`"
                variant="warning"
            />
            <EdStatusPill
                v-if="item.status_visibilidade === 'prazo_encerrado'"
                :label="`Prazo encerrado em ${formatData(item.data_entrega_limite)}`"
                variant="danger"
            />
            <EdStatusPill
                v-if="
                    item.data_entrega_limite &&
                    item.status_visibilidade === 'disponivel'
                "
                :label="`Prazo: ${formatData(item.data_entrega_limite)}`"
                variant="neutral"
            />
            <EdStatusPill
                v-if="item.atividade_status === 'rascunho'"
                label="Rascunho salvo"
                variant="neutral"
            />
            <EdStatusPill
                v-if="item.atividade_status === 'entregue'"
                label="Entregue"
                variant="success"
            />
            <EdStatusPill
                v-if="temNota"
                :label="`Nota: ${item.atividade_nota}`"
                variant="success"
            />
        </div>

        <!-- Arquivo de referência -->
        <div v-if="item.id_arquivo" class="ed-file-card">
            <div class="ed-file-icon">
                <Icon
                    name="ph:file-text-bold"
                    class="w-5 h-5"
                    style="color: var(--ed-secondary)"
                />
            </div>
            <div class="flex flex-col gap-0.5 flex-1 min-w-0">
                <span
                    class="text-xs sm:text-sm font-semibold"
                    style="color: var(--ed-on-surface)"
                >
                    Arquivo de referência
                </span>
                <span
                    class="text-xs"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Clique para abrir
                </span>
            </div>
            <button
                type="button"
                class="ed-btn-primary px-4 py-2 text-xs shrink-0"
                @click="
                    abrirArquivo(item.id_arquivo, {
                        recurso: 'conteudo',
                        recursoId: item.id_conteudo,
                    })
                "
            >
                Abrir
            </button>
        </div>

        <!-- Form de entrega -->
        <template
            v-if="
                item.status_visibilidade === 'disponivel' &&
                item.atividade_status !== 'entregue'
            "
        >
            <div class="flex flex-col gap-1.5">
                <label
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Sua resposta
                </label>
                <textarea
                    v-model="texto"
                    rows="4"
                    placeholder="Escreva sua resposta aqui..."
                    class="ed-input ed-textarea"
                    :disabled="saving"
                />
            </div>

            <div class="flex flex-col gap-1.5">
                <label
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Anexar arquivo (opcional)
                </label>
                <UploadMini
                    v-model="arquivo"
                    api-base="/api/minhas_atividades/arquivos"
                />
            </div>

            <div class="flex flex-wrap items-center gap-3 pt-2">
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2.5 text-xs"
                    :disabled="saving"
                    @click="$emit('rascunho')"
                >
                    Salvar rascunho
                </button>
                <button
                    type="button"
                    class="ed-btn-primary inline-flex items-center gap-2 px-5 py-2.5 text-xs"
                    :disabled="saving || !podeEntregar"
                    @click="$emit('entregar')"
                >
                    <span
                        v-if="saving"
                        class="ed-btn-spinner"
                        aria-hidden="true"
                    />
                    <span>{{ saving ? "Enviando..." : "Entregar" }}</span>
                </button>
            </div>
        </template>

        <!-- Já entregue + Feedback do professor -->
        <template v-else-if="item.atividade_status === 'entregue'">
            <div class="ed-entregue-card">
                <Icon
                    name="ph:check-circle-bold"
                    class="w-7 h-7"
                    style="color: var(--ed-success)"
                />
                <span
                    class="ed-font-headline text-base"
                    style="color: var(--ed-on-surface)"
                >
                    Atividade entregue!
                </span>
                <span
                    class="text-xs"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{
                        temNota
                            ? "Corrigida pelo professor"
                            : "Aguardando correção do professor"
                    }}
                </span>
            </div>

            <div v-if="item.atividade_comentario" class="ed-feedback-card">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-secondary)"
                >
                    Feedback do professor
                </span>
                <p
                    class="text-xs sm:text-sm leading-relaxed whitespace-pre-wrap"
                    style="color: var(--ed-on-surface)"
                >
                    {{ item.atividade_comentario }}
                </p>
                <span
                    v-if="
                        item.atividade_corrigido_por_nome ||
                        item.atividade_corrigido_em
                    "
                    class="ed-label-sm uppercase tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Corrigido{{
                        item.atividade_corrigido_por_nome
                            ? " por " + item.atividade_corrigido_por_nome
                            : ""
                    }}{{
                        item.atividade_corrigido_em
                            ? " · " +
                              formatarDataHora(item.atividade_corrigido_em)
                            : ""
                    }}
                </span>
            </div>
        </template>

        <!-- Bloqueado -->
        <div v-else class="ed-bloqueado-card">
            <Icon
                name="ph:lock-bold"
                class="w-7 h-7"
                style="color: var(--ed-outline)"
            />
            <span
                class="ed-font-headline text-base"
                style="color: var(--ed-on-surface)"
            >
                Atividade indisponível
            </span>
            <span
                v-if="item.status_visibilidade === 'agendado'"
                class="text-xs"
                style="color: var(--ed-on-surface-variant)"
            >
                Disponível a partir de {{ formatData(item.data_disponivel) }}
            </span>
            <span
                v-else
                class="text-xs"
                style="color: var(--ed-on-surface-variant)"
            >
                Prazo encerrado
            </span>
        </div>
    </div>
</template>

<style scoped>
.ed-file-card {
    display: flex;
    align-items: center;
    gap: 14px;
    padding: 14px 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-file-icon {
    width: 40px;
    height: 40px;
    border-radius: 4px;
    background-color: var(--ed-secondary-container);
    border: 1px solid var(--ed-outline-variant);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-textarea {
    resize: vertical;
    min-height: 96px;
}

.ed-entregue-card,
.ed-bloqueado-card {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 6px;
    padding: 40px 24px;
    border-radius: 4px;
    text-align: center;
}

.ed-entregue-card {
    border: 1px solid var(--ed-success);
    background-color: var(--ed-success-container);
}

.ed-bloqueado-card {
    border: 1px dashed var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-feedback-card {
    display: flex;
    flex-direction: column;
    gap: 6px;
    padding: 14px 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid currentColor;
    border-top-color: transparent;
    animation: edBtnSpin 0.75s linear infinite;
}

@keyframes edBtnSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
