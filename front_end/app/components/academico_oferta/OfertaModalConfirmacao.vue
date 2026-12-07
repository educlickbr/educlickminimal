<script setup lang="ts">
import { computed } from "vue";

const props = withDefaults(
    defineProps<{
        modelValue: boolean;
        title: string;
        message: string;
        confirmText?: string;
        cancelText?: string;
        loading?: boolean;
        type?: "danger" | "warning" | "info";
    }>(),
    {
        confirmText: "Confirmar",
        cancelText: "Cancelar",
        loading: false,
        type: "danger",
    },
);

const emit = defineEmits<{
    (e: "update:modelValue", value: boolean): void;
    (e: "confirm"): void;
    (e: "cancel"): void;
}>();

const eyebrowText = computed(() => {
    if (props.type === "warning") return "ATENÇÃO • CONFIRMAÇÃO";
    if (props.type === "info") return "OFERTA ACADÊMICA • CONFIRMAÇÃO";
    return "AÇÃO IRREVERSÍVEL • CONFIRMAÇÃO";
});

const eyebrowTone = computed<"error" | "secondary">(() =>
    props.type === "danger" ? "error" : "secondary",
);

const boxClass = computed(() => {
    if (props.type === "warning") return "ed-confirm-box--warning";
    if (props.type === "info") return "ed-confirm-box--info";
    return "ed-confirm-box--danger";
});

const iconName = computed(() => {
    if (props.type === "info") return "ph:info-bold";
    return "ph:warning-circle-bold";
});

function handleConfirm() {
    emit("confirm");
}

function handleCancel() {
    if (props.loading) return;
    emit("update:modelValue", false);
    emit("cancel");
}
</script>

<template>
    <div class="ed-confirm-layer">
        <EdModal
            :modelValue="modelValue"
            :title="title"
            :eyebrow="eyebrowText"
            :eyebrowTone="eyebrowTone"
            size="sm"
            @close="handleCancel"
        >
            <div class="ed-confirm-box" :class="boxClass">
                <Icon :name="iconName" class="w-5 h-5 shrink-0 mt-0.5" />
                <div class="flex flex-col gap-1 min-w-0">
                    <span class="ed-label-sm uppercase font-semibold">
                        {{
                            type === "danger"
                                ? "CONFIRMAR EXCLUSÃO"
                                : type === "warning"
                                  ? "ATENÇÃO"
                                  : "CONFIRMAÇÃO"
                        }}
                    </span>
                    <p class="text-sm leading-relaxed break-words">
                        {{ message }}
                    </p>
                </div>
            </div>

            <template #footer>
                <div class="flex items-center justify-end gap-2.5 w-full">
                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2"
                        :disabled="loading"
                        @click="handleCancel"
                    >
                        {{ cancelText }}
                    </button>
                    <button
                        type="button"
                        :class="[
                            type === 'danger'
                                ? 'ed-btn-danger'
                                : 'ed-btn-primary',
                            'px-5 py-2 inline-flex items-center gap-2',
                        ]"
                        :disabled="loading"
                        @click="handleConfirm"
                    >
                        <span v-if="loading" class="ed-btn-spinner" />
                        <span>{{ loading ? "Aguarde..." : confirmText }}</span>
                    </button>
                </div>
            </template>
        </EdModal>
    </div>
</template>

<style scoped>
.ed-confirm-layer :deep(.ed-modal-overlay) {
    z-index: 70;
}

.ed-confirm-box {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    padding: 16px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
}

.ed-confirm-box--danger {
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    border-color: var(--ed-error);
}

.ed-confirm-box--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
    border-color: var(--ed-warning);
}

.ed-confirm-box--info {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-color: var(--ed-secondary);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, currentColor 30%, transparent);
    border-top-color: currentColor;
    animation: edConfirmSpin 0.8s linear infinite;
}

@keyframes edConfirmSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
