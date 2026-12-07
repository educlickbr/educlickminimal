<script setup lang="ts">
import { computed } from "vue";
import { useAppStore } from "~~/stores/app";
import "~/assets/css/editorial.css";

withDefaults(
    defineProps<{
        eyebrow?: string;
        entityName?: string | null;
        backTo?: string;
        backLabel?: string;
    }>(),
    {
        eyebrow: "ACESSO",
        entityName: null,
        backTo: "/",
        backLabel: "Início",
    },
);

useHead({
    link: [
        { rel: "preconnect", href: "https://fonts.googleapis.com" },
        {
            rel: "preconnect",
            href: "https://fonts.gstatic.com",
            crossorigin: "",
        },
        {
            rel: "stylesheet",
            href: "https://fonts.googleapis.com/css2?family=Geist+Mono:wght@400;500;600&family=Geist:wght@400;500;600;700&family=Raleway:wght@700;800&display=swap",
        },
    ],
});

const store = useAppStore();
const themeAttr = computed(() => (store.isDark ? "dark" : "light"));
</script>

<template>
    <div
        class="ed-shell ed-auth-root min-h-screen min-h-[100dvh] flex flex-col relative overflow-x-hidden"
        :data-ed-theme="themeAttr"
    >
        <div class="ed-auth-grid-bg" aria-hidden="true" />

        <!-- Topbar editorial minimalista -->
        <header class="ed-auth-header relative z-10 shrink-0">
            <div
                class="w-full max-w-7xl mx-auto px-4 sm:px-8 h-16 flex items-center justify-between gap-3"
            >
                <NuxtLink
                    :to="backTo"
                    class="ed-back-link ed-label-sm uppercase ed-focus-ring rounded no-underline inline-flex items-center gap-2"
                >
                    <Icon name="ph:arrow-left-bold" class="w-3.5 h-3.5" />
                    <span>{{ backLabel }}</span>
                </NuxtLink>

                <div class="flex items-center gap-2.5 min-w-0">
                    <img
                        src="/educlick_logo.png"
                        alt="EduClick"
                        class="ed-logo-img h-6 w-auto hidden sm:block"
                    />
                    <span
                        v-if="entityName"
                        class="ed-entity-badge ed-label-sm uppercase truncate max-w-[160px] sm:max-w-[220px]"
                    >
                        {{ entityName }}
                    </span>
                </div>

                <button
                    type="button"
                    class="ed-icon-btn"
                    :aria-label="
                        store.isDark
                            ? 'Alternar para modo claro'
                            : 'Alternar para modo escuro'
                    "
                    :title="store.isDark ? 'Modo claro' : 'Modo escuro'"
                    @click="store.toggleTheme()"
                >
                    <Icon
                        :name="store.isDark ? 'ph:sun-bold' : 'ph:moon-bold'"
                        class="w-4 h-4"
                    />
                </button>
            </div>
        </header>

        <!-- Área central do card -->
        <main
            class="flex-1 flex flex-col items-center justify-center px-4 sm:px-6 py-8 sm:py-12 relative z-10"
        >
            <div class="w-full max-w-[440px] flex flex-col gap-5">
                <section class="ed-auth-card">
                    <div class="ed-auth-topbar" aria-hidden="true" />

                    <div
                        class="ed-auth-meta px-6 sm:px-8 pt-6 pb-3 flex items-center justify-between gap-2 border-b"
                        style="border-color: var(--ed-outline-variant)"
                    >
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-secondary)"
                        >
                            {{ eyebrow }}
                        </span>
                        <span
                            class="ed-label-sm uppercase truncate"
                            style="color: var(--ed-outline)"
                        >
                            {{ entityName || "EDUCLICK" }}
                        </span>
                    </div>

                    <div class="p-6 sm:p-8">
                        <slot />
                    </div>
                </section>

                <slot name="below" />
            </div>
        </main>

        <!-- Footer -->
        <footer class="ed-auth-footer relative z-10 shrink-0">
            <div
                class="w-full max-w-7xl mx-auto px-4 sm:px-8 py-4 flex items-center justify-between gap-2"
            >
                <span
                    class="ed-label-sm uppercase tabular-nums"
                    style="color: var(--ed-outline)"
                >
                    © {{ new Date().getFullYear() }} EDUCLICK
                </span>
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-outline)"
                >
                    ACESSO SEGURO
                </span>
            </div>
        </footer>
    </div>
</template>

<style scoped>
.ed-auth-root {
    background-color: var(--ed-surface);
    color: var(--ed-on-surface);
}

.ed-auth-grid-bg {
    position: absolute;
    inset: 0;
    background-image: radial-gradient(
        var(--ed-outline-variant) 1px,
        transparent 1px
    );
    background-size: 24px 24px;
    opacity: 0.4;
    pointer-events: none;
}

.ed-auth-header {
    background-color: var(--ed-header-bg);
    border-bottom: 1px solid var(--ed-header-border);
}

.ed-auth-footer {
    background-color: var(--ed-header-bg);
    border-top: 1px solid var(--ed-outline-variant);
}

.ed-shell[data-ed-theme="light"] .ed-logo-img {
    filter: brightness(0.14);
}

.ed-back-link {
    color: var(--ed-on-surface-variant);
    padding: 4px 6px;
    transition: color 140ms ease-out;
}

.ed-back-link:hover {
    color: var(--ed-secondary);
}

.ed-entity-badge {
    padding: 3px 8px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
}

.ed-auth-card {
    position: relative;
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
}

.ed-auth-topbar {
    height: 3px;
    width: 100%;
    background-color: var(--ed-secondary);
}

.ed-auth-meta {
    background-color: var(--ed-surface-low);
}
</style>
