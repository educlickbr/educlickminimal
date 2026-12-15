<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref } from "vue";
import { useAppStore } from "~~/stores/app";

const store = useAppStore();
const mobileOpen = ref(false);

const navLinks = [
    { id: "arquitetura", label: "Arquitetura" },
    { id: "vitrine", label: "Eventos Ao Vivo" },
    { id: "modulos", label: "Módulos" },
    { id: "diferencial", label: "casa/0" },
];

function scrollTo(id: string, focusInput = false) {
    mobileOpen.value = false;
    const el = document.getElementById(id);
    if (!el) return;
    el.scrollIntoView({ behavior: "smooth" });
    if (focusInput) {
        setTimeout(() => {
            document.getElementById("personName")?.focus();
        }, 450);
    }
}

function scrollTop() {
    mobileOpen.value = false;
    window.scrollTo({ top: 0, behavior: "smooth" });
}

function onKeydown(event: KeyboardEvent) {
    if (event.key === "Escape" && mobileOpen.value) {
        mobileOpen.value = false;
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
    <header class="ed-landing-header sticky top-0 z-40">
        <div
            class="w-full max-w-7xl mx-auto px-4 sm:px-8 h-16 flex items-center justify-between gap-3 sm:gap-6"
        >
            <!-- Marca -->
            <div class="flex items-center gap-3 sm:gap-5 min-w-0">
                <button
                    type="button"
                    class="flex items-center gap-2.5 shrink-0 ed-focus-ring rounded cursor-pointer bg-transparent border-0 p-0"
                    aria-label="Voltar ao topo"
                    @click="scrollTop"
                >
                    <img
                        src="/educlick_logo.png"
                        alt="EduClick"
                        class="ed-logo-img h-7 sm:h-8 w-auto"
                        :class="{ 'ed-logo-img--light': !store.isDark }"
                    />
                </button>
                <span
                    class="hidden xl:inline-flex ed-label-sm uppercase ed-header-tag"
                >
                    ESCOLAS LIVRES · CULTURA
                </span>
            </div>

            <!-- Navegação Desktop (estilo editorial com prefixo /) -->
            <nav
                aria-label="Seções da página"
                class="hidden lg:flex items-center gap-6"
            >
                <button
                    v-for="link in navLinks"
                    :key="link.id"
                    type="button"
                    class="ed-nav-link ed-label-sm inline-flex items-center gap-1.5"
                    @click="scrollTo(link.id)"
                >
                    <span class="ed-nav-slash" aria-hidden="true">/</span>
                    <span class="uppercase">{{ link.label }}</span>
                </button>
            </nav>

            <!-- Ações -->
            <div class="flex items-center gap-1.5 sm:gap-2.5 shrink-0">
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

                <NuxtLink
                    to="/auth/login"
                    class="hidden sm:inline-flex items-center justify-center ed-btn-secondary px-3.5 py-2 ed-label-sm uppercase no-underline"
                >
                    Entrar
                </NuxtLink>

                <button
                    type="button"
                    class="ed-btn-primary inline-flex items-center gap-1.5 px-3.5 sm:px-4 py-2 ed-label-sm uppercase"
                    @click="scrollTo('contato', true)"
                >
                    <span>Agendar demo</span>
                    <Icon
                        name="ph:arrow-right-bold"
                        class="w-3.5 h-3.5 hidden sm:inline"
                    />
                </button>

                <button
                    type="button"
                    class="ed-icon-btn lg:hidden"
                    :aria-expanded="mobileOpen"
                    aria-label="Abrir menu de navegação"
                    @click="mobileOpen = !mobileOpen"
                >
                    <Icon
                        :name="mobileOpen ? 'ph:x-bold' : 'ph:list-bold'"
                        class="w-4 h-4"
                    />
                </button>
            </div>
        </div>

        <!-- Menu Mobile -->
        <Transition name="ed-mob-slide">
            <div v-if="mobileOpen" class="ed-mobile-panel lg:hidden">
                <nav
                    aria-label="Navegação mobile"
                    class="px-4 py-3 flex flex-col gap-1"
                >
                    <button
                        v-for="link in navLinks"
                        :key="'mob_' + link.id"
                        type="button"
                        class="ed-mob-link ed-label-sm uppercase"
                        @click="scrollTo(link.id)"
                    >
                        <span class="inline-flex items-center gap-1.5">
                            <span class="ed-nav-slash" aria-hidden="true">/</span>
                            <span>{{ link.label }}</span>
                        </span>
                        <Icon
                            name="ph:arrow-right-bold"
                            class="w-3.5 h-3.5"
                            style="color: var(--ed-outline)"
                        />
                    </button>

                    <div
                        class="pt-2 mt-2 border-t flex items-center gap-2"
                        style="border-color: var(--ed-outline-variant)"
                    >
                        <NuxtLink
                            to="/auth/login"
                            class="ed-btn-secondary flex-1 py-2.5 text-center ed-label-sm uppercase no-underline"
                            @click="mobileOpen = false"
                        >
                            Entrar
                        </NuxtLink>
                        <button
                            type="button"
                            class="ed-btn-primary flex-1 py-2.5 ed-label-sm uppercase"
                            @click="scrollTo('contato', true)"
                        >
                            Agendar demo
                        </button>
                    </div>
                </nav>
            </div>
        </Transition>
    </header>
</template>

<style scoped>
.ed-landing-header {
    background-color: var(--ed-header-bg);
    border-bottom: 1px solid var(--ed-header-border);
}

.ed-logo-img--light {
    filter: brightness(0.14);
}

.ed-header-tag {
    padding-left: 16px;
    border-left: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-nav-link {
    background: transparent;
    border: none;
    padding: 6px 2px;
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition: color 140ms ease-out;
}

.ed-nav-slash {
    color: var(--ed-secondary);
    font-weight: 600;
}

.ed-nav-link:hover {
    color: var(--ed-on-surface);
}

.ed-mobile-panel {
    background-color: var(--ed-header-bg);
    border-top: 1px solid var(--ed-outline-variant);
    border-bottom: 1px solid var(--ed-header-border);
}

.ed-mob-link {
    display: flex;
    align-items: center;
    justify-content: space-between;
    width: 100%;
    padding: 11px 10px;
    border-radius: 4px;
    background: transparent;
    border: 1px solid transparent;
    color: var(--ed-on-surface);
    text-align: left;
    cursor: pointer;
}

.ed-mob-link:hover {
    background-color: var(--ed-surface-low);
    border-color: var(--ed-outline-variant);
}

.ed-mob-slide-enter-active,
.ed-mob-slide-leave-active {
    transition:
        opacity 150ms ease-out,
        transform 160ms ease-out;
}

.ed-mob-slide-enter-from,
.ed-mob-slide-leave-to {
    opacity: 0;
    transform: translateY(-6px);
}
</style>
