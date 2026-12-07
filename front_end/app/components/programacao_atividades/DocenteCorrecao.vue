<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
    detalhe: any;
    nota: string;
    comentario: string;
    saving: boolean;
    corrigivel: boolean;
    abrirArquivo: (id: string) => void;
}>();

const emit = defineEmits<{
    "update:nota": [value: string];
    "update:comentario": [value: string];
    salvar: [];
}>();

const nota = computed({
    get: () => props.nota,
    set: (v) => emit("update:nota", String(v)),
});

const comentario = computed({
    get: () => props.comentario,
    set: (v) => emit("update:comentario", String(v)),
});

const jaCorrigido = computed(() => {
    const n = props.detalhe?.nota;
    return n !== null && n !== undefined;
});

const corrigidoEm = computed<string | null>(
    () => props.detalhe?.corrigido_em || props.detalhe?.modificado_em || null,
);

const labelCorrigido = computed(() => {
    const parts = ["Corrigido"];
    if (props.detalhe?.corrigido_por_nome) {
        parts.push(`por ${props.detalhe.corrigido_por_nome}`);
    }
    if (corrigidoEm.value) {
        parts.push(`· ${formatarDataHora(corrigidoEm.value)}`);
    }
    return parts.join(" ");
});

const tooltipCorrigido = computed(() =>
    corrigidoEm.value
        ? `Corrigido por ${props.detalhe?.corrigido_por_nome || "—"} em ${formatarDataHora(corrigidoEm.value)}`
        : "Corrigido",
);

const notaVazia = computed(() => String(nota.value ?? "").trim() === "");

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
        v-if="detalhe"
        class="flex flex-col gap-4 p-5 sm:p-6 overflow-y-auto ed-scrollbar flex-1 min-h-0"
    >
        <!-- Header -->
        <div
            class="flex flex-col gap-1.5 pb-3 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <div class="flex items-center gap-2 flex-wrap">
                <span
                    class="ed-label-sm uppercase tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{
                        detalhe.tipo === "avaliacao"
                            ? "Avaliação"
                            : "Atividade"
                    }}
                    · tentativa {{ detalhe.tentativa }}
                </span>
                <EdStatusPill
                    v-if="!corrigivel"
                    label="Somente leitura"
                    variant="warning"
                />
                <EdStatusPill
                    v-if="jaCorrigido"
                    :label="labelCorrigido"
                    variant="success"
                    :title="tooltipCorrigido"
                />
                <EdStatusPill
                    v-if="jaCorrigido"
                    :label="`Nota: ${detalhe.nota}`"
                    variant="neutral"
                    :dot="false"
                />
            </div>

            <h2
                class="ed-font-headline text-lg sm:text-xl leading-snug"
                style="color: var(--ed-on-surface)"
            >
                {{ detalhe.titulo }}
            </h2>
            <p
                v-if="detalhe.nome"
                class="text-xs font-medium"
                style="color: var(--ed-on-surface-variant)"
            >
                {{ detalhe.nome }}
            </p>
        </div>

        <!-- Atividade -->
        <template v-if="detalhe.tipo === 'atividade'">
            <div class="card-bloco">
                <span class="card-titulo">Resposta do aluno</span>
                <p v-if="detalhe.texto_resposta" class="resposta-texto">
                    {{ detalhe.texto_resposta }}
                </p>
                <p
                    v-else
                    class="text-xs italic"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Sem texto — apenas arquivo (se houver)
                </p>
                <button
                    v-if="detalhe.id_arquivo_envio"
                    type="button"
                    class="ed-btn-primary self-start inline-flex items-center gap-2 px-4 py-2 text-xs"
                    @click="abrirArquivo(detalhe.id_arquivo_envio)"
                >
                    <Icon name="ph:file-arrow-down-bold" class="w-4 h-4" />
                    <span>Abrir arquivo enviado</span>
                </button>
                <p
                    v-else-if="!detalhe.texto_resposta"
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-outline)"
                >
                    Sem anexo
                </p>
            </div>
        </template>

        <!-- Avaliação com gabarito -->
        <template v-else>
            <div class="flex flex-col gap-3">
                <div
                    v-for="(p, idx) in (detalhe.perguntas as any[])"
                    :key="p.id_pergunta"
                    class="card-bloco"
                >
                    <div
                        class="flex items-center justify-between gap-2 pb-2 border-b"
                        style="border-color: var(--ed-outline-variant)"
                    >
                        <span class="card-titulo">
                            Pergunta {{ idx + 1 }}
                        </span>
                        <span
                            v-if="p.pontuacao"
                            class="ed-label-sm uppercase tabular-nums"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ p.pontuacao }} pt(s)
                        </span>
                    </div>

                    <p
                        class="text-sm font-semibold leading-relaxed"
                        style="color: var(--ed-on-surface)"
                    >
                        {{ p.enunciado }}
                    </p>

                    <!-- Alternativas -->
                    <div
                        v-if="p.alternativas && p.alternativas.length > 0"
                        class="flex flex-col gap-1.5 mt-1"
                    >
                        <div
                            v-for="alt in p.alternativas"
                            :key="alt.id_resposta_possivel"
                            class="alt-row"
                            :class="{
                                'alt-row--correta': alt.correta,
                                'alt-row--escolhida': alt.escolhida,
                            }"
                        >
                            <span
                                v-if="alt.correta"
                                class="alt-marca"
                                title="Correta"
                            >
                                ✓
                            </span>
                            <span
                                v-else-if="alt.escolhida"
                                class="alt-marca alt-marca--errada"
                                title="Escolhida pelo aluno"
                            >
                                ✕
                            </span>
                            <span v-else class="alt-marca" />
                            <span
                                class="alt-texto"
                                :class="{ 'alt-texto--correta': alt.correta }"
                            >
                                {{ alt.texto }}
                            </span>
                            <span v-if="alt.escolhida" class="alt-badge">
                                resposta do aluno
                            </span>
                        </div>
                    </div>

                    <!-- Dissertativa -->
                    <div v-else class="flex flex-col gap-1.5 mt-1">
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Resposta do aluno
                        </span>
                        <p v-if="p.resposta_texto" class="resposta-texto">
                            {{ p.resposta_texto }}
                        </p>
                        <p
                            v-else
                            class="text-xs italic"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Sem resposta
                        </p>
                    </div>
                </div>
            </div>
        </template>

        <!-- Form de correção -->
        <div
            class="card-bloco correcao-form"
            :class="{ 'correcao-form--leitura': !corrigivel }"
        >
            <span class="card-titulo" style="color: var(--ed-secondary)">
                Correção
            </span>
            <div class="grid grid-cols-1 md:grid-cols-2 gap-3">
                <div class="flex flex-col gap-1.5">
                    <label class="ed-label-sm uppercase ed-field-label">
                        Nota
                    </label>
                    <input
                        v-model="nota"
                        type="number"
                        min="0"
                        step="0.5"
                        placeholder="0.0"
                        class="ed-input tabular-nums"
                        :disabled="!corrigivel || saving"
                    />
                </div>
                <div class="flex flex-col gap-1.5">
                    <label class="ed-label-sm uppercase ed-field-label">
                        Comentário (opcional)
                    </label>
                    <textarea
                        v-model="comentario"
                        rows="2"
                        placeholder="Feedback para o aluno..."
                        class="ed-input ed-textarea"
                        :disabled="!corrigivel || saving"
                    />
                </div>
            </div>

            <div class="flex items-center gap-3 pt-1">
                <button
                    v-if="corrigivel"
                    type="button"
                    class="ed-btn-primary inline-flex items-center gap-2 px-5 py-2.5"
                    :disabled="saving || notaVazia"
                    @click="$emit('salvar')"
                >
                    <span v-if="saving" class="ed-btn-spinner" />
                    <span>
                        {{
                            saving
                                ? "Salvando..."
                                : jaCorrigido
                                  ? "Editar correção"
                                  : "Salvar correção"
                        }}
                    </span>
                </button>
                <span
                    v-else
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Apenas o criador do conteúdo pode corrigir
                </span>
            </div>
        </div>
    </div>
