<script setup lang="ts">
import type { UseDocentesListaReturn } from "~/composables/docentes/useDocentesLista";
import { useDocentesAcoes } from "~/composables/docentes/useDocentesAcoes";

const props = defineProps<{
    ctx: UseDocentesListaReturn;
    idEntidade: string;
}>();

const emit = defineEmits<{
    (e: "novo-docente"): void;
    (e: "editar-docente", docente: any): void;
    (e: "editar-vinculos", docente: any): void;
}>();

const {
    showCodigoModal,
    codigoGerado,
    codigoExpira,
    codigoDocenteNome,
    codigoError,
    showLinkModal,
    generatedLink,
    generatingLink,
    linkError,
    linkCopied,
    linkEmail,
    linkNome,
    showLinkForm,
    inviteSent,
    convidando,
    convidarDocente,
    gerarLink,
    confirmarGerarLink,
    copiarLink,
    editandoValor,
    editValorInput,
    formatarValor,
    iniciarEdicaoValor,
    salvarValor,
} = useDocentesAcoes(() => props.idEntidade, props.ctx);

defineExpose({
    gerarLink,
    generatingLink,
});

function onBuscaInput(e: Event) {
    const value = (e.target as HTMLInputElement).value;
    props.ctx.buscar(value);
}

async function handleToggle(docente: any) {
    await props.ctx.toggleDocente(docente.id, !docente.ativo);
}

function formatDate(d: string) {
    if (!d) return "—";
    return new Date(d).toLocaleDateString("pt-BR");
}

function mudarPagina(p: number) {
    props.ctx.irParaPagina(p);
    void props.ctx.fetchDocentes();
}
</script>

