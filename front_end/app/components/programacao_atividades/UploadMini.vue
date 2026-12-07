<template>
    <!-- Botão compacto de anexo (perguntas/alternativas — compatível com Editorial e LMS legado) -->
    <button
        v-if="!fileId"
        type="button"
        @click="triggerInput"
        class="attach-btn"
        :title="label || 'Anexar arquivo'"
    >
        <Icon name="ph:paperclip-bold" class="w-3.5 h-3.5" />
        <input ref="fileInput" type="file" class="hidden" @change="handleFile" :accept="accept" />
    </button>

    <div v-else class="attach-file">
        <button
            type="button"
            @click="abrirArquivo"
            class="attach-file-icon"
            :title="fileName || 'Visualizar arquivo'"
        >
            <Icon name="ph:file-bold" class="w-3 h-3" />
        </button>
        <button
            type="button"
            @click="removerArquivo"
            class="attach-file-remove"
            title="Remover arquivo"
        >
            <Icon name="ph:x-bold" class="w-2.5 h-2.5" />
        </button>
    </div>
</template>

<script setup lang="ts">
import { ref, watch, onMounted } from "vue";
import { useProgramacaoArquivos } from "~/composables/programacao_atividades/useProgramacaoArquivos";

const props = defineProps<{
    modelValue: string | null | undefined;
    label?: string;
    accept?: string;
    escopo?: string;
    apiBase?: string;
    getUserExpandidoId?: () => string | null;
    getIdEntidade?: () => string | null;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: string | null];
}>();

const fileInput = ref<HTMLInputElement | null>(null);
const fileId = ref<string | null>(props.modelValue ?? null);
const fileName = ref("");
const arquivos = useProgramacaoArquivos(props.apiBase);

watch(
    () => props.modelValue,
    (v) => {
        fileId.value = v ?? null;
        if (v && !fileName.value) fetchFileName(v);
        if (!v) fileName.value = "";
    },
);

onMounted(() => {
    if (fileId.value) fetchFileName(fileId.value);
});

async function fetchFileName(id: string) {
    fileName.value = await arquivos.obterNomeArquivo(id);
}

async function abrirArquivo() {
    if (!fileId.value) return;
    try {
        const signedUrl = await arquivos.obterUrlArquivo(fileId.value);
        if (signedUrl) window.open(signedUrl, "_blank");
    } catch (e) {
        console.error("Erro ao abrir arquivo", e);
    }
}

function triggerInput() { fileInput.value?.click(); }

async function handleFile(event: Event) {
    const input = event.target as HTMLInputElement;
    if (!input.files || input.files.length === 0) return;

    const file = input.files[0];
    if (!file) return;
    fileName.value = file.name;

    try {
        const res = await arquivos.enviarArquivo(file, {
            escopo: props.escopo,
            userExpandidoId: props.getUserExpandidoId?.(),
            idEntidade: props.getIdEntidade?.(),
        });

        if (res?.success && res.dbRecord) {
            fileId.value = res.dbRecord.id;
            fileName.value = res.originalName || file.name;
            emit("update:modelValue", fileId.value);
        }
    } catch (e) {
        console.error("Erro no upload", e);
    }
}

async function removerArquivo() {
    if (!fileId.value) return;
    try {
        await arquivos.removerArquivo(fileId.value, props.getUserExpandidoId?.());
    } catch (e) {
        console.error("Erro ao deletar arquivo", e);
    }
    fileId.value = null;
    fileName.value = "";
    emit("update:modelValue", null);
}
</script>

<style scoped>
.attach-btn {
    width: 26px;
    height: 26px;
    border-radius: 4px;
    flex-shrink: 0;
    border: 1px dashed var(--ed-outline-variant, var(--color-divider));
    background: var(--ed-surface-low, var(--color-secondary-surface));
    color: var(--ed-on-surface-variant, var(--color-secondary));
    cursor: pointer;
    display: flex;
    align-items: center;
    justify-content: center;
    transition: all 0.15s ease;
}
.attach-btn:hover {
    border-color: var(--ed-secondary, var(--color-primary));
    color: var(--ed-secondary, var(--color-primary));
    background: var(--ed-secondary-container, var(--color-secondary-surface-hover));
}

.attach-file {
    display: flex;
    align-items: center;
    gap: 2px;
    flex-shrink: 0;
}
.attach-file-icon {
    width: 26px;
    height: 26px;
    border-radius: 4px;
    flex-shrink: 0;
    border: 1px solid var(--ed-outline-variant, rgba(139, 92, 246, 0.25));
    background: var(--ed-secondary-container, rgba(139, 92, 246, 0.08));
    color: var(--ed-on-secondary-container, var(--color-primary));
    cursor: pointer;
    display: flex;
    align-items: center;
    justify-content: center;
    transition: all 0.15s ease;
}
.attach-file-icon:hover {
    border-color: var(--ed-secondary, var(--color-primary));
}

.attach-file-remove {
    width: 22px;
    height: 26px;
    border-radius: 4px;
    flex-shrink: 0;
    border: none;
    background: transparent;
    color: var(--ed-on-surface-variant, var(--color-secondary));
    cursor: pointer;
    display: flex;
    align-items: center;
    justify-content: center;
    transition: all 0.15s ease;
}
.attach-file-remove:hover {
    background: var(--ed-error-container, rgba(239, 68, 68, 0.12));
    color: var(--ed-error, #ef4444);
}

.hidden {
    display: none;
}
</style>
