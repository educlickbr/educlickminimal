<script setup lang="ts">
import { computed } from "vue";
import type { ProcessosDetalhesContext } from "~/composables/processos/useProcessosDetalhes";

const props = defineProps<{ ctx: ProcessosDetalhesContext }>();
const {
    modelValue,
    loading,
    erro,
    dados,
    fileLinks,
    fileNames,
    activeTab,
    fechar,
    setActiveTab,
    isFileOrFoto,
    formatarResposta,
} = props.ctx;

function statusVariant(
    status: string | undefined,
): "success" | "warning" | "danger" | "neutral" {
    switch (status) {
        case "aprovado":
            return "success";
        case "reprovado":
            return "danger";
        case "pendente":
            return "warning";
        default:
            return "neutral";
    }
}

function statusLabel(status: string | undefined): string {
    switch (status) {
        case "aprovado":
            return "Aprovado";
        case "reprovado":
            return "Reprovado";
        case "pendente":
            return "Pendente";
        default:
            return "Em análise";
    }
}

const modalSubtitle = computed(() => {
    if (!dados.value) return "";
    return `${dados.value.inscricao?.usuario?.nome_completo || "—"} · ${dados.value.processo?.programa_nome || "—"}`;
});

const blocoTabs = computed(() =>
    (dados.value?.blocos || []).map((b: any, idx: number) => ({
        key: String(idx),
        label: String(b.bloco || `Bloco ${idx + 1}`),
    })),
);

