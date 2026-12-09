<script setup lang="ts">
import { computed, onMounted, ref } from "vue";
import { useAppStore } from "../../stores/app";
import "~/assets/css/editorial.css";

const store = useAppStore();
const isMenuOpen = useState("menu-open", () => false);
const semAcesso = ref(false);
const sessionReady = ref(false);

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

onMounted(async () => {
    store.initTheme();
    try {
        await store.initSession();
        if (store.sem_acesso) {
            semAcesso.value = true;
            await store.logout();
        }
    } finally {
        sessionReady.value = true;
    }
});

async function handleLogout() {
    await store.logout();
    navigateTo("/auth/login");
}

const route = useRoute();
const pageSubtitle = computed(() => {
    if (route.path === "/formularios") return "Construtor de Formulários";
    if (route.path === "/crm") return "CRM Comercial";
    if (route.path === "/docentes") return "Gestão de Docentes";
    if (route.path === "/processos") return "Processos Seletivos";
    if (route.path === "/academico_oferta") return "Oferta Acadêmica";
    if (route.path === "/academico_calendario") return "Calendário Acadêmico";
    if (route.path === "/calendario-salas") return "Calendário de Salas";
    if (route.path === "/minhas_atividades") return "Ambiente de Estudos";
    return "Gestão Acadêmica";
});

const themeAttr = computed(() => (store.isDark ? "dark" : "light"));
</script>

<template>
    <div
        class="ed-shell ed-shell--locked min-h-screen lg:h-screen lg:overflow-hidden flex flex-col"
        :data-ed-theme="themeAttr"
    >
        <!-- Gate de produto: sem acesso -->
        <div
            v-if="semAcesso"
            class="fixed inset-0 z-50 flex items-center justify-center px-6"
            style="background: var(--ed-overlay)"
        >
            <div class="ed-gate-card max-w-sm w-full p-8 text-center">
                <div
                    class="w-12 h-12 rounded flex items-center justify-center mx-auto mb-4"
                    style="
                        background: var(--ed-warning-container);
                        color: var(--ed-on-warning-container);
                    "
                >
                    <Icon name="ph:warning-bold" class="w-6 h-6" />
                </div>
                <h2 class="ed-font-headline text-lg">Acesso indisponível</h2>
                <p
                    class="text-sm mt-2 leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Você está sendo deslogado: sua conta não tem acesso a este
                    produto nesta entidade.
                </p>
                <NuxtLink
                    to="/auth/login"
                    class="ed-btn-primary mt-6 inline-flex items-center justify-center px-6 py-2.5"
                >
                    Voltar ao login
                </NuxtLink>
            </div>
        </div>

        <!-- Full Page Menu Overlay -->
        <FullPageMenu
            v-if="sessionReady"
            :isOpen="isMenuOpen"
            @close="isMenuOpen = false"
        />

        <!-- Global Editorial Header -->
        <header class="ed-header sticky top-0 z-20 shrink-0">
            <div
                class="w-full px-4 sm:px-8 h-14 sm:h-16 flex items-center justify-between gap-3 sm:gap-4"
            >
                <div class="flex items-center gap-4 sm:gap-8 min-w-0">
                    <!-- Brand -->
                    <NuxtLink
                        to="/"
                        class="flex items-center gap-2.5 sm:gap-3 shrink-0 ed-focus-ring rounded"
                    >
                        <div class="ed-brand-mark">
                            <img
                                v-if="
                                    store.user &&
                                    store.imagem_user &&
                                    store.hash_base
                                "
                                :src="store.hash_base + store.imagem_user"
                                class="w-full h-full object-cover"
                                alt="Foto"
                            />
                            <span v-else>E</span>
                        </div>
                        <div class="flex flex-col leading-tight">
                            <span class="ed-label-md uppercase">EduClick</span>
                            <span
                                class="hidden sm:block ed-label-sm uppercase"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ pageSubtitle }}
                            </span>
                        </div>
                    </NuxtLink>

                    <!-- Header Tabs Slot (Desktop only; moves above content on mobile) -->
                    <div
                        v-if="$slots['header-tabs']"
                        class="hidden lg:block ed-header-tabs-wrap"
                    >
                        <slot name="header-tabs" />
                    </div>
                </div>

                <!-- Right Controls + Optional Header Actions -->
                <div class="flex items-center gap-2 sm:gap-3 shrink-0">
                    <div
                        v-if="$slots['header-actions']"
                        class="hidden sm:flex items-center gap-2"
                    >
                        <slot name="header-actions" />
                    </div>

                    <div
                        v-if="sessionReady && store.user"
                        class="flex items-center gap-1.5 sm:gap-2"
                    >
                        <button
                            type="button"
                            @click="store.toggleTheme()"
                            class="ed-icon-btn"
                            :aria-label="
                                store.isDark
                                    ? 'Alternar para modo claro'
                                    : 'Alternar para modo escuro'
                            "
                            :title="store.isDark ? 'Modo claro' : 'Modo escuro'"
                        >
                            <Icon
                                :name="
                                    store.isDark
                                        ? 'ph:sun-bold'
                                        : 'ph:moon-bold'
                                "
                                class="w-4 h-4"
                            />
                        </button>

                        <div class="hidden sm:inline-flex">
                            <button
                                type="button"
                                @click="handleLogout"
                                class="ed-icon-btn"
                                aria-label="Sair da conta"
                                title="Sair"
                            >
                                <Icon name="ph:sign-out-bold" class="w-4 h-4" />
                            </button>
                        </div>

                        <button
                            type="button"
                            @click="isMenuOpen = true"
                            class="ed-icon-btn"
                            aria-label="Abrir menu"
                            title="Menu"
                        >
                            <Icon name="ph:list-bold" class="w-4 h-4" />
                        </button>
                    </div>

                    <NuxtLink
                        v-else-if="sessionReady"
                        to="/auth/login"
                        class="ed-btn-primary px-4 py-2 ed-label-sm uppercase"
                    >
                        Entrar
                    </NuxtLink>
                </div>
            </div>
        </header>

        <!-- Wide Main Workspace (full width, scrollable) -->
        <main
            class="flex-1 min-h-0 w-full overflow-y-auto ed-scrollbar px-4 sm:px-8 py-4 sm:py-6 flex flex-col gap-4 sm:gap-6"
        >
            <!-- Mobile Tabs & Actions Row -->
            <div
                v-if="$slots['header-tabs'] || $slots['header-actions']"
                class="flex flex-col gap-3 lg:hidden shrink-0"
            >
                <div v-if="$slots['header-tabs']">
                    <slot name="header-tabs" />
                </div>
                <div
                    v-if="$slots['header-actions']"
                    class="flex sm:hidden items-center justify-end gap-2"
                >
                    <slot name="header-actions" />
                </div>
            </div>

            <div class="flex-1 flex flex-col min-w-0">
                <slot />
            </div>
        </main>

        <!-- Footer -->
        <footer class="ed-footer mt-auto">
            <div
                class="w-full px-4 sm:px-8 py-3 flex items-center justify-between gap-2"
            >
                <span class="ed-label-sm uppercase tabular-nums">
                    © {{ new Date().getFullYear() }} EDUCLICK
                </span>
                <span class="ed-label-sm uppercase">
                    <span class="sm:hidden">GESTÃO ACADÊMICA</span>
                    <span class="hidden sm:inline"
                        >SISTEMA DE GESTÃO ACADÊMICA</span
                    >
                </span>
            </div>
        </footer>
    </div>
</template>
