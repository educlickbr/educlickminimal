<script setup lang="ts">
import { ref, watch, onMounted, onUnmounted } from "vue";
import UploadMini from "~/components/programacao_atividades/UploadMini.vue";

const props = defineProps<{
    item: any;
    submissao: any;
    perguntas: any[];
    respostas: any[];
    loading: boolean;
    saving: boolean;
    podeIniciar: boolean;
    tempoRestante: string;
    tempoRestanteSeg: number;
    timerAtivo: boolean;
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
    flagsAvaliacao?: { ambiente_seguro: boolean; autoavaliacao: boolean } | null;
}>();

const emit = defineEmits<{
    iniciar: [];
    finalizar: [];
    saida: [];
    "marcar-alternativa": [
        payload: { id_pergunta: string; id_resposta: string },
    ];
    "marcar-texto": [payload: { id_pergunta: string; texto: string }];
    "marcar-arquivo": [
        payload: { id_pergunta: string; id_arquivo: string | null },
    ];
}>();

// ── Modo prova (ambiente seguro) ───────────────────
const modoProva = ref(false);

function ativarModoProva() {
    if (!props.submissao || !props.flagsAvaliacao?.ambiente_seguro) return;
    modoProva.value = true;
    document.documentElement.requestFullscreen?.().catch(() => {});
}

function desativarModoProva() {
    if (!modoProva.value) return;
    modoProva.value = false;
    if (document.fullscreenElement) {
        document.exitFullscreen?.().catch(() => {});
    }
}

function onVisibilidade() {
    if (modoProva.value && document.hidden) {
        emit("saida");
    }
}

watch(
    () => props.submissao,
    (s) => {
        if (s) ativarModoProva();
        else desativarModoProva();
    },
    { immediate: true },
);

onMounted(() => {
    document.addEventListener("visibilitychange", onVisibilidade);
});

onUnmounted(() => {
    document.removeEventListener("visibilitychange", onVisibilidade);
    desativarModoProva();
});

function respostaDe(idPergunta: string) {
    return props.respostas.find((r: any) => r.id_pergunta === idPergunta);
}

function formatData(d: string | null): string {
    if (!d) return "";
    return new Date(d).toLocaleDateString("pt-BR", {
        day: "2-digit",
        month: "2-digit",
        year: "numeric",
    });
}

function formatarDataHora(iso: string): string {
    const d = new Date(iso);
    return (
        d.toLocaleDateString("pt-BR") +
        " às " +
        d.toLocaleTimeString("pt-BR", { hour: "2-digit", minute: "2-digit" })
    );
}
</script>