function formatarRespostaSegura(valor: any): string {
    if (valor === null || valor === undefined || valor === "") return "—";
    const raw =
        typeof valor === "object" && !Array.isArray(valor)
            ? "resposta" in valor
                ? valor.resposta
                : valor
            : valor;
    if (raw === null || raw === undefined || raw === "") return "—";
    if (Array.isArray(raw)) {
        if (!raw.length) return "—";
        return raw
            .map((item) =>
                item !== null && typeof item === "object"
                    ? "resposta" in item
                        ? String(item.resposta ?? "—")
                        : JSON.stringify(item)
                    : String(item),
            )
            .join(", ");
    }
    if (typeof raw === "object") {
        return JSON.stringify(raw);
    }
    return formatarResposta(raw);
}
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        title="Detalhes da Inscrição"
        eyebrow="REGISTRO DE INSCRIÇÃO"
        :subtitle="modalSubtitle"
        size="lg"
        closeButtonClass="ds-modal-close-btn"
        @close="fechar"
    >
        <template #eyebrow-extra>
            <EdStatusPill
                v-if="dados?.inscricao?.status_candidatura"
                :label="`Candidatura: ${statusLabel(dados.inscricao.status_candidatura)}`"
                :variant="statusVariant(dados.inscricao.status_candidatura)"
            />
        </template>

        <!-- Loading -->
        <div v-if="loading" class="py-12 flex flex-col items-center gap-3">
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando formulário...
            </span>
        </div>

        <!-- Erro -->
        <div v-else-if="erro" class="py-12 text-center">
            <Icon
                name="ph:warning-circle-bold"
                class="w-10 h-10 mb-3 mx-auto"
                style="color: var(--ed-error)"
            />
            <p class="text-sm font-semibold" style="color: var(--ed-error)">
                {{ erro }}
            </p>
        </div>

        <!-- Conteúdo -->
        <template v-else-if="dados">
            <!-- 01 / Resumo do Candidato -->
            <section class="flex flex-col gap-3">
                <div class="ed-section-head">
                    <h3 class="ed-label-md uppercase">01 / DADOS DA INSCRIÇÃO</h3>
                    <span
                        v-if="dados.processo?.nome_processo"
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ dados.processo.nome_processo }}
                    </span>
                </div>

                <div class="ed-summary-grid grid grid-cols-1 sm:grid-cols-3">
                    <div class="ed-summary-cell">
                        <span class="ed-field-label ed-label-sm uppercase">
                            CANDIDATO
                        </span>
                        <span class="text-sm font-semibold">
                            {{ dados.inscricao?.usuario?.nome_completo || "—" }}
                        </span>
                        <span
                            class="text-xs break-all"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ dados.inscricao?.usuario?.email || "—" }}
                        </span>
                    </div>

                    <div class="ed-summary-cell">
                        <span class="ed-field-label ed-label-sm uppercase">
                            PROGRAMA
                        </span>
                        <span
                            class="ed-label-md uppercase"
                            style="color: var(--ed-secondary)"
                        >
                            {{ dados.processo?.programa_nome || "—" }}
                        </span>
                        <span
                            v-if="dados.inscricao?.tipo_candidatura"
                            class="text-xs uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ dados.inscricao.tipo_candidatura }}
                        </span>
                    </div>

                    <div class="ed-summary-cell">
                        <span class="ed-field-label ed-label-sm uppercase">
                            AVALIAÇÃO
                        </span>
                        <div
                            v-if="
                                dados.inscricao?.status_dados ||
                                dados.inscricao?.status_documentacao ||
                                dados.inscricao?.status_candidatura
                            "
                            class="flex flex-wrap gap-1.5 mt-1"
                        >
                            <EdStatusPill
                                v-if="dados.inscricao?.status_dados"
                                :label="`Dados: ${statusLabel(dados.inscricao.status_dados)}`"
                                :variant="statusVariant(dados.inscricao.status_dados)"
                            />
                            <EdStatusPill
                                v-if="dados.inscricao?.status_documentacao"
                                :label="`Docs: ${statusLabel(dados.inscricao.status_documentacao)}`"
                                :variant="statusVariant(dados.inscricao.status_documentacao)"
                            />
                            <EdStatusPill
                                v-if="dados.inscricao?.status_candidatura"
                                :label="`Cand: ${statusLabel(dados.inscricao.status_candidatura)}`"
                                :variant="statusVariant(dados.inscricao.status_candidatura)"
                            />
                        </div>
                        <div v-else class="mt-1">
                            <EdStatusPill label="Em análise" variant="neutral" />
                        </div>
                    </div>
                </div>
            </section>

            <!-- 02 / Respostas do Formulário -->
            <section class="flex flex-col gap-4">
                <div class="ed-section-head">
                    <h3 class="ed-label-md uppercase">
                        02 / FORMULÁRIO DE INSCRIÇÃO
                    </h3>
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ dados.blocos?.length || 0 }} BLOCO(S)
                    </span>
                </div>

                <template v-if="dados.blocos?.length">
                    <EdTabs
                        v-if="dados.blocos.length > 1"
                        :modelValue="String(activeTab)"
                        :options="blocoTabs"
                        ariaLabel="Blocos do formulário"
                        compact
                        @update:modelValue="(k) => setActiveTab(Number(k))"
                    />

                    <template v-for="(bloco, i) in dados.blocos" :key="i">
                        <div
                            v-show="activeTab === i"
                            class="grid grid-cols-1 md:grid-cols-2 gap-4"
                        >
                            <div
                                v-for="pergunta in bloco.perguntas"
                                :key="pergunta.pergunta_id"
                                class="ed-answer-box"
                            >
                                <span
                                    class="ed-field-label ed-label-sm uppercase"
                                >
                                    {{ pergunta.label }}
                                </span>

                                <template
                                    v-if="isFileOrFoto(pergunta.tipo_pergunta)"
                                >
                                    <div
                                        v-if="fileLinks[pergunta.pergunta_id]"
                                        class="flex items-center gap-3 mt-1"
                                    >
                                        <img
                                            v-if="
                                                pergunta.tipo_pergunta ===
                                                'foto'
                                            "
                                            :src="
                                                fileLinks[pergunta.pergunta_id]
                                            "
                                            alt="Anexo"
                                            class="w-12 h-12 rounded-sm object-cover border"
                                            style="
                                                border-color: var(
                                                    --ed-outline-variant
                                                );
                                            "
                                        />
                                        <a
                                            :href="
                                                fileLinks[pergunta.pergunta_id]
                                            "
                                            target="_blank"
                                            rel="noopener noreferrer"
                                            class="text-xs font-semibold hover:underline truncate"
                                            style="color: var(--ed-secondary)"
                                        >
                                            {{
                                                fileNames[
                                                    pergunta.pergunta_id
                                                ] || "Visualizar anexo"
                                            }}
                                        </a>
                                    </div>
                                    <span
                                        v-else
                                        class="text-xs"
                                        style="color: var(--ed-outline)"
                                    >
                                        Não anexado
                                    </span>
                                </template>

                                <span
                                    v-else
                                    class="text-sm font-medium break-words"
                                >
                                    {{
                                        formatarRespostaSegura(
                                            dados.respostas?.[
                                                pergunta.pergunta_id
                                            ],
                                        )
                                    }}
                                </span>
                            </div>
                        </div>
                    </template>
                </template>

                <div v-else class="ed-empty-form">
                    <Icon
                        name="ph:clipboard-text-light"
                        class="w-8 h-8 mb-2 mx-auto"
                        style="color: var(--ed-outline)"
                    />
                    <p
                        class="text-xs"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Nenhum formulário configurado para este processo.
                    </p>
                </div>
            </section>
        </template>

        <template #footer>
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                EDUCLICK • PROCESSOS
            </span>
            <button
                type="button"
                class="ed-btn-secondary px-5 py-2"
                @click="fechar"
            >
                Fechar
            </button>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-section-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding-bottom: 8px;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-summary-grid {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    overflow: hidden;
}

.ed-summary-cell {
    padding: 14px 16px;
    display: flex;
    flex-direction: column;
    gap: 4px;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-summary-cell:last-child {
    border-bottom: none;
}

@media (min-width: 640px) {
    .ed-summary-cell {
        border-bottom: none;
        border-right: 1px solid var(--ed-outline-variant);
    }
    .ed-summary-cell:last-child {
        border-right: none;
    }
}

.ed-field-label {
    color: var(--ed-on-surface-variant);
}

.ed-answer-box {
    padding: 12px 14px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    display: flex;
    flex-direction: column;
    gap: 4px;
}

.ed-empty-form {
    padding: 36px 20px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    text-align: center;
}
</style>
