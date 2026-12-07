<script setup lang="ts">
import { computed, ref } from "vue";
import { useMinhasAtividades } from "~/composables/programacao_atividades/useMinhasAtividades";
import { useToast } from "~/composables/useToast";
import ConteudoArvore from "~/components/minhas_atividades/ConteudoArvore.vue";
import ConteudoLista from "~/components/minhas_atividades/ConteudoLista.vue";
import VisaoToggle from "~/components/minhas_atividades/VisaoToggle.vue";
import ConteudoMaterial from "~/components/minhas_atividades/ConteudoMaterial.vue";
import ConteudoAtividade from "~/components/minhas_atividades/ConteudoAtividade.vue";
import ConteudoAvaliacao from "~/components/minhas_atividades/ConteudoAvaliacao.vue";

const props = defineProps<{
    ctx: ReturnType<typeof useMinhasAtividades>;
}>();

const toast = useToast();
const visaoAbertos = ref(false);
const filtrosMobileAbertos = ref(false);

const filtrosAtivosCount = computed(
    () =>
        (props.ctx.filtroTipo.value ? 1 : 0) +
        (props.ctx.filtroStatus.value ? 1 : 0),
);

function entrarNoCurso(p: any) {
    props.ctx.selecionarPrograma(p);
}

function selecionarDoDrawer(item: any) {
    props.ctx.selecionarConteudo(item);
    visaoAbertos.value = false;
}

function limparFiltros() {
    props.ctx.filtroTipo.value = null;
    props.ctx.filtroStatus.value = null;
}
</script>

