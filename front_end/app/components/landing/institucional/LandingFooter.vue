<script setup lang="ts">
import { useAppStore } from "~~/stores/app";

const store = useAppStore();
</script>

<template>
    <footer class="ed-landing-footer">
        <div
            class="max-w-7xl mx-auto px-4 sm:px-8 py-8 sm:py-10 flex flex-col sm:flex-row items-center justify-between gap-6"
        >
            <!-- Logo & Desenvolvido por -->
            <div class="flex flex-col sm:flex-row items-center gap-4">
                <img
                    src="/educlick_logo.png"
                    alt="EduClick"
                    class="ed-logo-img h-6 w-auto"
                    :class="{ 'ed-logo-img--light': !store.isDark }"
                />
                <span
                    class="hidden sm:inline-block h-4 w-px"
                    style="background-color: var(--ed-outline-variant)"
                />
                <p
                    class="text-xs"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Um sistema vivo da
                    <a
                        href="https://casazero.studio"
                        target="_blank"
                        rel="noopener noreferrer"
                        class="ed-footer-link font-semibold ml-1"
                    >
                        casa/0
                    </a>
                </p>
            </div>

            <!-- Links & Copyright -->
            <div class="flex flex-wrap items-center justify-center gap-4">
                <a
                    href="https://casazero.studio"
                    target="_blank"
                    rel="noopener noreferrer"
                    class="ed-footer-link ed-label-sm uppercase inline-flex items-center gap-1"
                >
                    <span>casazero.studio</span>
                    <span>→</span>
                </a>
                <span
                    class="ed-label-sm uppercase tabular-nums"
                    style="color: var(--ed-outline)"
                >
                    © {{ new Date().getFullYear() }} casa/0 · Arquitetura
                    Modular para Educação e Cultura
                </span>
            </div>
        </div>
    </footer>
</template>

<style scoped>
.ed-landing-footer {
    background-color: var(--ed-header-bg);
    border-top: 1px solid var(--ed-header-border);
}

.ed-logo-img--light {
    filter: brightness(0.14);
}

.ed-footer-link {
    color: var(--ed-on-surface);
    text-decoration: none;
    transition: color 140ms ease-out;
}

.ed-footer-link:hover {
    color: var(--ed-secondary);
}
</style>