<template>
    <div class="flex flex-col gap-5 flex-1">
        <!-- Toolbar / Section Header -->
        <div
            class="flex items-center justify-between gap-3 pb-3 border-b flex-wrap"
            style="border-color: var(--ed-outline-variant)"
        >
            <div class="flex items-center gap-3 flex-wrap">
                <span
                    class="ed-label-md uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Docentes cadastrados
                </span>
                <span
                    class="ed-label-sm uppercase tabular-nums"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ ctx.total.value }} DOCENTE(S)
                </span>
            </div>

            <div class="flex items-center gap-2 flex-wrap">
                <button
                    type="button"
                    class="ed-btn-secondary inline-flex items-center gap-1.5 px-3.5 py-2 text-xs sm:text-sm"
                    :disabled="generatingLink"
                    @click="gerarLink"
                >
                    <Icon name="ph:link-bold" class="w-3.5 h-3.5" />
                    <span>Gerar Link de Autocadastro</span>
                </button>
                <button
                    type="button"
                    class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                    @click="emit('novo-docente')"
                >
                    <Icon name="ph:user-plus-bold" class="w-3.5 h-3.5" />
                    <span>Cadastrar Docente</span>
                </button>
            </div>
        </div>

        <!-- Search Bar -->
        <section aria-label="Buscar docentes" class="ed-filter-box shrink-0">
            <label class="relative flex items-center w-full">
                <Icon
                    name="ph:magnifying-glass-bold"
                    class="ed-search-icon w-4 h-4"
                />
                <input
                    type="search"
                    placeholder="Buscar por nome ou email..."
                    aria-label="Buscar por nome ou email"
                    class="ed-search-input"
                    @input="onBuscaInput"
                />
            </label>
        </section>

        <!-- Loading -->
        <div
            v-if="ctx.loading.value"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando docentes...
            </span>
        </div>

        <!-- Empty -->
        <div v-else-if="ctx.docentes.value.length === 0" class="ed-empty-box">
            <Icon
                name="ph:chalkboard-teacher-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhum docente cadastrado</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Cadastre docentes manualmente ou aguarde inscrições em editais
            </p>
        </div>

        <!-- Cards -->
        <div v-else class="grid grid-cols-1 lg:grid-cols-2 gap-4">
            <article
                v-for="docente in ctx.docentes.value"
                :key="docente.id"
                class="ed-card"
            >
                <header
                    class="flex items-start justify-between gap-3 pb-3 border-b"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex items-start gap-3.5 min-w-0 flex-1">
                        <div class="ed-avatar">
                            {{ (docente.nome_completo || "?")[0].toUpperCase() }}
                        </div>

                        <div class="flex flex-col gap-1 min-w-0 flex-1">
                            <div class="flex items-center gap-2 flex-wrap">
                                <h3 class="text-base font-semibold truncate">
                                    {{ docente.nome_completo || "—" }}
                                </h3>
                                <EdStatusPill
                                    :label="docente.ativo ? 'Ativo' : 'Inativo'"
                                    :variant="
                                        docente.ativo ? 'success' : 'neutral'
                                    "
                                />
                                <EdStatusPill
                                    v-if="!docente.tem_conta"
                                    label="Aguardando Conta"
                                    variant="warning"
                                />
                            </div>
                            <p
                                class="text-xs truncate"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ docente.email || "—" }}
                            </p>
                        </div>
                    </div>

                    <div class="flex items-center gap-1 shrink-0">
                        <button
                            v-if="!docente.tem_conta"
                            type="button"
                            class="ed-mini-btn ed-mini-btn--warn"
                            :disabled="convidando === docente.id"
                            title="Enviar convite para criar conta"
                            aria-label="Enviar convite para criar conta"
                            @click="convidarDocente(docente)"
                        >
                            <div
                                v-if="convidando === docente.id"
                                class="ed-btn-spinner"
                            />
                            <Icon
                                v-else
                                name="ph:envelope-bold"
                                class="w-3.5 h-3.5"
                            />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Editar dados"
                            aria-label="Editar dados"
                            @click="emit('editar-docente', docente)"
                        >
                            <Icon name="ph:pencil-simple-bold" class="w-3.5 h-3.5" />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Vínculos"
                            aria-label="Vínculos"
                            @click="emit('editar-vinculos', docente)"
                        >
                            <Icon name="ph:link-bold" class="w-3.5 h-3.5" />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn"
                            :class="{ 'ed-mini-btn--danger': docente.ativo }"
                            :title="docente.ativo ? 'Desativar' : 'Ativar'"
                            :aria-label="
                                docente.ativo ? 'Desativar docente' : 'Ativar docente'
                            "
                            @click="handleToggle(docente)"
                        >
                            <Icon
                                :name="
                                    docente.ativo
                                        ? 'ph:prohibit-bold'
                                        : 'ph:check-circle-bold'
                                "
                                class="w-3.5 h-3.5"
                            />
                        </button>
                    </div>
                </header>

                <footer class="flex items-center gap-3 flex-wrap">
                    <span
                        class="ed-label-sm uppercase tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Cadastro: {{ formatDate(docente.criado_em) }}
                    </span>

                    <span style="color: var(--ed-outline-variant)">•</span>

                    <!-- Valor Hora/Aula -->
                    <div class="flex items-center gap-1.5">
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Hora/aula:
                        </span>
                        <input
                            v-if="editandoValor === docente.id"
                            v-model="editValorInput"
                            type="text"
                            placeholder="0,00"
                            aria-label="Editar valor hora/aula"
                            class="ed-inline-valor-input tabular-nums"
                            autofocus
                            @keyup.enter="salvarValor(docente.id)"
                            @keyup.escape="editandoValor = null"
                            @blur="salvarValor(docente.id)"
                        />
                        <button
                            v-else
                            type="button"
                            class="ed-inline-valor-btn ed-label-sm uppercase tabular-nums"
                            title="Clique para editar"
                            @click="iniciarEdicaoValor(docente)"
                        >
                            {{ formatarValor(docente.valor_hora_aula) }}
                        </button>
                    </div>

                    <template v-if="docente.componentes?.length > 0">
                        <span style="color: var(--ed-outline-variant)">•</span>
                        <span
                            class="ed-label-sm uppercase truncate max-w-[260px]"
                            style="color: var(--ed-secondary)"
                        >
                            {{
                                docente.componentes
                                    .map(
                                        (c: any) =>
                                            c.nome_componente || c.nome || c,
                                    )
                                    .join(", ")
                            }}
                        </span>
                    </template>
                </footer>
            </article>
        </div>

        <!-- Paginação -->
        <EdPagination
            v-if="ctx.totalPaginas.value > 1 && !ctx.loading.value"
            :pagina="ctx.pagina.value"
            :totalPaginas="ctx.totalPaginas.value"
            @change="mudarPagina"
        />

        <!-- Modal: Informar Email para Convite -->
        <EdModal
            :modelValue="showLinkForm"
            title="Enviar Convite"
            eyebrow="CONVITE DE DOCENTE"
            subtitle="Informe os dados para enviar o link"
            size="sm"
            closeButtonClass="ds-modal-close-btn"
            @update:modelValue="showLinkForm = $event"
        >
            <div class="flex flex-col gap-4">
                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        EMAIL DO DOCENTE
                    </span>
                    <input
                        v-model="linkEmail"
                        type="email"
                        placeholder="docente@email.com"
                        class="ed-input"
                    />
                </label>

                <label class="ed-field-group">
                    <span class="ed-field-label ed-label-sm uppercase">
                        NOME DO DOCENTE
                    </span>
                    <input
                        v-model="linkNome"
                        type="text"
                        placeholder="Nome completo"
                        class="ed-input"
                    />
                </label>

                <p
                    class="text-xs leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Se informar o email, o link será enviado automaticamente. Se
                    deixar em branco, só gera o link para copiar.
                </p>

                <div v-if="linkError" class="ed-alert-error ed-label-sm">
                    {{ linkError }}
                </div>
            </div>

            <template #footer>
                <div class="flex items-center justify-end gap-2.5 w-full">
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        @click="showLinkForm = false"
                    >
                        Cancelar
                    </button>
                    <button
                        type="button"
                        class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                        :disabled="generatingLink"
                        @click="confirmarGerarLink"
                    >
                        <div v-if="generatingLink" class="ed-btn-spinner" />
                        <Icon v-else name="ph:link-bold" class="w-4 h-4" />
                        <span>
                            Gerar Link{{
                                linkEmail.trim() ? " e Enviar" : ""
                            }}
                        </span>
                    </button>
                </div>
            </template>
        </EdModal>

        <!-- Modal: Código de Verificação -->
        <EdModal
            :modelValue="showCodigoModal"
            title="Código de Verificação"
            eyebrow="ACESSO DO DOCENTE"
            :subtitle="codigoDocenteNome"
            size="sm"
            closeButtonClass="ds-modal-close-btn"
            @update:modelValue="showCodigoModal = $event"
        >
            <div class="flex flex-col gap-4 text-center">
                <p class="text-xs" style="color: var(--ed-on-surface-variant)">
                    Informe este código ao docente. Ele expira às
                    <strong style="color: var(--ed-on-surface)">{{
                        codigoExpira
                    }}</strong>.
                </p>

                <div class="ed-code-box py-5 px-4">
                    <span class="ed-code-value select-all tabular-nums">
                        {{ codigoGerado }}
                    </span>
                </div>

                <div v-if="codigoError" class="ed-alert-error ed-label-sm">
                    {{ codigoError }}
                </div>
            </div>

            <template #footer>
                <div class="flex items-center justify-end w-full">
                    <button
                        type="button"
                        class="ed-btn-secondary px-5 py-2"
                        @click="showCodigoModal = false"
                    >
                        Fechar
                    </button>
                </div>
            </template>
        </EdModal>

        <!-- Modal: Link de Autocadastro -->
        <EdModal
            :modelValue="showLinkModal"
            title="Link de Autocadastro"
            eyebrow="CADASTRO EXTERNO"
            subtitle="Compartilhe este link com o docente"
            size="sm"
            closeButtonClass="ds-modal-close-btn"
            @update:modelValue="showLinkModal = $event"
        >
            <div class="flex flex-col gap-4">
                <p class="text-xs" style="color: var(--ed-on-surface-variant)">
                    O docente vai criar a própria conta preenchendo os dados e
                    definindo uma senha.
                </p>

                <div class="flex items-center gap-2">
                    <input
                        :value="generatedLink"
                        readonly
                        aria-label="Link de autocadastro"
                        class="ed-input ed-input--mono flex-1"
                        @click="($event.target as HTMLInputElement)?.select()"
                    />
                    <button
                        type="button"
                        class="ed-copy-btn ed-label-sm uppercase shrink-0"
                        :class="{ 'ed-copy-btn--copied': linkCopied }"
                        @click="copiarLink"
                    >
                        <Icon
                            :name="
                                linkCopied ? 'ph:check-bold' : 'ph:copy-bold'
                            "
                            class="w-3.5 h-3.5"
                        />
                        <span>{{ linkCopied ? "Copiado" : "Copiar" }}</span>
                    </button>
                </div>

                <div v-if="linkError" class="ed-alert-error ed-label-sm">
                    {{ linkError }}
                </div>
            </div>

            <template #footer>
                <span
                    v-if="inviteSent"
                    class="ed-label-sm uppercase inline-flex items-center gap-1.5 mr-auto"
                    style="color: var(--ed-success)"
                >
                    <Icon name="ph:check-circle-bold" class="w-4 h-4" />
                    Link enviado para {{ linkEmail }}
                </span>
                <span
                    v-else-if="linkEmail"
                    class="ed-label-sm uppercase mr-auto"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Link gerado (email não enviado)
                </span>
                <button
                    type="button"
                    class="ed-btn-secondary px-5 py-2 ml-auto"
                    @click="showLinkModal = false"
                >
                    Fechar
                </button>
            </template>
        </EdModal>
    </div>
