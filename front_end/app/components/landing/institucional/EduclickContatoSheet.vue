<script setup lang="ts">
import "~/assets/css/educlick-landing.css";

const props = withDefaults(
    defineProps<{
        asOverlay?: boolean;
    }>(),
    {
        asOverlay: false,
    },
);

const emit = defineEmits<{
    (e: "close"): void;
}>();

if (!props.asOverlay) {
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
                href: "https://fonts.googleapis.com/css2?family=Geist+Mono:wght@400;500;600&family=Geist:wght@400;500;600;700&family=Newsreader:ital,opsz,wght@0,6..72,400;0,6..72,500;1,6..72,400&display=swap",
            },
        ],
    });
}

const form = reactive({
    personName: "",
    companyName: "",
    email: "",
    message: "",
});

const isSubmitting = ref(false);
const feedback = reactive<{ type: "success" | "error"; message: string }>({
    type: "success",
    message: "",
});

const steps = [
    {
        letter: "A",
        title: "Escuta do seu modelo",
        text: "Entendemos se a sua operação é livre, por projetos, técnica, seriada ou mista — e como funcionam seus eventos e espaços.",
    },
    {
        letter: "B",
        title: "Demonstração no seu cenário",
        text: "Mostramos os blocos do EduClick configurados para a sua realidade, sem apresentação genérica.",
    },
    {
        letter: "C",
        title: "Implantação modular",
        text: "Você ativa a base imediata e evoluímos juntos os fluxos e relatórios específicos com a casa/0.",
    },
];

function handleClose() {
    if (props.asOverlay) {
        emit("close");
    } else {
        navigateTo("/");
    }
}

const submitLead = async () => {
    if (isSubmitting.value) return;

    feedback.message = "";
    isSubmitting.value = true;

    try {
        await $fetch("/api/public/salvar-lead", {
            method: "POST",
            body: {
                personName: form.personName,
                companyName: form.companyName,
                email: form.email,
                message: form.message,
            },
        });

        form.personName = "";
        form.companyName = "";
        form.email = "";
        form.message = "";

        await navigateTo("/contato/sucesso", { replace: true });
    } catch (error) {
        const defaultMsg =
            "Não foi possível enviar agora. Tente novamente em instantes.";
        feedback.type = "error";
        feedback.message =
            (error as { data?: { message?: string } })?.data?.message ??
            defaultMsg;
    } finally {
        isSubmitting.value = false;
    }
};
</script>

