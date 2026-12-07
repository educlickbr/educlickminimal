<script setup lang="ts">
import { onMounted, ref } from "vue";
import { useOfertaCore } from "~/composables/academico_oferta/useOfertaCore";
import { useToast } from "~/composables/useToast";
import { useAppStore } from "~~/stores/app";
import ModalComponente from "./ModalComponente.vue";
import OfertaModalConfirmacao from "./OfertaModalConfirmacao.vue";

const core = useOfertaCore();
const store = useAppStore();
const toast = useToast();

const componentes = ref<any[]>([]);
const loading = ref(false);
const showModal = ref(false);
const isEdit = ref(false);
const editData = ref<any>(null);
const showConfirmDelete = ref(false);
const deleteTarget = ref<string | null>(null);
const isDeleting = ref(false);

async function fetchComponentes() {
    loading.value = true;
    try {
        const id = await core.garantirEntidade();
        const res = (await $fetch("/api/academico_oferta/componentes", {
            params: { id_entidade: id, page: 1, limit: 20 },
        })) as any;
        componentes.value = Array.isArray(res?.itens) ? res.itens : [];
    } catch (e: any) {
        toast.showToast(e?.message || "Erro", { type: "error" });
    } finally {
        loading.value = false;
    }
}

function openNovo() {
    isEdit.value = false;
    editData.value = null;
    showModal.value = true;
}

function openEditar(c: any) {
    isEdit.value = true;
    editData.value = c;
    showModal.value = true;
}

function confirmDelete(id: string) {
    deleteTarget.value = id;
    showConfirmDelete.value = true;
}

async function handleDelete() {
    if (!deleteTarget.value) return;
    isDeleting.value = true;
    try {
        const id = await core.garantirEntidade();
        await $fetch("/api/academico_oferta/componentes", {
            method: "DELETE",
            body: { id: deleteTarget.value, id_entidade: id },
        });
        toast.showToast("Componente removido", { type: "success" });
        fetchComponentes();
    } catch (e: any) {
        toast.showToast(e.message || "Erro", { type: "error" });
    } finally {
        isDeleting.value = false;
        showConfirmDelete.value = false;
        deleteTarget.value = null;
    }
}

async function handleSave(data: any) {
    try {
        const id = await core.garantirEntidade();
        await $fetch("/api/academico_oferta/componentes", {
            method: "POST",
            body: {
                id: isEdit.value ? editData.value?.id : undefined,
                id_entidade: id,
                nome_componente: data.nome_componente,
                descricao: data.descricao ?? null,
                usuario_id: store.user_expandido_id,
            },
        });
        toast.showToast("Salvo", { type: "success" });
        showModal.value = false;
        fetchComponentes();
    } catch (e: any) {
        toast.showToast(e.message || "Erro", { type: "error" });
    }
}

function stripHtml(html: string | null | undefined): string {
    if (!html) return "";
    return html.replace(/<[^>]*>/g, "").trim();
}

onMounted(() => fetchComponentes());
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Toolbar -->
        <div class="flex flex-wrap items-center justify-between gap-3">
            <span
                class="ed-label-sm uppercase tabular-nums"
                style="color: var(--ed-on-surface-variant)"
            >
                {{ loading ? "CARREGANDO..." : `${componentes.length} COMPONENTE(S)` }}
            </span>
            <button
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="openNovo"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Novo Componente</span>
            </button>
        </div>

        <!-- Loading -->
        <div
            v-if="loading"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando componentes...
            </span>
        </div>

        <!-- Empty -->
        <div v-else-if="componentes.length === 0" class="ed-empty-box">
            <Icon
                name="ph:squares-four-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhum componente cadastrado</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Cadastre disciplinas ou componentes curriculares
            </p>
            <button
                type="button"
                class="ed-btn-primary mt-5 inline-flex items-center gap-2 px-5 py-2.5"
                @click="openNovo"
            >
                <Icon name="ph:plus-bold" class="w-4 h-4" />
                <span>Criar Primeiro Componente</span>
            </button>
        </div>

        <!-- Grid -->
        <div v-else class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
            <article
                v-for="c in componentes"
                :key="c.id"
                class="ed-oferta-card"
                @click="openEditar(c)"
            >
                <header
                    class="flex items-center justify-between gap-3 pb-3 border-b"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex items-center gap-2.5 min-w-0">
                        <div class="ed-oferta-avatar">
                            {{ (c.nome_componente || "?").charAt(0).toUpperCase() }}
                        </div>
                        <span class="ed-badge ed-badge--accent ed-label-sm uppercase">
                            COMPONENTE
                        </span>
                    </div>

                    <div class="flex items-center gap-1 shrink-0" @click.stop>
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Editar"
                            aria-label="Editar componente"
                            @click="openEditar(c)"
                        >
                            <Icon name="ph:pencil-simple-bold" class="w-3.5 h-3.5" />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn ed-mini-btn--danger"
                            title="Excluir"
                            aria-label="Excluir componente"
                            @click="confirmDelete(c.id)"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </header>

                <div class="flex flex-col gap-1.5 min-w-0">
                    <h3 class="text-base font-semibold leading-snug truncate">
                        {{ c.nome_componente || "—" }}
                    </h3>
                    <p
                        v-if="stripHtml(c.descricao)"
                        class="text-xs leading-relaxed line-clamp-2"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ stripHtml(c.descricao).substring(0, 120) }}
                    </p>
                    <p
                        v-else
                        class="text-xs italic"
                        style="color: var(--ed-outline)"
                    >
                        Sem descrição cadastrada
                    </p>
                </div>
            </article>
        </div>

        <ModalComponente
            v-model="showModal"
            :isEdit="isEdit"
            :initialData="
                editData
                    ? {
                          nome_componente: editData.nome_componente,
                          descricao: editData.descricao ?? undefined,
                      }
                    : null
            "
            @save="handleSave"
        />
        <OfertaModalConfirmacao
            v-model="showConfirmDelete"
            title="Excluir Componente"
            message="Tem certeza que deseja excluir este componente curricular?"
            type="danger"
            confirmText="Excluir"
            :loading="isDeleting"
            @confirm="handleDelete"
        />
    </div>
</template>

<style scoped>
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

.ed-oferta-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    padding: 16px 20px;
    display: flex;
    flex-direction: column;
    gap: 12px;
    min-width: 0;
    cursor: pointer;
    transition: border-color 100ms ease-out;
}

.ed-oferta-card:hover {
    border-color: var(--ed-on-surface);
}

.ed-oferta-avatar {
    width: 34px;
    height: 34px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    font-family: var(--ed-font-display);
    font-weight: 700;
    font-size: 14px;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-badge {
    padding: 3px 8px;
    border-radius: 2px;
    white-space: nowrap;
}

.ed-badge--accent {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-mini-btn {
    width: 28px;
    height: 28px;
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

.ed-mini-btn:hover {
    border-color: var(--ed-on-surface);
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-mini-btn--danger:hover {
    border-color: var(--ed-error);
    color: var(--ed-error);
    background-color: var(--ed-error-container);
}
</style>
