<script setup lang="ts">
export interface EdTabOption {
    key: string;
    label: string;
}

withDefaults(
    defineProps<{
        modelValue: string;
        options: EdTabOption[];
        ariaLabel?: string;
        compact?: boolean;
    }>(),
    {
        ariaLabel: "Categorias",
        compact: false,
    },
);

const emit = defineEmits<{
    (e: "update:modelValue", value: string): void;
}>();
</script>

<template>
    <div
        role="tablist"
        :aria-label="ariaLabel"
        class="ed-tablist"
        :class="{ 'ed-tablist--compact': compact }"
    >
        <button
            v-for="tab in options"
            :key="tab.key"
            role="tab"
            type="button"
            :aria-selected="modelValue === tab.key"
            :tabindex="modelValue === tab.key ? 0 : -1"
            class="ed-tab-btn uppercase"
            :class="[
                compact ? 'ed-label-sm' : 'ed-label-md',
                { 'ed-tab-btn--active': modelValue === tab.key },
            ]"
            @click="emit('update:modelValue', tab.key)"
        >
            {{ tab.label }}
        </button>
    </div>
</template>

<style scoped>
.ed-tablist {
    display: flex;
    align-items: center;
    gap: 4px;
    padding: 4px;
    border-radius: 4px;
    border: 1px solid var(--ed-tablist-border);
    background-color: var(--ed-tablist-bg);
    width: 100%;
    overflow-x: auto;
}

.ed-tablist--compact {
    border-color: var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    width: auto;
    max-width: 100%;
    align-self: flex-start;
}

@media (min-width: 1024px) {
    .ed-tablist {
        display: inline-flex;
        width: auto;
    }
}

.ed-tab-btn {
    flex: 1 0 auto;
    padding: 6px 12px;
    border-radius: 2px;
    border: none;
    background: transparent;
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    white-space: nowrap;
    text-align: center;
    transition: background-color 100ms ease-out, color 100ms ease-out;
}

.ed-tablist--compact .ed-tab-btn {
    flex: 0 0 auto;
    padding: 5px 12px;
}

@media (min-width: 1024px) {
    .ed-tab-btn {
        flex: 0 0 auto;
        padding: 4px 14px;
    }
}

.ed-tab-btn:hover:not(.ed-tab-btn--active) {
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-tab-btn--active {
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
}
</style>