<template>
    <div
        class="flex flex-col gap-5 p-5 sm:p-6 overflow-y-auto ed-scrollbar flex-1 min-h-0"
    >
        <!-- ── Estado: não iniciada ────────────────────── -->
        <template v-if="!submissao">
            <div
                class="flex flex-col gap-1.5 pb-3 border-b"
                style="border-color: var(--ed-outline-variant)"
            >
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-secondary)"
                >
                    Avaliação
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
                    v-if="item.duracao_minutos"
                    :label="`${item.duracao_minutos} min`"
                    variant="neutral"
                />
                <EdStatusPill
                    v-if="item.tentativas_permitidas"
                    :label="`${item.tentativas_permitidas} tentativa(s)`"
                    variant="neutral"
                />
                <EdStatusPill
                    v-if="item.avaliacao_status === 'entregue'"
                    label="Entregue"
                    variant="success"
                />
                <EdStatusPill
                    v-if="
                        item.avaliacao_nota !== null &&
                        item.avaliacao_nota !== undefined
                    "
                    :label="`Nota: ${item.avaliacao_nota}`"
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

            <!-- Já entregue + Feedback do professor -->
            <template v-if="item.avaliacao_status === 'entregue'">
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
                        Avaliação entregue!
                    </span>
                    <span
                        v-if="
                            item.avaliacao_nota !== null &&
                            item.avaliacao_nota !== undefined
                        "
                        class="ed-nota-destaque tabular-nums"
                    >
                        Sua nota: {{ item.avaliacao_nota }}
                    </span>
                    <span
                        v-else
                        class="text-xs"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Aguardando correção
                    </span>
                    <button
                        v-if="podeIniciar"
                        type="button"
                        class="ed-btn-primary inline-flex items-center gap-2 px-5 py-2.5 mt-2 text-xs"
                        :disabled="loading"
                        @click="$emit('iniciar')"
                    >
                        <span
                            v-if="loading"
                            class="ed-btn-spinner"
                            aria-hidden="true"
                        />
                        <span>Tentar novamente</span>
                    </button>
                </div>

                <div
                    v-if="item.avaliacao_comentario"
                    class="ed-feedback-card"
                >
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
                        {{ item.avaliacao_comentario }}
                    </p>
                    <span
                        v-if="
                            item.avaliacao_corrigido_por_nome ||
                            item.avaliacao_corrigido_em
                        "
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Corrigido{{
                            item.avaliacao_corrigido_por_nome
                                ? " por " + item.avaliacao_corrigido_por_nome
                                : ""
                        }}{{
                            item.avaliacao_corrigido_em
                                ? " · " +
                                  formatarDataHora(item.avaliacao_corrigido_em)
                                : ""
                        }}
                    </span>
                </div>
            </template>

            <!-- Iniciar -->
            <div
                v-else-if="item.status_visibilidade === 'disponivel'"
                class="ed-iniciar-card"
            >
                <p
                    class="text-xs sm:text-sm leading-relaxed text-center max-w-md"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Ao iniciar, o cronômetro começa a contar. Suas respostas
                    serão enviadas automaticamente ao término do tempo.
                </p>
                <button
                    type="button"
                    class="ed-btn-primary inline-flex items-center gap-2 px-6 py-2.5 text-xs"
                    :disabled="loading"
                    @click="$emit('iniciar')"
                >
                    <span
                        v-if="loading"
                        class="ed-btn-spinner"
                        aria-hidden="true"
                    />
                    <span>{{
                        loading ? "Preparando..." : "Iniciar avaliação"
                    }}</span>
                </button>
            </div>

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
                    Avaliação indisponível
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
        </template>

        <!-- ── Estado: em andamento ────────────────────── -->
        <template v-else>
            <!-- Timer -->
            <div
                v-if="timerAtivo"
                class="ed-timer-bar"
                :class="{ 'ed-timer-bar--alert': tempoRestanteSeg <= 300 }"
            >
                <div class="flex items-center gap-2">
                    <Icon name="ph:clock-bold" class="w-4 h-4" />
                    <span class="ed-label-sm uppercase">Tempo restante</span>
                </div>
                <span class="text-sm font-bold tabular-nums">
                    {{ tempoRestante }}
                </span>
            </div>

            <!-- Perguntas -->
            <div
                v-for="(p, idx) in perguntas"
                :key="p.id_pergunta"
                class="ed-pergunta-card"
            >
                <div class="flex items-start justify-between gap-3">
                    <div class="flex items-center gap-2 min-w-0 flex-wrap">
                        <span class="ed-pergunta-num tabular-nums">
                            {{ idx + 1 }}
                        </span>
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{
                                p.tipo === "dissertativa"
                                    ? "Dissertativa"
                                    : "Múltipla escolha"
                            }}
                        </span>
                        <span
                            v-if="p.pontuacao > 0"
                            class="ed-label-sm uppercase tabular-nums"
                            style="color: var(--ed-secondary)"
                        >
                            {{ p.pontuacao }} pts
                        </span>
                    </div>
                    <span
                        v-if="p.obrigatoria"
                        class="ed-label-sm uppercase shrink-0"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        * obrigatória
                    </span>
                </div>

                <p
                    class="text-sm font-semibold leading-relaxed whitespace-pre-wrap"
                    style="color: var(--ed-on-surface)"
                >
                    {{ p.enunciado }}
                </p>

                <!-- Anexo da pergunta -->
                <button
                    v-if="p.id_arquivo"
                    type="button"
                    class="ed-btn-secondary self-start inline-flex items-center gap-1.5 px-3 py-1 text-xs"
                    title="Abrir anexo"
                    @click="
                        abrirArquivo(p.id_arquivo, {
                            recurso: 'pergunta',
                            recursoId: p.id_pergunta,
                        })
                    "
                >
                    <Icon name="ph:paperclip-bold" class="w-3.5 h-3.5" />
                    <span>Anexo</span>
                </button>

                <!-- Múltipla escolha -->
                <div
                    v-if="p.tipo === 'multipla_escolha'"
                    class="flex flex-col gap-2 mt-1"
                >
                    <div
                        v-for="alt in p.alternativas"
                        :key="alt.id_resposta_possivel"
                        class="flex items-stretch gap-1.5"
                    >
                        <button
                            type="button"
                            class="ed-alternativa flex-1"
                            :class="{
                                'ed-alternativa--selecionada':
                                    respostaDe(p.id_pergunta)
                                        ?.id_resposta_possivel ===
                                    alt.id_resposta_possivel,
                            }"
                            @click="
                                $emit('marcar-alternativa', {
                                    id_pergunta: p.id_pergunta,
                                    id_resposta: alt.id_resposta_possivel,
                                })
                            "
                        >
                            <span
                                class="ed-radio"
                                :class="{
                                    'ed-radio--on':
                                        respostaDe(p.id_pergunta)
                                            ?.id_resposta_possivel ===
                                        alt.id_resposta_possivel,
                                }"
                            >
                                <span
                                    v-if="
                                        respostaDe(p.id_pergunta)
                                            ?.id_resposta_possivel ===
                                        alt.id_resposta_possivel
                                    "
                                    class="ed-radio-dot"
                                />
                            </span>
                            <span class="ed-alternativa-texto">
                                {{ alt.texto }}
                            </span>
                        </button>
                        <button
                            v-if="alt.id_arquivo"
                            type="button"
                            class="ed-alternativa-anexo"
                            title="Abrir anexo"
                            @click="
                                abrirArquivo(alt.id_arquivo, {
                                    recurso: 'alternativa',
                                    recursoId: alt.id_resposta_possivel,
                                })
                            "
                        >
                            <Icon name="ph:paperclip-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </div>

                <!-- Dissertativa -->
                <div v-else class="flex flex-col gap-2 mt-1">
                    <textarea
                        :value="
                            respostaDe(p.id_pergunta)?.texto_resposta || ''
                        "
                        rows="3"
                        placeholder="Digite sua resposta..."
                        class="ed-input ed-textarea"
                        @input="
                            $emit('marcar-texto', {
                                id_pergunta: p.id_pergunta,
                                texto: ($event.target as HTMLTextAreaElement)
                                    .value,
                            })
                        "
                    />
                    <div class="flex items-center gap-2">
                        <UploadMini
                            :model-value="
                                respostaDe(p.id_pergunta)?.id_arquivo_envio ||
                                null
                            "
                            api-base="/api/minhas_atividades/arquivos"
                            @update:model-value="
                                (v: string | null) =>
                                    $emit('marcar-arquivo', {
                                        id_pergunta: p.id_pergunta,
                                        id_arquivo: v,
                                    })
                            "
                        />
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Anexar arquivo (opcional)
                        </span>
                    </div>
                </div>
            </div>

            <!-- Finalizar -->
            <div
                class="flex flex-wrap items-center justify-between gap-3 pt-3 border-t"
                style="border-color: var(--ed-outline-variant)"
            >
                <span
                    class="ed-label-sm uppercase tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ perguntas.length }} pergunta(s) · tentativa
                    {{ submissao.tentativa }}
                </span>
                <button
                    type="button"
                    class="ed-btn-primary inline-flex items-center gap-2 px-5 py-2.5 text-xs"
                    :disabled="saving"
                    @click="$emit('finalizar')"
                >
                    <span
                        v-if="saving"
                        class="ed-btn-spinner"
                        aria-hidden="true"
                    />
                    <span>{{
                        saving ? "Enviando..." : "Finalizar e entregar"
                    }}</span>
                </button>
            </div>
        </template>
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

