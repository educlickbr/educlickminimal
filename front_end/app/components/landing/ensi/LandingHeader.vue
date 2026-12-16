<script setup lang="ts">
/**
 * LandingHeader.vue - Header editorial da marca ENSI (.ed-shell)
 *
 * Segue o padrão editorial da antiga landing EduClick: sticky, alto contraste,
 * navegação com prefixo "/", alternador Claro/Escuro, menu mobile e CTA Área do Aluno.
 */
import { onBeforeUnmount, onMounted, ref, computed } from "vue";
import { useAppStore } from "~~/stores/app";

const props = defineProps<{
    logo?: string | null;
}>();

const store = useAppStore();
const mobileOpen = ref(false);
const localLogo = ref<string | null>(null);

const navLinks = [
    { id: "sobre", label: "Sobre a ENSI" },
    { id: "cursos", label: "Cursos" },
    { id: "diferenciais", label: "Diferenciais" },
    { id: "duvidas", label: "Dúvidas" },
    { id: "contato", label: "Contato" },
];

const currentLogo = computed(() => props.logo || localLogo.value);

function scrollTo(id: string) {
    mobileOpen.value = false;
    if (!import.meta.client) return;
    const el = document.getElementById(id);
    if (el) {
        el.scrollIntoView({ behavior: "smooth" });
    }
}

function scrollTop() {
    mobileOpen.value = false;
    if (!import.meta.client) return;
    window.scrollTo({ top: 0, behavior: "smooth" });
}

function onKeydown(event: KeyboardEvent) {
    if (event.key === "Escape" && mobileOpen.value) {
        mobileOpen.value = false;
    }
}

onMounted(async () => {
    document.addEventListener("keydown", onKeydown);
    if (!props.logo) {
        const { aplicarTemaDaEntidadePublica } = useTemaEntidade();
        const res = await aplicarTemaDaEntidadePublica();
        if (res.success && res.entidade?.branding) {
            localLogo.value =
                res.entidade.branding.logo_fechado ||
                res.entidade.branding.logo_aberto ||
                null;
        }
    }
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
            <!-- Marca ENSI -->
            <div class="flex items-center gap-3 sm:gap-4 min-w-0">
                <button
                    type="button"
                    class="flex items-center gap-2.5 shrink-0 ed-focus-ring rounded cursor-pointer bg-transparent border-0 p-0 text-left"
                    aria-label="Voltar ao topo"
                    @click="scrollTop"
                >
                    <img
                        v-if="currentLogo"
                        :src="currentLogo"
                        alt="ENSI Logo"
                        class="h-8 w-auto object-contain transition-all"
                        :class="{ 'ensi-logo--dark': store.isDark }"
                    />
                    <div
                        v-else
                        class="ed-brand-mark"
                    >
                        E
                    </div>
                    <div class="flex flex-col leading-none">
                        <span class="ed-font-headline text-base sm:text-lg tracking-wider ensi-brand-title">
                            ENSI
                        </span>
                        <span class="hidden sm:inline-block ed-label-sm uppercase ensi-brand-sub mt-0.5">
                            Saúde Integrada
                        </span>
                    </div>
                </button>
            </div>

            <!-- Navegação Desktop (estilo editorial com prefixo /) -->
            <nav
                aria-label="Seções da página"
                class="hidden lg:flex items-center gap-6 shrink-0"
            >
                <button
                    v-for="link in navLinks"
                    :key="link.id"
                    type="button"
                    class="ed-nav-link ed-label-sm inline-flex items-center gap-1.5 whitespace-nowrap"
                    @click="scrollTo(link.id)"
                >
                    <span class="ed-nav-slash" aria-hidden="true">/</span>
                    <span class="uppercase">{{ link.label }}</span>
                </button>
            </nav>

            <!-- Ações -->
            <div class="flex items-center gap-2 shrink-0">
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
                    class="ed-btn-primary inline-flex items-center gap-2 px-3.5 sm:px-4 py-2 ed-label-sm uppercase no-underline whitespace-nowrap"
                >
                    <Icon name="ph:user-bold" class="w-3.5 h-3.5" />
                    <span>Área do Aluno</span>
                </NuxtLink>

                <!-- Menu Mobile -->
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

        <!-- Drawer Mobile -->
        <Transition name="ed-mob-slide">
            <div v-if="mobileOpen" class="ed-mobile-panel lg:hidden">
                <nav
                    aria-label="Menu mobile"
                    class="max-w-7xl mx-auto px-4 sm:px-8 py-4 flex flex-col gap-1"
                >
                    <button
                        v-for="link in navLinks"
                        :key="link.id"
                        type="button"
                        class="ed-mob-link ed-label-md uppercase"
                        @click="scrollTo(link.id)"
                    >
                        <span>{{ link.label }}</span>
                        <Icon name="ph:arrow-right-bold" class="w-3.5 h-3.5 ensi-accent" />
                    </button>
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

.ensi-logo--dark {
    filter: brightness(0) invert(1);
}

.ensi-brand-title {
    color: var(--ed-on-surface);
}

.ensi-brand-sub {
    color: var(--ed-secondary);
    font-size: 10px;
}

.ensi-accent {
    color: var(--ed-secondary);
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
    padding: 12px 10px;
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
