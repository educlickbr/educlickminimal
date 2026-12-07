<script setup lang="ts">
import { useAppStore } from "../../../stores/app";
import "~/assets/css/editorial.css";

definePageMeta({
    layout: false,
    pageTransition: {
        name: "fade",
        mode: "out-in",
    },
});

const store = useAppStore();
const themeAttr = computed(() => (store.isDark ? "dark" : "light"));

onMounted(async () => {
    try {
        const { aplicarTemaDaEntidadePublica } = useTemaEntidade();
        const result = await aplicarTemaDaEntidadePublica();

        if (result.success) {
            const docTheme = document.documentElement.getAttribute("data-theme");
            store.isDark = docTheme !== "light";
        } else {
            store.initTheme();
        }
    } catch {
        store.initTheme();
    }
});

const voltarAoInicio = () =>
    navigateTo("/", {
        replace: true,
    });
</script>

<template>
    <div
        class="ed-shell min-h-screen flex items-center justify-center px-4 sm:px-8"
        :data-ed-theme="themeAttr"
    >
        <main class="w-full max-w-xl">
            <section class="ed-contact-success-card text-center">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-secondary)"
                >
                    06 / CONTATO RECEBIDO
                </span>

                <div
                    class="ed-contact-success-icon"
                    role="img"
                    aria-label="Contato enviado com sucesso"
                >
                    <Icon name="ph:check-bold" class="w-7 h-7" />
                </div>

                <div class="flex flex-col gap-2">
                    <h1
                        class="ed-font-headline text-2xl sm:text-4xl leading-tight"
                        style="color: var(--ed-on-surface)"
                    >
                        Contato enviado com sucesso
                    </h1>
                    <p
                        class="text-sm sm:text-base leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Recebemos seus dados e entraremos em contato em breve.
                    </p>
                </div>

                <button
                    type="button"
                    class="ed-btn-primary w-full py-3.5 px-6 ed-label-md uppercase"
                    @click="voltarAoInicio"
                >
                    Voltar ao início
                </button>
            </section>
        </main>
    </div>
</template>

<style scoped>
.ed-contact-success-card {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 20px;
    padding: 32px 24px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

.ed-contact-success-icon {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 64px;
    height: 64px;
    border: 1px solid var(--ed-success);
    border-radius: 4px;
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}
</style>
