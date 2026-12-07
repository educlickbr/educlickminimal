<script setup lang="ts">
import { computed } from "vue";

export interface EdBarChartItem {
    id?: string;
    label: string;
    value: number;
    secondaryText?: string;
    tone?: "accent" | "success" | "warning" | "danger" | "neutral";
}

const props = withDefaults(
    defineProps<{
        title: string;
        subtitle?: string;
        items: EdBarChartItem[];
        maxValue?: number;
        emptyText?: string;
    }>(),
    {
        subtitle: "",
        emptyText: "Sem dados disponíveis",
    },
);

const computedMax = computed(() => {
    if (props.maxValue && props.maxValue > 0) return props.maxValue;
    const maxItem = Math.max(...props.items.map((i) => Number(i.value || 0)), 0);
    return maxItem > 0 ? maxItem : 1;
});

function barWidth(value: number): string {
    const pct = Math.max(
        0,
        Math.min(100, Math.round((Number(value || 0) / computedMax.value) * 100)),
    );
    return `${pct}%`;
}

function toneClass(tone: EdBarChartItem["tone"]): string {
    switch (tone) {
        case "success":
            return "ed-bar-fill--success";
        case "warning":
            return "ed-bar-fill--warning";
        case "danger":
            return "ed-bar-fill--danger";
        case "neutral":
            return "ed-bar-fill--neutral";
        default:
            return "ed-bar-fill--accent";
    }
}
</script>

<template>
    <div class="flex flex-col gap-3">
        <div class="flex items-center justify-between gap-2">
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                {{ title }}
            </span>
            <span
                v-if="subtitle"
                class="ed-label-sm uppercase tabular-nums"
                style="color: var(--ed-outline)"
            >
                {{ subtitle }}
            </span>
        </div>

        <div
            v-if="items.length === 0"
            class="text-xs py-2"
            style="color: var(--ed-outline)"
        >
            {{ emptyText }}
        </div>

        <div v-else class="flex flex-col gap-2.5">
            <div
                v-for="(item, idx) in items"
                :key="item.id || `${item.label}-${idx}`"
                class="flex flex-col gap-1"
            >
                <div class="flex items-baseline justify-between gap-2 min-w-0">
                    <span class="text-xs font-medium truncate">
                        {{ item.label }}
                    </span>
                    <span
                        class="ed-label-sm tabular-nums shrink-0"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ item.secondaryText ?? item.value }}
                    </span>
                </div>
                <div class="ed-bar-track">
                    <div
                        class="ed-bar-fill"
                        :class="toneClass(item.tone)"
                        :style="{ width: barWidth(item.value) }"
                    />
                </div>
            </div>
        </div>
    </div>
</template>

<style scoped>
.ed-bar-track {
    width: 100%;
    height: 6px;
    border-radius: 2px;
    background-color: var(--ed-surface-container);
    overflow: hidden;
}

.ed-bar-fill {
    height: 100%;
    border-radius: 2px;
    transition: width 240ms cubic-bezier(0.2, 0, 0, 1);
}

.ed-bar-fill--accent {
    background-color: var(--ed-secondary);
}

.ed-bar-fill--success {
    background-color: var(--ed-success);
}

.ed-bar-fill--warning {
    background-color: var(--ed-warning);
}

.ed-bar-fill--danger {
    background-color: var(--ed-error);
}

.ed-bar-fill--neutral {
    background-color: var(--ed-primary);
}
</style>
