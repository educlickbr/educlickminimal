<script setup>
import { useAppStore } from "../../stores/app";
const store = useAppStore();
const isMenuOpen = useState("menu-open", () => false);
const semAcesso = ref(false);
const sessionReady = ref(false);

onMounted(async () => {
    store.initTheme();
    try {
        await store.initSession(); // Single BFF call for everything
        // Gate de produto (Fase F): sem acesso -> avisa e desloga
        if (store.sem_acesso) {
            semAcesso.value = true;
            await store.logout();
        }
    } finally {
        // O shell só passa a renderizar estado dependente da sessão depois da
        // hidratação. Assim o SSR e o primeiro render do cliente coincidem.
        sessionReady.value = true;
    }
});

async function handleLogout() {
    await store.logout();
    navigateTo("/auth/login");
}

const route = useRoute();
const pageTitle = computed(() => {
    if (route.path === "/") return "Dashboard";
    if (route.path === "/teste-layout") return "Teste de Layout";
    if (route.path === "/academico_oferta") return "Acadêmico - Oferta";
    if (route.path === "/academico_calendario") return "Acadêmico - Calendário";
    if (route.path === "/meus-processos") return "Minhas Inscrições";
    if (route.path === "/matriculas") return "Matrículas";
    if (route.path === "/calendario-salas") return "Calendário de Salas";
    if (route.path === "/docentes") return "Gestão de Docentes";
    if (route.path === "/minhas_atividades") return "Minhas Atividades";
    if (route.path.startsWith("/portal-docente")) return "Portal Docente";
    return "EduClick";
});
</script>

