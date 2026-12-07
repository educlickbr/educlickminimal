<script setup lang="ts">
import { computed } from "vue";
import { useDocenteEntregas } from "~/composables/programacao_atividades/useDocenteEntregas";
import DocenteConteudosLista from "~/components/programacao_atividades/DocenteConteudosLista.vue";
import DocenteEntregasLista from "~/components/programacao_atividades/DocenteEntregasLista.vue";
import DocenteCorrecao from "~/components/programacao_atividades/DocenteCorrecao.vue";

const props = defineProps<{
    ctx: ReturnType<typeof useDocenteEntregas>;
}>();

const classesColuna = computed(() => {
    if (!props.ctx.conteudoSelecionado.value) {
        return "flex w-full relative z-10";
    }
    if (props.ctx.entregaSelecionada.value) {
        return "hidden lg:flex absolute left-0 top-0 bottom-0 z-10 w-80 -translate-x-[105%] opacity-0 pointer-events-none";
    }
    return "hidden lg:flex w-80 flex-shrink-0 relative z-10";
});

const classesAlunos = computed(() => {
    if (!props.ctx.entregaSelecionada.value) {
        return "flex w-full";
    }
    return "hidden lg:flex w-80 flex-shrink-0";
});

const entregaCorrigida = computed(() => {
    const nota = props.ctx.entregaSelecionada.value?.nota;
    return nota !== null && nota !== undefined;
});

function tipoLabel(tipo: string): string {
    return tipo === "avaliacao" ? "Avaliação" : "Atividade";
}
</script>

