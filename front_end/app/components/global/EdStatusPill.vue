<script setup lang="ts">
withDefaults(
    defineProps<{
        label: string;
        variant?: "success" | "warning" | "danger" | "neutral";
        dot?: boolean;
    }>(),
    {
        variant: "neutral",
        dot: true,
    },
);
</script>

<template>
    <span
        class="ed-status-pill ed-label-sm uppercase"
        :class="`ed-status-pill--${variant}`"
    >
        <span v-if="dot" class="ed-status-pill-dot" aria-hidden="true" />
        {{ label }}
    </span>
</template>

<style scoped>
.ed-status-pill {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 3px 8px;
    border-radius: 2px;
    white-space: nowrap;
}

.ed-status-pill-dot {
    width: 6px;
    height: 6px;
    border-radius: 9999px;
    flex-shrink: 0;
}

.ed-status-pill--success {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}
.ed-status-pill--success .ed-status-pill-dot {
    background-color: var(--ed-success);
}

.ed-status-pill--warning {
    background-color: var(--ed-warning-container);
    color: var(--ed-on-warning-container);
}
.ed-status-pill--warning .ed-status-pill-dot {
    background-color: var(--ed-warning);
}

.ed-status-pill--danger {
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}
.ed-status-pill--danger .ed-status-pill-dot {
    background-color: var(--ed-error);
}

.ed-status-pill--neutral {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
}
.ed-status-pill--neutral .ed-status-pill-dot {
    background-color: var(--ed-outline);
}
</style>