</template>

<style scoped>
.ed-filter-box {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    padding: 4px 8px;
}

.ed-search-icon {
    position: absolute;
    left: 10px;
    color: var(--ed-on-surface-variant);
    pointer-events: none;
}

.ed-search-input {
    width: 100%;
    padding: 8px 10px 8px 36px;
    border: none !important;
    background-color: transparent !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-body);
    font-size: 14px;
    line-height: 20px;
    box-shadow: none !important;
}

.ed-search-input::placeholder {
    color: var(--ed-outline) !important;
}

.ed-search-input:focus {
    outline: none !important;
    box-shadow: none !important;
}

.ed-empty-box {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 56px 24px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    text-align: center;
}

.ed-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 18px 20px;
    display: flex;
    flex-direction: column;
    gap: 12px;
    transition: border-color 100ms ease-out;
}

.ed-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-avatar {
    width: 40px;
    height: 40px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    font-family: var(--ed-font-display);
    font-weight: 700;
    font-size: 15px;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-mini-btn {
    width: 30px;
    height: 30px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface-variant);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    transition: border-color 100ms ease-out, color 100ms ease-out,
        background-color 100ms ease-out;
}

.ed-mini-btn:hover:not(:disabled) {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-mini-btn:disabled {
    opacity: 0.45;
    cursor: not-allowed;
}

.ed-mini-btn--warn {
    color: var(--ed-warning);
    border-color: var(--ed-warning-container);
    background-color: var(--ed-warning-container);
}

.ed-mini-btn--danger:hover:not(:disabled) {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
}

.ed-inline-valor-input {
    width: 78px;
    padding: 3px 6px;
    border-radius: 4px;
    border: 1px solid var(--ed-border-strong) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-mono);
    font-size: 12px;
    text-align: right;
}

