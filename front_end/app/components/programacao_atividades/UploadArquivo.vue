<template>
    <div class="flex flex-col gap-1.5">
        <label
            v-if="label"
            class="ed-label-sm uppercase"
            style="color: var(--ed-on-surface-variant)"
        >
            {{ label }}
        </label>

        <!-- Estado: sem arquivo -->
        <button
            v-if="!fileId && !uploading"
            type="button"
            class="ed-upload-zone"
            @click="triggerInput"
        >
            <Icon
                name="ph:paperclip-bold"
                class="w-4 h-4 shrink-0"
                style="color: var(--ed-secondary)"
            />
            <span
                class="text-xs font-medium truncate"
                style="color: var(--ed-on-surface-variant)"
            >
                {{ placeholder || "Selecionar arquivo" }}
            </span>
            <input
                ref="fileInput"
                type="file"
                class="hidden"
                :accept="accept"
                @change="handleFile"
            />
        </button>

        <!-- Uploading -->
        <div v-else-if="uploading" class="ed-upload-zone uploading">
            <div class="ed-spinner !w-4 !h-4" />
            <span
                class="text-xs font-medium"
                style="color: var(--ed-on-surface-variant)"
            >
                Enviando...
            </span>
        </div>

        <!-- Arquivo selecionado -->
        <div v-else class="ed-upload-file">
            <div class="flex items-center gap-2 min-w-0 flex-1">
                <button
                    type="button"
                    @click="abrirArquivo"
                    class="ed-file-icon-btn"
                    title="Visualizar arquivo"
                >
                    <Icon name="ph:file-bold" class="w-4 h-4" />
                </button>
                <button
                    type="button"
                    @click="abrirArquivo"
                    class="ed-file-name-btn"
                    :title="'Visualizar: ' + fileName"
                >
                    {{ fileName || "Arquivo anexado" }}
                </button>
            </div>
            <button
                type="button"
                @click="removerArquivo"
                class="ed-icon-btn w-7 h-7 shrink-0"
                title="Remover arquivo"
            >
                <Icon name="ph:x-bold" class="w-3.5 h-3.5" />
            </button>
        </div>
    </div>
</template>

<script setup lang="ts">
import { ref, watch, onMounted } from "vue";
import { useProgramacaoArquivos } from "~/composables/programacao_atividades/useProgramacaoArquivos";

const props = defineProps<{
    modelValue: string | null;
    label?: string;
    placeholder?: string;
    accept?: string;
    escopo?: string;
    getUserExpandidoId?: () => string | null;
    getIdEntidade?: () => string | null;
}>();

const emit = defineEmits<{
    "update:modelValue": [value: string | null];
}>();

const fileInput = ref<HTMLInputElement | null>(null);
const uploading = ref(false);
const fileName = ref("");
const fileId = ref<string | null>(props.modelValue);
const arquivos = useProgramacaoArquivos();

watch(
    () => props.modelValue,
    (v) => {
        fileId.value = v;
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
    const file = input.files?.[0];
    if (!file) {
      return;
    }

    fileName.value = file.name;
    uploading.value = true;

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
    } finally {
        uploading.value = false;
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
.ed-upload-zone {
    display: flex;
    align-items: center;
    gap: 8px;
    width: 100%;
    padding: 9px 12px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    cursor: pointer;
    transition: border-color 0.15s ease, background-color 0.15s ease;
    background-color: var(--ed-surface-low);
    text-align: left;
}
.ed-upload-zone:hover {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}
.ed-upload-zone.uploading {
    cursor: wait;
    opacity: 0.75;
}

.ed-upload-file {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    padding: 6px 10px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
}

.ed-file-icon-btn {
    width: 30px;
    height: 30px;
    border-radius: 4px;
    flex-shrink: 0;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    cursor: pointer;
    display: flex;
    align-items: center;
    justify-content: center;
    transition: border-color 0.15s ease;
}
.ed-file-icon-btn:hover {
    border-color: var(--ed-secondary);
}

.ed-file-name-btn {
    background: none;
    border: none;
    padding: 0;
    font-size: 0.75rem;
    font-weight: 600;
    color: var(--ed-on-surface);
    cursor: pointer;
    text-align: left;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}
.ed-file-name-btn:hover {
    color: var(--ed-secondary);
    text-decoration: underline;
}

.hidden {
    display: none;
}
</style>
