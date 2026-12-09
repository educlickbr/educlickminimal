<script setup lang="ts">
import { onBeforeUnmount, onMounted } from "vue";

const props = withDefaults(
    defineProps<{
        modelValue: boolean;
        title: string;
        eyebrow?: string;
        eyebrowTone?: "secondary" | "error" | "muted";
        subtitle?: string;
        size?: "sm" | "md" | "lg";
        tall?: boolean;
        closeButtonClass?: string;
    }>(),
    {
        eyebrow: "",
        eyebrowTone: "secondary",
        subtitle: "",
        size: "md",
        tall: false,
        closeButtonClass: "ds-modal-close-btn",
    },
);

const emit = defineEmits<{
    (e: "update:modelValue", value: boolean): void;
    (e: "close"): void;
}>();

function fechar() {
    emit("update:modelValue", false);
    emit("close");
}

function onKeydown(event: KeyboardEvent) {
    if (event.key === "Escape" && props.modelValue) {
        fechar();
    }
}

onMounted(() => {
    document.addEventListener("keydown", onKeydown);
});

onBeforeUnmount(() => {
    document.removeEventListener("keydown", onKeydown);
});
</script>

<template>
    <div
        v-if="modelValue"
        role="dialog"
        aria-modal="true"
        class="ed-modal-overlay"
        @click.self="fechar"
    >
        <section
            class="ed-modal-panel"
            :class="[
                `ed-modal-panel--${size}`,
                { 'ed-modal-panel--tall': tall },
            ]"
        >
            <!-- Header -->
            <header class="ed-modal-header">
                <div class="flex flex-col gap-1 min-w-0">
                    <div
                        v-if="eyebrow || $slots['eyebrow-extra']"
                        class="flex flex-wrap items-center gap-2"
                    >
                        <span
                            v-if="eyebrow"
                            class="ed-label-sm uppercase"
                            :class="`ed-eyebrow--${eyebrowTone}`"
                        >
                            {{ eyebrow }}
                        </span>
                        <slot name="eyebrow-extra" />
                    </div>
                    <h2 class="ed-modal-title">{{ title }}</h2>
                    <p
                        v-if="subtitle"
                        class="text-xs truncate"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ subtitle }}
                    </p>
                </div>

                <button
                    type="button"
                    aria-label="Fechar modal"
                    class="ed-icon-btn shrink-0"
                    :class="closeButtonClass"
                    @click="fechar"
                >
                    <Icon name="ph:x-bold" class="w-4 h-4" />
                </button>
            </header>

            <!-- Body -->
            <div class="ed-modal-body ed-scrollbar">
                <slot />
            </div>

            <!-- Footer -->
            <footer v-if="$slots.footer" class="ed-modal-footer">
                <slot name="footer" />
            </footer>
        </section>
    </div>
</template>

<style scoped>
.ed-modal-overlay {
    position: fixed;
    inset: 0;
    z-index: 60;
    display: flex;
    align-items: center;
    justify-content: center;
    background-color: var(--ed-overlay);
    padding: 16px;
}

.ed-modal-panel {
    width: 100%;
    max-height: 88vh;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-border-strong);
    border-radius: 4px;
    display: flex;
    flex-direction: column;
    overflow: hidden;
    color: var(--ed-on-surface);
}

.ed-modal-panel--tall {
    max-height: 94vh;
}

.ed-modal-panel--sm {
    max-width: 460px;
}

.ed-modal-panel--md {
    max-width: 560px;
}

.ed-modal-panel--lg {
    max-width: 820px;
}

.ed-modal-header {
    padding: 20px 24px;
    border-bottom: 1px solid var(--ed-outline-variant);
    display: flex;
    align-items: flex-start;
    justify-content: space-between;
    gap: 16px;
    flex-shrink: 0;
}

.ed-eyebrow--secondary {
    color: var(--ed-secondary);
}

.ed-eyebrow--error {
    color: var(--ed-error);
}

.ed-eyebrow--muted {
    color: var(--ed-on-surface-variant);
}

.ed-modal-title {
    font-family: var(--ed-font-display);
    font-size: 22px;
    line-height: 28px;
    letter-spacing: -0.02em;
    font-weight: 700;
    color: var(--ed-on-surface);
}

.ed-modal-body {
    padding: 24px;
    overflow-y: auto;
    flex: 1;
    display: flex;
    flex-direction: column;
    gap: 20px;
}

.ed-modal-footer {
    padding: 16px 24px;
    border-top: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    flex-shrink: 0;
}
</style>