.ed-iniciar-card {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 16px;
    padding: 36px 24px;
    border-radius: 4px;
    border: 1px solid var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ed-entregue-card,
.ed-bloqueado-card {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 8px;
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

.ed-nota-destaque {
    font-family: var(--ed-font-display);
    font-size: 15px;
    font-weight: 700;
    color: var(--ed-on-secondary-container);
    background-color: var(--ed-secondary-container);
    border: 1px solid var(--ed-secondary);
    padding: 4px 14px;
    border-radius: 2px;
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

.ed-timer-bar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 10px 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    position: sticky;
    top: 0;
    z-index: 5;
}

.ed-timer-bar--alert {
    border-color: var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.ed-pergunta-card {
    display: flex;
    flex-direction: column;
    gap: 10px;
    padding: 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-pergunta-num {
    width: 24px;
    height: 24px;
    border-radius: 2px;
    background-color: var(--ed-secondary-container);
    border: 1px solid var(--ed-secondary);
    color: var(--ed-on-secondary-container);
    font-family: var(--ed-font-mono);
    font-size: 11px;
    font-weight: 700;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-alternativa {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 10px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    cursor: pointer;
    transition:
        border-color 140ms ease-out,
        background-color 140ms ease-out;
    text-align: left;
}

.ed-alternativa:hover {
    border-color: var(--ed-secondary);
    background-color: var(--ed-surface-container);
}

.ed-alternativa--selecionada {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ed-radio {
    width: 18px;
    height: 18px;
    border-radius: 9999px;
    border: 2px solid var(--ed-outline);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
    transition: border-color 140ms ease-out;
}

.ed-radio--on {
    border-color: var(--ed-secondary);
}

.ed-radio-dot {
    width: 8px;
    height: 8px;
    border-radius: 9999px;
    background-color: var(--ed-secondary);
}

.ed-alternativa-texto {
    font-size: 13px;
    font-weight: 500;
    color: var(--ed-on-surface);
    flex: 1;
}

.ed-alternativa-anexo {
    width: 38px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    display: inline-flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
    transition:
        color 140ms ease-out,
        border-color 140ms ease-out,
        background-color 140ms ease-out;
}

.ed-alternativa-anexo:hover {
    color: var(--ed-secondary);
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ed-textarea {
    resize: vertical;
    min-height: 84px;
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
