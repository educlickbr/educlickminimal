<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, onMounted, ref } from "vue";

export interface EdDropdownOption {
    value: string;
    label: string;
}

const props = withDefaults(
    defineProps<{
        modelValue: string;
        options: EdDropdownOption[];
        placeholder?: string;
        ariaLabel?: string;
        variant?: "inline" | "outlined";
        disabled?: boolean;
    }>(),
    {
        placeholder: "SELECIONE",
        ariaLabel: "Selecionar opção",
        variant: "outlined",
        disabled: false,
    },
);

const emit = defineEmits<{
    (e: "update:modelValue", value: string): void;
}>();

const open = ref(false);
const rootRef = ref<HTMLElement | null>(null);
const triggerRef = ref<HTMLButtonElement | null>(null);
const menuRef = ref<HTMLUListElement | null>(null);
const menuStyle = ref<Record<string, string>>({});
const teleportTarget = ref<HTMLElement | string>("body");

const selectedLabel = computed(() => {
    const found = props.options.find((opt) => opt.value === props.modelValue);
    return found ? found.label : props.placeholder;
});

async function toggle() {
    if (props.disabled) return;
    open.value = !open.value;
    if (open.value) {
        await nextTick();
        updateMenuPosition();
    }
}

function close() {
    open.value = false;
}

function selectOption(value: string) {
    emit("update:modelValue", value);
    close();
}

function updateMenuPosition() {
    if (!open.value || !triggerRef.value || !menuRef.value) return;

    const triggerRect = triggerRef.value.getBoundingClientRect();
    const viewportPadding = 8;
    const menuNaturalHeight = menuRef.value.scrollHeight;
    const availableBelow = Math.max(
        0,
        window.innerHeight - triggerRect.bottom - viewportPadding,
    );
    const availableAbove = Math.max(0, triggerRect.top - viewportPadding);
    const opensAbove =
        availableBelow < Math.min(menuNaturalHeight, 280) &&
        availableAbove > availableBelow;
    const availableSpace = opensAbove ? availableAbove : availableBelow;
    const maxHeight = Math.max(
        80,
        Math.min(280, availableSpace || 280),
    );
    const renderedHeight = Math.min(menuNaturalHeight, maxHeight);
    const left = Math.min(
        Math.max(viewportPadding, triggerRect.left),
        Math.max(viewportPadding, window.innerWidth - triggerRect.width - viewportPadding),
    );

    menuStyle.value = {
        top: `${
            opensAbove
                ? Math.max(viewportPadding, triggerRect.top - renderedHeight - 4)
                : triggerRect.bottom + 4
        }px`,
        left: `${left}px`,
        width: `${Math.min(
            triggerRect.width,
            window.innerWidth - viewportPadding * 2,
        )}px`,
        maxHeight: `${maxHeight}px`,
    };
}

function onDocumentClick(event: MouseEvent) {
    if (!open.value || !rootRef.value) return;
    if (!rootRef.value.contains(event.target as Node)) {
        close();
    }
}

function onKeydown(event: KeyboardEvent) {
    if (event.key === "Escape" && open.value) {
        event.preventDefault();
        close();
    }
}

onMounted(() => {
    teleportTarget.value =
        (rootRef.value?.closest(".ed-shell") as HTMLElement | null) ||
        document.body;
    document.addEventListener("click", onDocumentClick);
    document.addEventListener("keydown", onKeydown);
    window.addEventListener("resize", updateMenuPosition);
    window.addEventListener("scroll", updateMenuPosition, true);
});

onBeforeUnmount(() => {
    document.removeEventListener("click", onDocumentClick);
    document.removeEventListener("keydown", onKeydown);
    window.removeEventListener("resize", updateMenuPosition);
    window.removeEventListener("scroll", updateMenuPosition, true);
});
</script>

<template>
    <div
        ref="rootRef"
        class="ed-dropdown"
        :class="[
            variant === 'outlined'
                ? 'ed-dropdown--outlined'
                : 'ed-dropdown--inline',
            { 'ed-dropdown--open': open },
        ]"
    >
        <button
            ref="triggerRef"
            type="button"
            class="ed-dropdown-trigger ed-label-md uppercase"
            :aria-label="ariaLabel"
            aria-haspopup="listbox"
            :aria-expanded="open"
            :disabled="disabled"
            @click.stop="toggle"
        >
            <span class="truncate">{{ selectedLabel }}</span>
            <Icon
                name="ph:caret-down-bold"
                class="ed-dropdown-caret w-3.5 h-3.5 shrink-0"
                :class="{ 'rotate-180': open }"
            />
        </button>

        <Teleport :to="teleportTarget">
            <ul
                v-if="open"
                ref="menuRef"
                role="listbox"
                :aria-label="ariaLabel"
                class="ed-dropdown-menu ed-scrollbar"
                :style="menuStyle"
                @click.stop
            >
                <li
                    v-for="opt in options"
                    :key="opt.value"
                    role="option"
                    :aria-selected="opt.value === modelValue"
                    class="ed-dropdown-option ed-label-md uppercase"
                    :class="{
                        'ed-dropdown-option--selected': opt.value === modelValue,
                    }"
                    @click.stop="selectOption(opt.value)"
                >
                    <span class="truncate">{{ opt.label }}</span>
                </li>
            </ul>
        </Teleport>
    </div>
</template>

<style scoped>
.ed-dropdown {
    position: relative;
    width: 100%;
}

.ed-dropdown-trigger {
    width: 100%;
    padding: 10px 14px;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    text-align: left;
    color: var(--ed-on-surface);
    background-color: transparent;
    border: none;
    cursor: pointer;
    transition: background-color 100ms ease-out, border-color 100ms ease-out;
}

.ed-dropdown--outlined .ed-dropdown-trigger {
    background-color: var(--ed-surface-lowest);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
}

.ed-dropdown--outlined .ed-dropdown-trigger:hover:not(:disabled),
.ed-dropdown--outlined.ed-dropdown--open .ed-dropdown-trigger {
    border-color: var(--ed-on-surface);
}

.ed-dropdown--inline .ed-dropdown-trigger:hover:not(:disabled),
.ed-dropdown--inline.ed-dropdown--open .ed-dropdown-trigger {
    background-color: var(--ed-surface-low);
}

.ed-dropdown-trigger:focus-visible {
    outline: 2px solid var(--ed-secondary);
    outline-offset: -2px;
}

.ed-dropdown-trigger:disabled {
    opacity: 0.45;
    cursor: not-allowed;
}

.ed-dropdown-caret {
    color: var(--ed-on-surface-variant);
    transition: transform 120ms ease-out;
}

.ed-dropdown-menu {
    position: fixed;
    z-index: 80;
    margin: 0;
    padding: 0;
    list-style: none;
    max-height: 280px;
    overflow-y: auto;
    border: 1px solid var(--ed-border-strong);
    border-radius: 4px;
    background-color: var(--ed-surface-lowest);
    box-shadow: 0 8px 24px rgba(0, 0, 0, 0.14);
}

.ed-dropdown-option {
    padding: 9px 14px;
    color: var(--ed-on-surface);
    cursor: pointer;
    display: flex;
    align-items: center;
    border-bottom: 1px solid var(--ed-outline-variant);
    transition: background-color 100ms ease-out, color 100ms ease-out;
}

.ed-dropdown-option:last-child {
    border-bottom: none;
}

.ed-dropdown-option:hover:not(.ed-dropdown-option--selected) {
    background-color: var(--ed-surface-container);
}

.ed-dropdown-option--selected {
    background-color: var(--ed-primary);
    color: var(--ed-on-primary);
}
</style>