<template>
    <div class="flex flex-col flex-1 min-h-0 min-w-0">
        <!-- ── Transição Estado 1 (Cursos) ⇄ Estado 2 (Curso Ativo) ── -->
        <Transition name="card-enter" mode="out-in">
            <!-- ── ESTADO 1: Lista de cursos ─────────────────── -->
            <div
                v-if="!ctx.programaSelecionado.value"
                key="lista-cursos"
                class="flex flex-col gap-5 flex-1 min-h-0 lg:overflow-y-auto ed-scrollbar pr-0.5"
            >
                <div
                    class="flex flex-wrap items-center justify-between gap-3 pb-3 border-b shrink-0"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex flex-col gap-0.5">
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-secondary)"
                        >
                            PORTAL DO ESTUDANTE
                        </span>
                        <h1
                            class="ed-font-headline text-lg sm:text-xl leading-tight"
                            style="color: var(--ed-on-surface)"
                        >
                            Meus cursos
                        </h1>
                    </div>
                    <span class="ed-count-pill ed-label-sm uppercase tabular-nums">
                        {{ ctx.programas.value.length }} curso(s)
                    </span>
                </div>

                <div
                    v-if="ctx.loadingProgramas.value"
                    class="flex flex-col items-center justify-center py-20 gap-3"
                >
                    <div class="ed-spinner" />
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Carregando...
                    </span>
                </div>

                <div
                    v-else-if="ctx.programas.value.length === 0"
                    class="ed-empty-box flex flex-col items-center justify-center py-20 px-6 gap-2 text-center"
                >
                    <Icon
                        name="ph:books-bold"
                        class="w-9 h-9 mb-1"
                        style="color: var(--ed-outline)"
                    />
                    <p
                        class="text-base font-semibold"
                        style="color: var(--ed-on-surface)"
                    >
                        Nenhum curso encontrado
                    </p>
                    <p
                        class="ed-label-sm uppercase mt-0.5"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Você ainda não tem matrículas ativas
                    </p>
                </div>

                <div
                    v-else
                    class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4"
                >
                    <button
                        v-for="p in ctx.programas.value"
                        :key="p.id_programa"
                        type="button"
                        class="ed-curso-card group"
                        @click="entrarNoCurso(p)"
                    >
                        <span class="ed-curso-accent" aria-hidden="true" />
                        <div class="ed-curso-avatar">
                            <Icon name="ph:student-bold" class="w-5 h-5" />
                        </div>
                        <div
                            class="flex flex-col items-start gap-1 text-left flex-1 min-w-0"
                        >
                            <span class="ed-curso-titulo">
                                {{ p.descricao }}
                            </span>
                            <span class="ed-curso-sub">
                                {{ p.nome_curso }}
                            </span>
                            <span
                                class="ed-curso-ciclos ed-label-sm uppercase tabular-nums"
                            >
                                {{ p.qtd_ciclos }} ciclo(s)
                            </span>
                        </div>
                        <Icon
                            name="ph:caret-right-bold"
                            class="ed-curso-arrow w-4 h-4 shrink-0"
                        />
                    </button>
                </div>
            </div>

            <!-- ── ESTADO 2: Contexto do curso ──────────────── -->
            <div
                v-else
                :key="ctx.programaSelecionado.value.id_programa"
                class="flex flex-col gap-3.5 flex-1 min-h-0 lg:overflow-hidden"
            >
                <!-- Topo: voltar + título + controles de visualização -->
                <div
                    class="flex flex-wrap items-center justify-between gap-3 pb-3 border-b shrink-0"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex items-center gap-3 min-w-0">
                        <button
                            type="button"
                            class="ed-back-btn"
                            title="Voltar para meus cursos"
                            @click="ctx.voltarParaCursos()"
                        >
                            <Icon
                                name="ph:caret-left-bold"
                                class="w-3.5 h-3.5"
                            />
                            <span>Cursos</span>
                        </button>
                        <div class="flex flex-col gap-0.5 min-w-0">
                            <h1
                                class="ed-font-headline text-base sm:text-lg leading-tight truncate"
                                style="color: var(--ed-on-surface)"
                            >
                                {{ ctx.programaSelecionado.value.descricao }}
                            </h1>
                            <span
                                class="ed-label-sm uppercase truncate"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ ctx.programaSelecionado.value.nome_curso }}
                            </span>
                        </div>
                    </div>

                    <div class="flex items-center gap-2 shrink-0">
                        <button
                            v-if="!ctx.conteudoAtivo.value"
                            type="button"
                            class="ed-filter-toggle sm:hidden ed-label-sm uppercase"
                            :class="{
                                'ed-filter-toggle--on':
                                    filtrosMobileAbertos ||
                                    filtrosAtivosCount > 0,
                            }"
                            @click="
                                filtrosMobileAbertos = !filtrosMobileAbertos
                            "
                        >
                            <Icon name="ph:funnel-bold" class="w-3.5 h-3.5" />
                            <span>
                                Filtros{{
                                    filtrosAtivosCount > 0
                                        ? ` (${filtrosAtivosCount})`
                                        : ""
                                }}
                            </span>
                        </button>

                        <VisaoToggle :ctx="ctx" />
                    </div>
                </div>

                <!-- Barra de filtros rápidos (Primeira Natureza — sempre acessível em #default) -->
                <div
                    v-if="!ctx.conteudoAtivo.value"
                    class="ed-filter-strip shrink-0"
                    :class="
                        filtrosMobileAbertos ? 'flex' : 'hidden sm:flex'
                    "
                >
                    <div class="flex flex-wrap items-center gap-1.5 min-w-0">
                        <span
                            class="ed-label-sm uppercase mr-1"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Tipo:
                        </span>
                        <button
                            type="button"
                            class="ed-chip-filter ed-label-sm uppercase"
                            :class="{
                                'ed-chip-filter--on':
                                    ctx.filtroTipo.value === null,
                            }"
                            @click="ctx.filtroTipo.value = null"
                        >
                            Todos
                        </button>
                        <button
                            type="button"
                            class="ed-chip-filter ed-label-sm uppercase tabular-nums"
                            :class="{
                                'ed-chip-filter--on':
                                    ctx.filtroTipo.value === 'material',
                            }"
                            @click="ctx.toggleFiltroTipo('material')"
                        >
                            Materiais ({{ ctx.resumo.value.por_tipo.material }})
                        </button>
                        <button
                            type="button"
                            class="ed-chip-filter ed-label-sm uppercase tabular-nums"
                            :class="{
                                'ed-chip-filter--on':
                                    ctx.filtroTipo.value === 'atividade',
                            }"
                            @click="ctx.toggleFiltroTipo('atividade')"
                        >
                            Atividades ({{
                                ctx.resumo.value.por_tipo.atividade
                            }})
                        </button>
                        <button
                            type="button"
                            class="ed-chip-filter ed-label-sm uppercase tabular-nums"
                            :class="{
                                'ed-chip-filter--on':
                                    ctx.filtroTipo.value === 'avaliacao',
                            }"
                            @click="ctx.toggleFiltroTipo('avaliacao')"
                        >
                            Avaliações ({{
                                ctx.resumo.value.por_tipo.avaliacao
                            }})
                        </button>
                    </div>

                    <div class="flex flex-wrap items-center gap-1.5 min-w-0">
                        <span
                            class="ed-label-sm uppercase mr-1"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Status:
                        </span>
                        <button
                            type="button"
                            class="ed-chip-filter ed-label-sm uppercase tabular-nums"
                            :class="{
                                'ed-chip-filter--on':
                                    ctx.filtroStatus.value === 'pendentes',
                            }"
                            @click="ctx.toggleFiltroStatus('pendentes')"
                        >
                            Pendentes ({{
                                ctx.resumo.value.por_status.pendentes
                            }})
                        </button>
                        <button
                            type="button"
                            class="ed-chip-filter ed-label-sm uppercase tabular-nums"
                            :class="{
                                'ed-chip-filter--on':
                                    ctx.filtroStatus.value === 'concluidos',
                            }"
                            @click="ctx.toggleFiltroStatus('concluidos')"
                        >
                            Concluídos ({{
                                ctx.resumo.value.por_status.concluidos
                            }})
                        </button>
                        <button
                            type="button"
                            class="ed-chip-filter ed-label-sm uppercase tabular-nums"
                            :class="{
                                'ed-chip-filter--on':
                                    ctx.filtroStatus.value === 'prazos',
                            }"
                            @click="ctx.toggleFiltroStatus('prazos')"
                        >
                            Prazo ≤7d ({{ ctx.resumo.value.por_status.prazos }})
                        </button>
                        <button
                            type="button"
                            class="ed-chip-filter ed-label-sm uppercase tabular-nums"
                            :class="{
                                'ed-chip-filter--on':
                                    ctx.filtroStatus.value === 'rascunhos',
                            }"
                            @click="ctx.toggleFiltroStatus('rascunhos')"
                        >
                            Rascunhos ({{
                                ctx.resumo.value.por_status.rascunhos
                            }})
                        </button>
                        <button
                            v-if="filtrosAtivosCount > 0"
                            type="button"
                            class="ed-chip-clear ed-label-sm uppercase"
                            @click="limparFiltros"
                        >
                            Limpar
                        </button>
                    </div>
                </div>

                <!-- Corpo split -->
                <div class="ed-lms-split flex gap-4 sm:gap-5 flex-1 min-h-0">
                    <!-- ══ SEM CONTEÚDO: visão central em tamanho grande ══ -->
                    <template v-if="!ctx.conteudoAtivo.value">
                        <Transition name="lms-view" mode="out-in">
                            <ConteudoArvore
                                v-if="ctx.visaoCentral.value === 'menu'"
                                key="visao-menu"
                                :ctx="ctx"
                                class="flex-1 min-h-0"
                            >
                                <template #header-right>
                                    <span
                                        class="ed-label-sm uppercase"
                                        style="
                                            color: var(--ed-on-surface-variant);
                                        "
                                    >
                                        Árvore do curso
                                    </span>
                                </template>
                            </ConteudoArvore>

                            <div
                                v-else
                                key="visao-resumo"
                                class="ed-panel-box flex-1 flex flex-col overflow-hidden relative min-h-0"
                            >
                                <div
                                    class="ed-panel-head px-4 py-3 border-b flex items-center justify-between gap-2 shrink-0"
                                >
                                    <span
                                        class="ed-label-sm uppercase"
                                        style="
                                            color: var(--ed-on-surface-variant);
                                        "
                                    >
                                        Resumo de conteúdos
                                    </span>
                                    <span
                                        class="ed-label-sm uppercase tabular-nums"
                                        style="color: var(--ed-secondary)"
                                    >
                                        {{ ctx.secoesLista.value.length }}
                                        seção(ões)
                                    </span>
                                </div>
                                <div
                                    v-if="ctx.loadingEstrutura.value"
                                    class="flex-1 flex flex-col items-center justify-center gap-3 py-12"
                                >
                                    <div class="ed-spinner" />
                                    <span
                                        class="ed-label-sm uppercase"
                                        style="
                                            color: var(--ed-on-surface-variant);
                                        "
                                    >
                                        Carregando...
                                    </span>
                                </div>
                                <div
                                    v-else
                                    class="flex-1 min-h-0 overflow-y-auto p-3 sm:p-4 ed-scrollbar"
                                >
                                    <ConteudoLista
                                        :secoes="ctx.secoesLista.value"
                                        :ativo-id="null"
                                        @abrir="ctx.selecionarConteudo($event)"
                                    />
                                </div>
                            </div>
                        </Transition>
                    </template>

                    <!-- ══ COM CONTEÚDO: visão recolhe à esquerda + conteúdo no centro ══ -->
                    <template v-else>
                        <!-- Visão recolhida (desktop apenas) -->
                        <ConteudoArvore
                            v-if="ctx.visaoCentral.value === 'menu'"
                            :ctx="ctx"
                            class="hidden lg:flex w-80 flex-shrink-0 min-h-0"
                        />
                        <div
                            v-else
                            class="hidden lg:flex w-80 flex-shrink-0 flex-col ed-panel-box overflow-hidden relative min-h-0"
                        >
                            <div
                                class="ed-panel-head px-4 py-3 border-b flex items-center justify-between gap-2 shrink-0"
                            >
                                <span
                                    class="ed-label-sm uppercase"
                                    style="
                                        color: var(--ed-on-surface-variant);
                                    "
                                >
                                    Resumo
                                </span>
                                <span
                                    class="ed-label-sm uppercase tabular-nums"
                                    style="color: var(--ed-secondary)"
                                >
                                    {{ ctx.secoesLista.value.length }}
                                </span>
                            </div>
                            <div
                                class="flex-1 min-h-0 overflow-y-auto p-3 ed-scrollbar"
                            >
                                <ConteudoLista
                                    :secoes="ctx.secoesLista.value"
                                    :ativo-id="
                                        ctx.conteudoAtivo.value?.id_conteudo ||
                                        null
                                    "
                                    @abrir="ctx.selecionarConteudo($event)"
                                />
                            </div>
                        </div>

                        <!-- Conteúdo no centro -->
                        <div
                            class="ed-panel-box flex-1 flex flex-col overflow-hidden relative min-w-0 min-h-0"
                        >
                            <div
                                class="ed-panel-head flex items-center justify-between gap-2 px-4 py-2.5 border-b shrink-0"
                            >
                                <button
                                    type="button"
                                    class="ed-back-btn ed-back-btn--compact"
                                    @click="ctx.voltarParaLista()"
                                >
                                    <Icon
                                        name="ph:caret-left-bold"
                                        class="w-3 h-3"
                                    />
                                    <span>Todos os conteúdos</span>
                                </button>

                                <div class="flex items-center gap-2 lg:hidden">
                                    <button
                                        type="button"
                                        class="ed-btn-secondary inline-flex items-center gap-1.5 px-3 py-1.5 text-xs"
                                        title="Navegar pelos conteúdos"
                                        @click="visaoAbertos = true"
                                    >
                                        <Icon
                                            name="ph:list-bold"
                                            class="w-3.5 h-3.5"
                                        />
                                        <span>Menu</span>
                                    </button>
                                </div>
                            </div>

                            <Transition name="lms-reader" mode="out-in">
                                <div
                                    :key="ctx.conteudoAtivo.value.id_conteudo"
                                    class="flex flex-col flex-1 min-h-0"
                                >
                                    <!-- Material -->
                                    <ConteudoMaterial
                                        v-if="
                                            ctx.conteudoAtivo.value.tipo ===
                                            'material'
                                        "
                                        :item="ctx.conteudoAtivo.value"
                                        :abrir-arquivo="ctx.abrirArquivo"
                                        @aberto="ctx.marcarMaterialVisto()"
                                    />

                                    <!-- Atividade -->
                                    <ConteudoAtividade
                                        v-else-if="
                                            ctx.conteudoAtivo.value.tipo ===
                                            'atividade'
                                        "
                                        :item="ctx.conteudoAtivo.value"
                                        :texto="ctx.textoAtividade.value"
                                        :arquivo="ctx.arquivoAtividade.value"
                                        :saving="ctx.savingAtividade.value"
                                        :pode-entregar="ctx.podeEntregar.value"
                                        :abrir-arquivo="ctx.abrirArquivo"
                                        @update:texto="
                                            ctx.textoAtividade.value = $event
                                        "
                                        @update:arquivo="
                                            ctx.arquivoAtividade.value = $event
                                        "
                                        @rascunho="
                                            ctx.salvarAtividade('rascunho')
                                        "
                                        @entregar="
                                            ctx.salvarAtividade('entregue')
                                        "
                                    />

                                    <!-- Avaliação -->
                                    <ConteudoAvaliacao
                                        v-else
                                        :item="ctx.conteudoAtivo.value"
                                        :submissao="ctx.submissaoAvaliacao.value"
                                        :perguntas="ctx.perguntasAvaliacao.value"
                                        :respostas="ctx.respostasAvaliacao.value"
                                        :loading="ctx.loadingAvaliacao.value"
                                        :saving="ctx.savingAvaliacao.value"
                                        :pode-iniciar="
                                            ctx.podeIniciarAvaliacao.value
                                        "
                                        :tempo-restante="ctx.tempoFormatado()"
                                        :tempo-restante-seg="
                                            ctx.tempoRestanteSeg.value
                                        "
                                        :timer-ativo="ctx.timerAtivo.value"
                                        :abrir-arquivo="ctx.abrirArquivo"
                                        :flags-avaliacao="
                                            ctx.flagsAvaliacao.value
                                        "
                                        @iniciar="ctx.iniciarAvaliacao()"
                                        @marcar-alternativa="
                                            ctx.marcarAlternativa(
                                                $event.id_pergunta,
                                                $event.id_resposta,
                                            )
                                        "
                                        @marcar-texto="
                                            ctx.marcarTexto(
                                                $event.id_pergunta,
                                                $event.texto,
                                            )
                                        "
                                        @marcar-arquivo="
                                            ctx.marcarArquivo(
                                                $event.id_pergunta,
                                                $event.id_arquivo,
                                            )
                                        "
                                        @saida="
                                            toast.showToast(
                                                'Você saiu da avaliação! Sua resposta continua salva.',
                                                { type: 'error' },
                                            )
                                        "
                                        @finalizar="ctx.finalizarAvaliacao()"
                                    />
                                </div>
                            </Transition>
                        </div>
                    </template>
                </div>
            </div>
        </Transition>

        <!-- Drawer mobile de navegação nos conteúdos (dentro de #default para herdar --ed-*) -->
        <div
            v-if="visaoAbertos"
            class="ed-drawer-overlay lg:hidden"
            @click="visaoAbertos = false"
        >
            <div class="ed-drawer-panel" @click.stop>
                <div class="ed-drawer-header">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-secondary)"
                    >
                        {{
                            ctx.visaoCentral.value === "menu"
                                ? "Menu de conteúdos"
                                : "Resumo de conteúdos"
                        }}
                    </span>
                    <button
                        type="button"
                        class="ed-icon-btn"
                        aria-label="Fechar"
                        @click="visaoAbertos = false"
                    >
                        <Icon name="ph:x-bold" class="w-4 h-4" />
                    </button>
                </div>
                <div class="flex-1 overflow-y-auto p-4 ed-scrollbar">
                    <div
                        v-if="ctx.visaoCentral.value === 'menu'"
                        class="flex flex-col h-full min-h-0"
                    >
                        <ConteudoArvore :ctx="ctx" class="flex-1 min-h-0" />
                    </div>
                    <ConteudoLista
                        v-else
                        :secoes="ctx.secoesLista.value"
                        :ativo-id="ctx.conteudoAtivo.value?.id_conteudo || null"
                        @abrir="selecionarDoDrawer($event)"
                    />
                </div>
            </div>
        </div>
    </div>
