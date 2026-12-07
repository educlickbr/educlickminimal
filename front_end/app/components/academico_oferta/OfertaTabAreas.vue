<script setup lang="ts">
import { onMounted } from "vue";
import { useOfertaCore } from "~/composables/academico_oferta/useOfertaCore";
import { useOfertaAreas } from "~/composables/academico_oferta/useOfertaAreas";
import { useToast } from "~/composables/useToast";
import ModalArea from "./ModalArea.vue";
import OfertaModalConfirmacao from "./OfertaModalConfirmacao.vue";

const core = useOfertaCore();
const toast = useToast();

const areasCtx = useOfertaAreas({
    getEntidadeAtivaId: () => core.getEntidadeAtivaId(),
    garantirEntidade: () => core.garantirEntidade(),
    toast,
});

function stripHtml(html: string | null | undefined): string {
    if (!html) return "";
    return html.replace(/<[^>]*>/g, "").trim();
}

onMounted(() => areasCtx.fetchAreas());
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Toolbar -->
        <div class="flex flex-wrap items-center justify-between gap-3">
            <span
                class="ed-label-sm uppercase tabular-nums"
                style="color: var(--ed-on-surface-variant)"
            >
                {{
                    areasCtx.loading.value
                        ? "CARREGANDO..."
                        : `${areasCtx.areas.value.length} ÁREA(S)`
                }}
            </span>
            <button
                type="button"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs sm:text-sm"
                @click="areasCtx.openNova()"
            >
                <Icon name="ph:plus-bold" class="w-3.5 h-3.5" />
                <span>Nova Área</span>
            </button>
        </div>

        <!-- Loading -->
        <div
            v-if="areasCtx.loading.value"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando áreas...
            </span>
        </div>

        <!-- Empty -->
        <div
            v-else-if="areasCtx.areas.value.length === 0"
            class="ed-empty-box"
        >
            <Icon
                name="ph:compass-bold"
                class="w-9 h-9 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold">Nenhuma área cadastrada</p>
            <p
                class="ed-label-sm uppercase mt-1"
                style="color: var(--ed-on-surface-variant)"
            >
                Organize sua oferta acadêmica criando a primeira área
            </p>
            <button
                type="button"
                class="ed-btn-primary mt-5 inline-flex items-center gap-2 px-5 py-2.5"
                @click="areasCtx.openNova()"
            >
                <Icon name="ph:plus-bold" class="w-4 h-4" />
                <span>Criar Primeira Área</span>
            </button>
        </div>

        <!-- Grid -->
        <div v-else class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
            <article
                v-for="a in areasCtx.areas.value"
                :key="a.id"
                class="ed-oferta-card"
                @click="areasCtx.openEditar(a)"
            >
                <header
                    class="flex items-center justify-between gap-3 pb-3 border-b"
                    style="border-color: var(--ed-outline-variant)"
                >
                    <div class="flex items-center gap-2.5 min-w-0">
                        <div class="ed-oferta-avatar">
                            {{ (a.nome_area || "?").charAt(0).toUpperCase() }}
                        </div>
                        <span class="ed-badge ed-badge--accent ed-label-sm uppercase">
                            ÁREA
                        </span>
                    </div>

                    <div class="flex items-center gap-1 shrink-0" @click.stop>
                        <button
                            type="button"
                            class="ed-mini-btn"
                            title="Editar"
                            aria-label="Editar área"
                            @click="areasCtx.openEditar(a)"
                        >
                            <Icon name="ph:pencil-simple-bold" class="w-3.5 h-3.5" />
                        </button>
                        <button
                            type="button"
                            class="ed-mini-btn ed-mini-btn--danger"
                            title="Excluir"
                            aria-label="Excluir área"
                            @click="areasCtx.confirmDelete(a.id)"
                        >
                            <Icon name="ph:trash-bold" class="w-3.5 h-3.5" />
                        </button>
                    </div>
                </header>

                <div class="flex flex-col gap-1.5 min-w-0">
                    <h3 class="text-base font-semibold leading-snug truncate">
                        {{ a.nome_area }}
                    </h3>
                    <p
                        v-if="stripHtml(a.descricao)"
                        class="text-xs leading-relaxed line-clamp-2"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ stripHtml(a.descricao).substring(0, 120) }}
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

        <ModalArea
            v-model="areasCtx.showModal.value"
            :isEdit="areasCtx.isEdit.value"
            :initialData="areasCtx.editData.value"
            :onSave="areasCtx.handleSave"
            @saved="areasCtx.handleSaved()"
        />
        <OfertaModalConfirmacao
            v-model="areasCtx.showConfirmDelete.value"
            title="Excluir Área"
            message="Tem certeza que deseja excluir esta área educacional?"
            type="danger"
            confirmText="Excluir"
            :loading="areasCtx.isDeleting.value"
            @confirm="areasCtx.handleDelete()"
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
