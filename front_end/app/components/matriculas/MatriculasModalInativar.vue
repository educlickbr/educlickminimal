<script setup lang="ts">
import { computed } from "vue";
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

const subtitle = computed(
    () =>
        `${matriculaData.value?.nome_completo || "—"} · ${matriculaData.value?.programa_descricao || "—"}`,
);
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        title="Inativar Matrícula"
        eyebrow="AÇÃO DE MATRÍCULA • CONFIRMAÇÃO"
        eyebrowTone="error"
        :subtitle="subtitle"
        size="md"
        @close="fechar"
    >
        <div class="ed-warning-box">
            <Icon
                name="ph:warning-circle-bold"
                class="w-6 h-6 shrink-0 mt-0.5"
            />
            <div class="flex flex-col gap-1.5">
                <span class="ed-label-sm uppercase font-semibold">
                    ATENÇÃO
                </span>
                <p class="text-sm leading-relaxed">
                    Deseja realmente inativar a matrícula de
                    <strong>{{ matriculaData?.nome_completo || "—" }}</strong>
                    no programa
                    <strong>{{
                        matriculaData?.programa_descricao || "—"
                    }}</strong
                    >?
                </p>
                <p class="text-xs opacity-85">
                    O aluno não terá mais acesso ao curso. Esta ação pode ser
                    revertida posteriormente.
                </p>
            </div>
        </div>

        <div v-if="erro" class="ed-error-box text-xs font-medium">
            {{ erro }}
        </div>

        <template #footer>
            <div class="flex items-center justify-end gap-2.5 w-full">
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2"
                    :disabled="loading"
                    @click="fechar"
                >
                    Cancelar
                </button>
                <button
                    type="button"
                    class="ed-btn-danger px-5 py-2 inline-flex items-center gap-2"
                    :disabled="loading"
                    @click="confirmarInativacao"
                >
                    <span v-if="loading" class="ed-btn-spinner" />
                    <span>Confirmar Inativação</span>
                </button>
            </div>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-warning-box {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    padding: 16px;
    border-radius: 4px;
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border: 1px solid var(--ed-outline-variant);
}

.ed-error-box {
    padding: 10px 14px;
    border-radius: 4px;
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    border: 1px solid var(--ed-error);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid rgba(255, 255, 255, 0.35);
    border-top-color: #ffffff;
    animation: edBtnSpin 0.8s linear infinite;
}

@keyframes edBtnSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