</template>

<style scoped>
.card-bloco {
    display: flex;
    flex-direction: column;
    gap: 10px;
    padding: 16px 18px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.card-titulo {
    font-family: var(--ed-font-mono);
    font-size: 11px;
    line-height: 14px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.07em;
    color: var(--ed-on-surface-variant);
}

.resposta-texto {
    font-size: 13px;
    font-weight: 500;
    color: var(--ed-on-surface);
    line-height: 1.6;
    white-space: pre-wrap;
    background-color: var(--ed-surface-lowest);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 10px 12px;
}

.alt-row {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 8px 10px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
}

.alt-row--correta {
    border-color: var(--ed-success);
    background-color: var(--ed-success-container);
}

.alt-row--escolhida:not(.alt-row--correta) {
    border-color: var(--ed-error);
    background-color: var(--ed-error-container);
}

.alt-marca {
    width: 18px;
    height: 18px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    display: flex;
    align-items: center;
    justify-content: center;
    font-family: var(--ed-font-mono);
    font-size: 10px;
    font-weight: 700;
    flex-shrink: 0;
}

.alt-row--correta .alt-marca {
    border-color: var(--ed-success);
    background-color: var(--ed-success);
    color: var(--ed-surface-lowest);
}

.alt-row--escolhida:not(.alt-row--correta) .alt-marca {
    border-color: var(--ed-error);
    background-color: var(--ed-error);
    color: var(--ed-surface-lowest);
}

.alt-texto {
    font-size: 13px;
    font-weight: 500;
    color: var(--ed-on-surface);
    flex: 1;
}

.alt-texto--correta {
    color: var(--ed-on-success-container);
    font-weight: 600;
}

.alt-row--escolhida:not(.alt-row--correta) .alt-texto {
    color: var(--ed-on-error-container);
}

.alt-badge {
    font-family: var(--ed-font-mono);
    font-size: 10px;
    line-height: 14px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    color: var(--ed-on-surface-variant);
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    padding: 2px 7px;
    border-radius: 2px;
    flex-shrink: 0;
}

.correcao-form {
    border-color: var(--ed-border-strong);
    background-color: var(--ed-card-bg);
}

.correcao-form--leitura {
    opacity: 0.65;
}

.ed-field-label {
    color: var(--ed-on-surface-variant);
}

.ed-input {
    width: 100%;
    padding: 9px 12px;
    border-radius: 4px !important;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-body);
    font-size: 13px;
    line-height: 18px;
    box-shadow: none !important;
    outline: none !important;
    transition: border-color 120ms ease-out;
}

.ed-input::placeholder {
    color: var(--ed-outline) !important;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
}

.ed-input:disabled {
    opacity: 0.55;
    cursor: not-allowed;
}

.ed-textarea {
    resize: vertical;
    font-family: var(--ed-font-body);
}

.ed-btn-spinner {
    width: 13px;
    height: 13px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edCorrecaoSpin 0.8s linear infinite;
}

@keyframes edCorrecaoSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