<template>
    <div
        class="relative h-screen bg-background flex flex-col md:flex-row gap-4 p-2 md:p-5 overflow-hidden font-sans text-text transition-colors duration-300"
    >
        <!-- Gate de produto: sem acesso (Fase F) -->
        <div
            v-if="semAcesso"
            class="absolute inset-0 z-50 flex items-center justify-center bg-background/95 backdrop-blur-sm px-6"
        >
            <div
                class="max-w-sm w-full bg-div-15 border border-divider rounded-xl p-8 text-center shadow-2xl"
            >
                <div
                    class="w-12 h-12 rounded-full bg-warning/15 border border-warning/25 flex items-center justify-center mx-auto mb-4"
                >
                    <Icon name="ph:warning-bold" class="w-6 h-6 text-warning" />
                </div>
                <h2 class="text-lg font-black text-text">
                    Acesso indisponível
                </h2>
                <p class="text-sm text-secondary/70 mt-2 leading-relaxed">
                    Você está sendo deslogado: sua conta não tem acesso a este
                    produto nesta entidade.
                </p>
                <NuxtLink
                    to="/auth/login"
                    class="mt-6 inline-block text-[10px] font-black uppercase tracking-widest text-text bg-div-15 border border-divider px-8 py-4 rounded-lg hover:bg-div-30 hover:text-primary transition-all"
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

        <!-- Main Content Panel (Contains Header + Content) -->
        <main
            class="flex-1 flex flex-col gap-4 h-full overflow-hidden relative"
        >
            <header
                class="bg-transparent md:bg-div-15 px-2 py-1 md:px-4 md:py-3 rounded-xl shrink-0 flex items-center justify-between shadow-none md:shadow-sm border-0 md:border border-divider transition-all"
            >
                <!-- Brand / User Avatar -->
                <div class="flex items-center gap-3">
                    <div
                        class="hidden md:flex w-8 h-8 rounded bg-primary/10 text-primary items-center justify-center font-bold text-sm shadow-sm border border-primary/10 overflow-hidden relative"
                    >
                        <img
                            v-if="
                                store.user &&
                                store.imagem_user &&
                                store.hash_base
                            "
                            :src="store.hash_base + store.imagem_user"
                            class="w-full h-full object-cover absolute inset-0"
                            alt="Foto"
                        />
                        <span v-else>E</span>
                    </div>
                    <div class="flex flex-col leading-none gap-0.5">
                        <h1
                            class="text-[12px] md:text-xs font-black text-primary uppercase tracking-[0.2em]"
                        >
                            {{ pageTitle }}
                        </h1>
                        <p
                            class="text-[10px] md:text-[10px] text-secondary font-bold opacity-80"
                        >
                            EduClick
                        </p>
                    </div>
                </div>

                <!-- Right Controls: Only Menu Button -->
                <div class="flex items-center">
                    <!-- Auth State Buttons -->
                    <div v-if="sessionReady && store.user" class="flex items-center gap-2">
                        <!-- Theme Toggle -->
                        <button
                            @click="store.toggleTheme()"
                            class="w-10 h-10 flex items-center justify-center rounded-lg text-secondary hover:text-primary hover:bg-div-30 transition-all"
                            :title="store.isDark ? 'Modo claro' : 'Modo escuro'"
                        >
                            <Icon
                                :name="store.isDark ? 'ph:sun-bold' : 'ph:moon-bold'"
                                class="w-5 h-5"
                            />
                        </button>

                        <!-- Logout Button -->
                        <button
                            @click="handleLogout"
                            class="w-10 h-10 flex items-center justify-center rounded-lg text-secondary hover:text-red-400 hover:bg-red-400/10 transition-all"
                            title="Sair"
                        >
                            <Icon name="ph:sign-out-bold" class="w-5 h-5" />
                        </button>

                        <!-- Menu Trigger (Far Right) -->
                        <button
                            @click="isMenuOpen = true"
                            class="w-10 h-10 flex flex-col items-center justify-center gap-1.5 rounded-lg text-secondary hover:text-primary hover:bg-div-30 transition-all group"
                            title="Menu"
                        >
                            <span
                                class="w-5 h-0.5 bg-current rounded-full transition-all group-hover:w-6"
                            ></span>
                            <span
                                class="w-5 h-0.5 bg-current rounded-full transition-all group-hover:w-4"
                            ></span>
                            <span
                                class="w-5 h-0.5 bg-current rounded-full transition-all group-hover:w-6"
                            ></span>
                        </button>
                    </div>

                    <NuxtLink
                        v-else-if="sessionReady"
                        to="/auth/login"
                        class="flex items-center gap-2 text-[10px] font-black uppercase tracking-wider text-text hover:text-primary bg-div-30 px-3 py-1.5 rounded transition-all hover:bg-div-30/80 border border-transparent hover:border-divider"
                    >
                        <span>Entrar</span>
                    </NuxtLink>
                </div>
            </header>

            <!-- Main Scrollable Content -->
            <div
                class="flex-1 overflow-y-auto rounded-xl custom-scrollbar flex flex-col gap-4 px-1"
            >
                <slot />

                <footer
                    class="py-6 text-center text-[9px] uppercase tracking-widest text-secondary/40 font-bold border-t border-divider mt-auto"
                >
                    © {{ new Date().getFullYear() }} EduClick
                </footer>
            </div>
        </main>

        <!-- Sidebar (Right Side) -->
        <aside
            class="w-full md:w-[320px] lg:w-[380px] shrink-0 hidden lg:flex flex-col gap-4 h-full"
        >
            <div
                class="bg-div-15 h-full rounded-xl border border-divider p-5 shadow-sm overflow-y-auto flex flex-col gap-6"
            >
                <slot name="sidebar">
                    <!-- Default Content / Skeleton can go here if needed -->
                </slot>
            </div>
        </aside>
    </div>
</template>

<style scoped>
.custom-scrollbar::-webkit-scrollbar {
    width: 4px;
}
.custom-scrollbar::-webkit-scrollbar-thumb {
    background: rgba(var(--color-secondary-rgb), 0.1);
    border-radius: 10px;
}
.custom-scrollbar::-webkit-scrollbar-track {
    background: transparent;
}
</style>