<template>
    <div class="flex flex-col gap-4 flex-1 min-h-0">
        <!-- Header dinâmico por nível -->
        <header
            class="ed-entregas-header flex items-center gap-3 pb-3 border-b shrink-0"
        >
            <!-- Nível 1: conteúdos -->
            <template v-if="!ctx.conteudoSelecionado.value">
                <div class="flex flex-col gap-0.5 min-w-0">
                    <h1
                        class="ed-font-headline text-lg sm:text-xl leading-tight"
                        style="color: var(--ed-on-surface)"
                    >
                        Atividades e Entregas
                    </h1>
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Conteúdos com entregas para corrigir
                    </span>
                </div>
            </template>

            <!-- Nível 2: entregas do conteúdo -->
            <template v-else-if="!ctx.entregaSelecionada.value">
                <button
                    type="button"
                    class="ed-back-btn"
                    title="Voltar aos conteúdos"
                    @click="ctx.voltarParaConteudos()"
                >
                    <Icon name="ph:caret-left-bold" class="w-3.5 h-3.5" />
                    <span>Conteúdos</span>
                </button>
                <div class="flex flex-col gap-1 min-w-0">
                    <h1
                        class="ed-font-headline text-base sm:text-lg leading-tight truncate"
                        style="color: var(--ed-on-surface)"
                    >
                        {{ ctx.conteudoSelecionado.value.titulo }}
                    </h1>
                    <div class="flex flex-wrap items-center gap-2">
                        <span
                            class="ed-label-sm uppercase tabular-nums"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ tipoLabel(ctx.conteudoSelecionado.value.tipo) }} ·
                            {{ ctx.conteudoSelecionado.value.qtd_pendentes }}
                            pendente(s) de
                            {{ ctx.conteudoSelecionado.value.qtd_total }}
                        </span>
                        <EdStatusPill
                            v-if="!ctx.conteudoSelecionado.value.eh_meu"
                            label="Somente leitura"
                            variant="warning"
                        />
                    </div>
                </div>
            </template>

            <!-- Nível 3: correção -->
            <template v-else>
                <div class="flex flex-col gap-1 min-w-0">
                    <h1
                        class="ed-font-headline text-base sm:text-lg leading-tight truncate"
                        style="color: var(--ed-on-surface)"
                    >
                        {{ ctx.entregaSelecionada.value.aluno_nome }}
                    </h1>
                    <div class="flex flex-wrap items-center gap-2">
                        <span
                            class="ed-label-sm uppercase tabular-nums"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Tentativa {{ ctx.entregaSelecionada.value.tentativa }}
                        </span>
                        <EdStatusPill
                            :label="entregaCorrigida ? 'Corrigida' : 'Pendente'"
                            :variant="entregaCorrigida ? 'success' : 'warning'"
                        />
                    </div>
                </div>
            </template>
        </header>

        <!-- Corpo: lista + detalhe com recolhimento -->
        <div class="relative flex gap-4 sm:gap-5 flex-1 min-h-0 overflow-hidden">
            <div
                class="ed-panel-col flex-col overflow-hidden transition-all duration-300 ease-[cubic-bezier(0.16,1,0.3,1)]"
                :class="classesColuna"
            >
                <DocenteConteudosLista :ctx="ctx" />
            </div>

            <Transition name="painel-direita">
                <div
                    v-if="ctx.conteudoSelecionado.value"
                    class="flex gap-4 sm:gap-5 flex-1 min-w-0 min-h-0"
                >
                    <div
                        class="ed-panel-col flex-col overflow-hidden transition-all duration-300 ease-[cubic-bezier(0.16,1,0.3,1)]"
                        :class="classesAlunos"
                    >
                        <DocenteEntregasLista :ctx="ctx" />
                    </div>

                    <Transition name="correcao-in">
                        <div
                            v-if="ctx.entregaSelecionada.value"
                            class="ed-panel-col flex-1 flex flex-col min-w-0 min-h-0 overflow-hidden relative"
                        >
                            <div
                                class="flex items-center justify-between gap-3 px-3.5 py-2.5 border-b shrink-0"
                                style="
                                    border-color: var(--ed-outline-variant);
                                    background-color: var(--ed-surface-low);
                                "
                            >
                                <button
                                    type="button"
                                    class="ed-back-btn"
                                    title="Voltar para conteúdos e alunos"
                                    @click="ctx.voltarParaEntregas()"
                                >
                                    <Icon
                                        name="ph:caret-left-bold"
                                        class="w-3.5 h-3.5"
                                    />
                                    <span>Voltar</span>
                                </button>
                                <span
                                    class="ed-label-sm uppercase truncate"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    {{ ctx.conteudoSelecionado.value.titulo }}
                                </span>
                            </div>

                            <div
                                v-if="
                                    ctx.loadingDetalhe.value ||
                                    !ctx.detalhe.value
                                "
                                class="flex-1 flex flex-col items-center justify-center gap-3 p-6"
                            >
                                <div class="ed-spinner" />
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    Carregando entrega...
                                </span>
                            </div>

                            <DocenteCorrecao
                                v-else
                                :detalhe="ctx.detalhe.value"
                                :nota="ctx.notaCorrecao.value"
                                :comentario="ctx.comentarioCorrecao.value"
                                :saving="ctx.savingCorrecao.value"
                                :corrigivel="ctx.detalhe.value?.eh_meu === true"
                                :abrir-arquivo="ctx.abrirArquivo"
                                @update:nota="ctx.notaCorrecao.value = $event"
                                @update:comentario="
                                    ctx.comentarioCorrecao.value = $event
                                "
                                @salvar="ctx.salvarCorrecao()"
                            />
                        </div>
                    </Transition>
                </div>
            </Transition>
        </div>
    </div>
</template>

<style scoped>
.ed-entregas-header {
    border-color: var(--ed-outline-variant);
}

.ed-panel-col {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    min-height: 0;
}

.ed-back-btn {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 6px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface);
    font-family: var(--ed-font-mono);
    font-size: 11px;
    line-height: 14px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.06em;
    cursor: pointer;
    flex-shrink: 0;
    transition:
        border-color 120ms ease-out,
        background-color 120ms ease-out,
        color 120ms ease-out;
}

.ed-back-btn:hover {
    border-color: var(--ed-border-strong);
    background-color: var(--ed-surface-container);
    color: var(--ed-secondary);
}

.painel-direita-enter-active,
.painel-direita-leave-active {
    transition:
        transform 0.3s cubic-bezier(0.16, 1, 0.3, 1),
        opacity 0.3s ease;
}
.painel-direita-enter-from {
    transform: translateX(60px);
    opacity: 0;
}
.painel-direita-leave-to {
    transform: translateX(100%);
    opacity: 0;
}

.correcao-in-enter-active,
.correcao-in-leave-active {
    transition:
        transform 0.3s cubic-bezier(0.16, 1, 0.3, 1),
        opacity 0.3s ease;
}
.correcao-in-enter-from {
    transform: translateX(80px);
    opacity: 0;
}
.correcao-in-leave-to {
    transform: translateX(80px);
    opacity: 0;
}
</style>
