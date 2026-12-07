<script setup lang="ts">
const props = defineProps<{
    item: any;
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
    aberto: [];
}>();

function abrirMaterial(id: string) {
    emit("aberto");
    props.abrirArquivo(id, {
        recurso: "conteudo",
        recursoId: props.item.id_conteudo,
    });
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
                Material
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
        <div
            v-if="item.status_visibilidade !== 'disponivel' || item.concluido"
            class="flex gap-2 flex-wrap"
        >
            <EdStatusPill
                v-if="item.status_visibilidade === 'agendado'"
                :label="`Disponível a partir de ${formatData(item.data_disponivel)}`"
                variant="warning"
            />
            <EdStatusPill
                v-if="item.status_visibilidade === 'prazo_encerrado'"
                label="Prazo encerrado"
                variant="danger"
            />
            <EdStatusPill
                v-if="item.concluido"
                label="Concluído"
                variant="success"
            />
        </div>

        <!-- Arquivo -->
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
                    Arquivo do material
                </span>
                <span
                    class="text-xs"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Clique para abrir em nova aba
                </span>
            </div>
            <button
                type="button"
                class="ed-btn-primary px-4 py-2 text-xs shrink-0"
                @click="abrirMaterial(item.id_arquivo)"
            >
                Abrir
            </button>
        </div>

        <!-- URL externa -->
        <div v-if="item.url" class="ed-file-card">
            <div class="ed-file-icon">
                <Icon
                    name="ph:arrow-square-out-bold"
                    class="w-5 h-5"
                    style="color: var(--ed-secondary)"
                />
            </div>
            <div class="flex flex-col gap-0.5 flex-1 min-w-0">
                <span
                    class="text-xs sm:text-sm font-semibold"
                    style="color: var(--ed-on-surface)"
                >
                    Link externo
                </span>
                <span
                    class="text-xs truncate"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ item.url }}
                </span>
            </div>
            <a
                :href="item.url"
                target="_blank"
                rel="noopener"
                class="ed-btn-primary px-4 py-2 text-xs shrink-0 no-underline inline-flex items-center"
                @click="emit('aberto')"
            >
                Abrir
            </a>
        </div>

        <!-- Vazio -->
        <div
            v-if="!item.id_arquivo && !item.url"
            class="ed-empty-box flex-1 flex flex-col items-center justify-center py-10 px-6 text-center"
        >
            <Icon
                name="ph:file-dashed-bold"
                class="w-7 h-7 mb-2"
                style="color: var(--ed-outline)"
            />
            <p class="text-xs" style="color: var(--ed-on-surface-variant)">
                Este material não possui arquivo ou link
            </p>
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

.ed-empty-box {
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
}
</style>