.ed-inline-valor-input:focus {
    outline: none !important;
    border-color: var(--ed-secondary) !important;
}

.ed-inline-valor-btn {
    padding: 2px 6px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-secondary);
    cursor: pointer;
    transition: border-color 100ms ease-out, background-color 100ms ease-out;
}

.ed-inline-valor-btn:hover {
    border-color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-field-group {
    display: flex;
    flex-direction: column;
    gap: 6px;
}

.ed-field-label {
    color: var(--ed-on-surface-variant);
}

.ed-input {
    width: 100%;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-body);
    font-size: 14px;
    line-height: 20px;
}

.ed-input--mono {
    font-family: var(--ed-font-mono);
    font-size: 12px;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}

.ed-alert-error {
    padding: 10px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.ed-code-box {
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-code-value {
    font-family: var(--ed-font-mono);
    font-size: 32px;
    font-weight: 700;
    letter-spacing: 0.28em;
    color: var(--ed-secondary);
}

.ed-copy-btn {
    padding: 9px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-border-strong);
    background-color: var(--ed-surface-lowest);
    color: var(--ed-on-surface);
    display: inline-flex;
    align-items: center;
    gap: 6px;
    cursor: pointer;
    transition: background-color 100ms ease-out, color 100ms ease-out,
        border-color 100ms ease-out;
}

.ed-copy-btn:hover {
    background-color: var(--ed-surface-container);
}

.ed-copy-btn--copied {
    border-color: var(--ed-success);
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid var(--ed-outline-variant);
    border-top-color: var(--ed-secondary);
    animation: edSpin 0.8s linear infinite;
}

@keyframes edSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