<template>
    <div class="ed-home ed-contato-page">
        <header class="ed-sub-topbar">
            <div class="flex items-center gap-4">
                <button
                    type="button"
                    class="ed-home-close-btn"
                    aria-label="Fechar e voltar para a capa"
                    title="Fechar (Esc)"
                    @click="handleClose"
                >
                    <Icon name="ph:x-bold" class="w-5 h-5" />
                </button>
                <span
                    class="ed-home-mono text-xs uppercase tracking-wider"
                    style="color: var(--ec-ink-soft)"
                >
                    / CONTATO · CASA/0
                </span>
            </div>

            <NuxtLink to="/auth/login" class="ed-home-slash-btn">
                <span class="ed-home-slash-prefix" aria-hidden="true">/</span>
                <span class="ed-home-slash-label">Entrar</span>
            </NuxtLink>
        </header>

        <main class="ed-contato-main">
            <section class="flex flex-col gap-6">
                <div class="flex flex-col gap-3">
                    <h1 class="ed-home-serif text-4xl sm:text-5xl leading-[1.04]">
                        Vamos desenhar a operação da sua escola?
                    </h1>
                    <p
                        class="text-sm sm:text-base leading-relaxed"
                        style="color: var(--ec-ink-soft)"
                    >
                        Conte como funciona o seu modelo pedagógico ou quais
                        eventos, escalas e processos hoje dependem de planilhas
                        paralelas.
                    </p>
                </div>

                <hr class="ed-dashed-rule" />

                <ol class="flex flex-col gap-4 list-none p-0 m-0">
                    <li
                        v-for="step in steps"
                        :key="step.letter"
                        class="flex items-start gap-4"
                    >
                        <span class="ed-step-circle ed-home-mono">
                            {{ step.letter }}
                        </span>
                        <div class="flex flex-col gap-1">
                            <span
                                class="text-sm font-semibold"
                                style="color: var(--ec-ink)"
                            >
                                {{ step.title }}
                            </span>
                            <span
                                class="text-xs sm:text-sm leading-relaxed"
                                style="color: var(--ec-ink-soft)"
                            >
                                {{ step.text }}
                            </span>
                        </div>
                    </li>
                </ol>
            </section>

            <section>
                <form class="ed-contato-card" @submit.prevent="submitLead">
                    <div class="ed-contato-card-head">
                        <span class="ed-home-mono text-xs uppercase tracking-wider">
                            AGENDAR CONVERSA
                        </span>
                        <span
                            class="ed-home-mono text-xs uppercase"
                            style="color: var(--ec-ink-muted)"
                        >
                            RESPOSTA DIRETA · CASA/0
                        </span>
                    </div>

                    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                        <div class="flex flex-col gap-1.5">
                            <label
                                for="personName"
                                class="ed-home-mono text-[11px] uppercase"
                                style="color: var(--ec-ink-soft)"
                            >
                                Seu nome
                            </label>
                            <input
                                id="personName"
                                v-model.trim="form.personName"
                                type="text"
                                placeholder="Ex: Marina Costa"
                                required
                                class="ed-home-input"
                            />
                        </div>

                        <div class="flex flex-col gap-1.5">
                            <label
                                for="companyName"
                                class="ed-home-mono text-[11px] uppercase"
                                style="color: var(--ec-ink-soft)"
                            >
                                Escola ou instituto cultural
                            </label>
                            <input
                                id="companyName"
                                v-model.trim="form.companyName"
                                type="text"
                                placeholder="Ex: Escola Livre de Dança, Instituto..."
                                required
                                class="ed-home-input"
                            />
                        </div>
                    </div>

                    <div class="flex flex-col gap-1.5 mt-4">
                        <label
                            for="email"
                            class="ed-home-mono text-[11px] uppercase"
                            style="color: var(--ec-ink-soft)"
                        >
                            E-mail ou WhatsApp
                        </label>
                        <input
                            id="email"
                            v-model.trim="form.email"
                            type="text"
                            placeholder="contato@instituicao.com.br ou (11) 99999-9999"
                            required
                            class="ed-home-input"
                        />
                    </div>

                    <div class="flex flex-col gap-1.5 mt-4">
                        <label
                            for="message"
                            class="ed-home-mono text-[11px] uppercase"
                            style="color: var(--ec-ink-soft)"
                        >
                            O que você precisa organizar hoje?
                        </label>
                        <textarea
                            id="message"
                            v-model.trim="form.message"
                            rows="4"
                            placeholder="Ex: turmas modulares, diário com compensação, substituição docente, eventos ao vivo, estoque..."
                            required
                            class="ed-home-input"
                        />
                    </div>

                    <p
                        v-if="feedback.message"
                        role="status"
                        class="mt-4 px-3 py-2 text-xs border"
                        style="
                            border-color: var(--ec-line);
                            background-color: var(--ec-yellow);
                        "
                    >
                        {{ feedback.message }}
                    </p>

                    <button
                        type="submit"
                        :disabled="isSubmitting"
                        class="ed-home-submit w-full mt-5"
                    >
                        <span>
                            {{
                                isSubmitting
                                    ? "Enviando..."
                                    : "Enviar e agendar conversa"
                            }}
                        </span>
                        <Icon
                            v-if="!isSubmitting"
                            name="ph:arrow-right-bold"
                            class="w-4 h-4"
                        />
                    </button>
                </form>
            </section>
        </main>
    </div>
</template>

<style scoped>
.ed-contato-page {
    display: flex;
    flex-direction: column;
    min-height: 100dvh;
}

.ed-sub-topbar {
    width: 100%;
    max-width: 1440px;
    margin: 0 auto;
    padding: 20px 24px 0;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
}

@media (min-width: 1024px) {
    .ed-sub-topbar {
        padding: 24px 36px 0;
    }
}

.ed-contato-main {
    width: 100%;
    max-width: 1200px;
    margin: 0 auto;
    padding: 36px 24px 64px;
    display: grid;
    grid-template-columns: 1fr;
    gap: 40px;
    align-items: start;
}

@media (min-width: 1024px) {
    .ed-contato-main {
        padding: 48px 36px 72px;
        grid-template-columns: minmax(0, 5fr) minmax(0, 7fr);
        gap: 56px;
    }
}

.ed-dashed-rule {
    border: none;
    border-top: 1px dashed var(--ec-line-soft);
    margin: 0;
}

.ed-step-circle {
    width: 34px;
    height: 34px;
    border-radius: 9999px;
    border: 1px solid var(--ec-line);
    background-color: var(--ec-lilac);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    font-size: 12px;
    font-weight: 600;
    flex-shrink: 0;
}

.ed-contato-card {
    border: 1px solid var(--ec-line);
    background-color: var(--ec-card);
    padding: 28px;
    box-shadow: 6px 6px 0 rgba(27, 28, 26, 0.08);
}

.ed-contato-card-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding-bottom: 14px;
    margin-bottom: 18px;
    border-bottom: 1px dashed var(--ec-line-soft);
}
</style>