</template>

<style scoped>
.ed-count-pill {
    padding: 3px 10px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface);
}

.ed-empty-box {
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

/* ── Cards de curso ────────────────────────────── */
.ed-curso-card {
    position: relative;
    display: flex;
    align-items: center;
    gap: 14px;
    padding: 16px 18px 16px 20px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    cursor: pointer;
    overflow: hidden;
    text-align: left;
    transition:
        border-color 140ms ease-out,
        background-color 140ms ease-out;
}

.ed-curso-card:hover {
    border-color: var(--ed-secondary);
    background-color: var(--ed-surface-low);
}

.ed-curso-accent {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-secondary);
    opacity: 0;
    transition: opacity 140ms ease-out;
}

.ed-curso-card:hover .ed-curso-accent {
    opacity: 1;
}

.ed-curso-avatar {
    width: 40px;
    height: 40px;
    border-radius: 4px;
    background-color: var(--ed-secondary-container);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-secondary);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-curso-titulo {
    font-family: var(--ed-font-display);
    font-size: 14px;
    line-height: 19px;
    font-weight: 700;
    color: var(--ed-on-surface);
    width: 100%;
}

.ed-curso-sub {
    font-size: 12px;
    color: var(--ed-on-surface-variant);
    width: 100%;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.ed-curso-ciclos {
    padding: 2px 6px;
    border-radius: 2px;
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    margin-top: 2px;
}

.ed-curso-arrow {
    color: var(--ed-on-surface-variant);
    transition:
        color 140ms ease-out,
        transform 140ms ease-out;
}

.ed-curso-card:hover .ed-curso-arrow {
    color: var(--ed-secondary);
    transform: translateX(2px);
}

/* ── Botões voltar & filtros ───────────────────── */
.ed-back-btn {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 7px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
    font-family: var(--ed-font-mono);
    font-size: 11px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    cursor: pointer;
    flex-shrink: 0;
    transition:
        border-color 140ms ease-out,
        background-color 140ms ease-out,
        color 140ms ease-out;
}

.ed-back-btn:hover {
    color: var(--ed-secondary);
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ed-back-btn--compact {
    padding: 5px 10px;
}

.ed-filter-toggle {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 6px 10px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
    cursor: pointer;
}

.ed-filter-toggle--on {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-filter-strip {
    flex-direction: column;
    gap: 8px;
    padding: 10px 12px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
}

@media (min-width: 1280px) {
    .ed-filter-strip {
        flex-direction: row;
        align-items: center;
        justify-content: space-between;
    }
}

.ed-chip-filter {
    padding: 4px 9px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition:
        color 120ms ease-out,
        border-color 120ms ease-out,
        background-color 120ms ease-out;
}

.ed-chip-filter:hover {
    color: var(--ed-on-surface);
    border-color: var(--ed-border-strong);
}

.ed-chip-filter--on {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-color: var(--ed-secondary);
}

.ed-chip-clear {
    padding: 4px 8px;
    border-radius: 2px;
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    cursor: pointer;
}

/* ── Painéis split LMS ─────────────────────────── */
.ed-lms-split {
    min-height: 440px;
}

@media (max-width: 1023px) {
    .ed-lms-split {
        height: calc(100dvh - 250px);
        min-height: 400px;
    }
}

.ed-panel-box {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

.ed-panel-head {
    border-color: var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

/* ── Drawer mobile ─────────────────────────────── */
.ed-drawer-overlay {
    position: fixed;
    inset: 0;
    z-index: 60;
    background-color: var(--ed-overlay);
}

.ed-drawer-panel {
    position: absolute;
    right: 0;
    top: 0;
    bottom: 0;
    width: min(360px, 90vw);
    background-color: var(--ed-surface);
    border-left: 1px solid var(--ed-border-strong);
    display: flex;
    flex-direction: column;
    animation: edDrawerSlide 0.22s cubic-bezier(0.16, 1, 0.3, 1);
}

@keyframes edDrawerSlide {
    from {
        transform: translateX(100%);
    }
    to {
        transform: translateX(0);
    }
}

.ed-drawer-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 14px 16px;
    border-bottom: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-header-bg);
}

/* ── Transições preservadas do LMS ─────────────── */
.card-enter-enter-active,
.card-enter-leave-active {
    transition:
        opacity 0.22s ease,
        transform 0.22s cubic-bezier(0.16, 1, 0.3, 1);
}
.card-enter-enter-from {
    opacity: 0;
    transform: translateY(6px) scale(0.99);
}
.card-enter-leave-to {
    opacity: 0;
    transform: translateY(-4px) scale(1.01);
}

.lms-view-enter-active,
.lms-view-leave-active,
.lms-reader-enter-active,
.lms-reader-leave-active {
    transition:
        opacity 0.18s ease,
        transform 0.18s cubic-bezier(0.16, 1, 0.3, 1);
}
.lms-view-enter-from,
.lms-reader-enter-from {
    opacity: 0;
    transform: translateX(8px);
}
.lms-view-leave-to,
.lms-reader-leave-to {
    opacity: 0;
    transform: translateX(-8px);
}
</style>
