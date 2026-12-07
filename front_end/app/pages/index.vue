<script setup lang="ts">
import { useAppStore } from "../../stores/app";
import LandingEnsiEnsiLanding from "~/components/landing/ensi/EnsiLanding.vue";
import "~/assets/css/editorial.css";

definePageMeta({
    layout: false,
});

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
const user = useSupabaseUser();

const ready = ref(false);
const showLanding = ref(false);
const isEnsi = ref(false);
const themeAttr = computed(() => (store.isDark ? "dark" : "light"));

onMounted(async () => {
    try {
        const { aplicarTemaDaEntidadePublica } = useTemaEntidade();
        const temaRes = await aplicarTemaDaEntidadePublica();
        if (temaRes.success && temaRes.entidade) {
            const nome = (temaRes.entidade.nome || "").toLowerCase();
            if (nome.includes("ensi")) {
                isEnsi.value = true;
            }
            const docTheme =
                document.documentElement.getAttribute("data-theme");
            store.isDark = docTheme !== "light";
        } else {
            store.initTheme();
        }

        await store.initSession();

        // Gate de produto (Fase F): sem acesso -> desloga e volta à landing
        if (store.sem_acesso) {
            await store.logout();
            showLanding.value = true;
            ready.value = true;
            return;
        }

        if (user.value) {
            // Logado: primeira página pós-login = rota_inicial da entidade ativa.
            // Se for '/' (default), mantém exibindo o menu como hoje (evita loop).
            const rotaInicial = store.rota_inicial;
            if (rotaInicial && rotaInicial !== "/") {
                await navigateTo(rotaInicial);
                return;
            }
            showLanding.value = false;
        } else {
            showLanding.value = true;
        }
    } catch (err) {
        console.error("[index] Erro na inicialização:", err);
        showLanding.value = true;
    }
    ready.value = true;
});
</script>

<template>
    <div>
        <div
            v-if="!ready"
            class="ed-shell h-screen w-full flex items-center justify-center"
            :data-ed-theme="themeAttr"
        >
            <div class="ed-spinner" />
        </div>

        <FullPageMenu
            v-else-if="!showLanding"
            :isOpen="true"
            :isStatic="true"
        />

        <!-- Tenant Ensi preservado integralmente conforme solicitado -->
        <div
            v-else-if="isEnsi"
            class="bg-background min-h-screen text-text font-sans antialiased overflow-x-hidden"
        >
            <LandingEnsiEnsiLanding />
        </div>

        <!-- Landing Institucional EduClick no Design System Editorial -->
        <div
            v-else
            class="ed-shell min-h-screen flex flex-col overflow-x-hidden"
            :data-ed-theme="themeAttr"
        >
            <LandingInstitucionalLandingHeader />
            <main class="flex-1">
                <LandingInstitucionalLandingHero />
                <LandingInstitucionalLandingDor />
                <LandingInstitucionalLandingCore />
                <LandingInstitucionalLandingFuncionalidades />
                <LandingInstitucionalLandingDiferencial />
                <LandingInstitucionalLandingFormulario />
            </main>
            <LandingInstitucionalLandingFooter />
        </div>
    </div>
</template>

<style scoped>
/* SFC Style */
</style>
