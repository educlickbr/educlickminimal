<script setup lang="ts">
import type { MatriculasAcoesContext } from "~/composables/matriculas/useMatriculasAcoes";

const props = defineProps<{ ctx: MatriculasAcoesContext }>();
const {
    modelValue,
    matriculaData,
    loading,
    erro,
    fechar,
    confirmarInativacao,
} = props.ctx;
</script>

<template>
    <div
        v-if="modelValue"
        class="modal-overlay"
        @click.self="fechar"
    >
        <div class="modal-panel">
            <div class="modal-accent-bar" />

            <div class="modal-header">
                <div class="modal-header-icon">
                    <Icon name="ph:prohibit-bold" class="w-5 h-5" />
                </div>
                <div class="modal-header-text flex-1">
                    <h3 class="modal-title">Inativar Matrícula</h3>
                    <p class="modal-subtitle">
                        {{ matriculaData?.nome_completo || "—" }}
                        ·
                        {{ matriculaData?.programa_descricao || "—" }}
                    </p>
                </div>
                <button @click="fechar" class="modal-close-btn">
                    &times;
                </button>
            </div>

            <div class="modal-body flex flex-col gap-4">
                <div
                    class="flex items-center gap-4 p-4 bg-amber-500/5 border border-amber-500/15 rounded-xl"
                >
                    <Icon
                        name="ph:warning-circle-bold"
                        class="w-8 h-8 text-amber-400/60 flex-shrink-0"
                    />
                    <div class="flex flex-col gap-1">
                        <span
                            class="text-[10px] font-black uppercase tracking-widest text-amber-400/80"
                        >
                            Atenção
                        </span>
                        <span
                            class="text-[10px] text-secondary font-bold leading-relaxed"
                        >
                            Deseja realmente inativar a matrícula de
                            <strong class="text-text">{{
                                matriculaData?.nome_completo || "—"
                            }}</strong>
                            no programa
                            <strong class="text-text">{{
                                matriculaData?.programa_descricao || "—"
                            }}</strong
                            >?
                        </span>
                        <span class="text-[9px] text-secondary/50 mt-1">
                            O aluno não terá mais acesso ao curso. Esta ação
                            pode ser revertida.
                        </span>
                    </div>
                </div>

                <div
                    v-if="erro"
                    class="text-[10px] font-bold text-red-400 bg-red-500/10 border border-red-500/20 rounded-lg px-4 py-2"
                >
                    {{ erro }}
                </div>
            </div>

            <div class="modal-footer">
                <button
                    @click="fechar"
                    class="modal-btn-cancel"
                    :disabled="loading"
                >
                    Cancelar
                </button>
                <button
                    @click="confirmarInativacao"
                    :disabled="loading"
                    class="px-4 py-2.5 rounded-lg text-[10px] font-black uppercase tracking-widest bg-red-500/15 border border-red-500/30 text-red-400 hover:bg-red-500/25 transition-all disabled:opacity-50 disabled:cursor-not-allowed flex items-center gap-2"
                >
                    <div
                        v-if="loading"
                        class="w-3 h-3 border-2 border-red-400/30 border-t-red-400 rounded-full animate-spin"
                    />
                    <span>Confirmar Inativação</span>
                </button>
            </div>
        </div>
    </div>
</template>

<style scoped>
.modal-overlay {
    position: fixed;
    inset: 0;
    z-index: 60;
    display: flex;
    align-items: center;
    justify-content: center;
    background: rgba(0, 0, 0, 0.75);
    padding: 16px;
    animation: fadeIn 0.15s ease;
}

@keyframes fadeIn {
    from { opacity: 0; }
    to { opacity: 1; }
}

.modal-panel {
    position: relative;
    background: var(--color-background);
    border: 1px solid var(--color-divider);
    border-radius: 16px;
    width: 100%;
    max-width: 520px;
    overflow: hidden;
    display: flex;
    flex-direction: column;
    box-shadow: 0 24px 80px rgba(0, 0, 0, 0.3), 0 0 0 1px rgba(139, 92, 246, 0.1);
    animation: slideUp 0.2s cubic-bezier(0.34, 1.2, 0.64, 1);
}

@keyframes slideUp {
    from { opacity: 0; transform: translateY(16px) scale(0.98); }
    to { opacity: 1; transform: translateY(0) scale(1); }
}

.modal-accent-bar {
    height: 3px;
    background: linear-gradient(90deg, #7c3aed, #a78bfa, #7c3aed);
    flex-shrink: 0;
}

.modal-header {
    display: flex;
    align-items: center;
    gap: 14px;
    padding: 20px 24px 16px;
    border-bottom: 1px solid var(--color-divider);
    flex-shrink: 0;
}

.modal-header-icon {
    width: 40px;
    height: 40px;
    border-radius: 10px;
    background: rgba(139, 92, 246, 0.12);
    border: 1px solid rgba(139, 92, 246, 0.2);
    color: var(--color-primary);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.modal-title {
    font-size: 14px;
    font-weight: 900;
    color: var(--color-primary);
    text-transform: uppercase;
    letter-spacing: 0.15em;
}

.modal-subtitle {
    font-size: 10px;
    font-weight: 700;
    color: var(--color-secondary);
    text-transform: uppercase;
    letter-spacing: 0.1em;
    margin-top: 2px;
}

.modal-close-btn {
    width: 32px;
    height: 32px;
    border-radius: 8px;
    border: none;
    background: var(--color-secondary-surface);
    color: var(--color-secondary);
    font-size: 18px;
    font-weight: 700;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
}

.modal-body { padding: 24px; }

.modal-footer {
    display: flex;
    align-items: center;
    justify-content: flex-end;
    gap: 10px;
    padding: 16px 24px;
    border-top: 1px solid var(--color-divider);
    background: var(--color-secondary-surface);
    flex-shrink: 0;
}

.modal-btn-cancel {
    padding: 10px 22px;
    border-radius: 9px;
    border: 1px solid var(--color-divider);
    background: var(--color-secondary-surface);
    color: var(--color-secondary);
    font-size: 11px;
    font-weight: 800;
    text-transform: uppercase;
    letter-spacing: 0.08em;
    cursor: pointer;
}

.modal-btn-cancel:disabled { opacity: 0.5; cursor: not-allowed; }
</style>
