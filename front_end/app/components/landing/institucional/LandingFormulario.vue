<script setup lang="ts">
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

const nextStepsList = [
    {
        code: "01. ESCUTA DO SEU MODELO",
        text: "Entendemos se a sua operação é livre, PBL, seriada ou mista — e como funcionam seus eventos e espaços.",
    },
    {
        code: "02. DEMONSTRAÇÃO NO SEU CENÁRIO",
        text: "Mostramos os blocos do EduClick configurados para a sua realidade, sem apresentação genérica.",
    },
    {
        code: "03. IMPLANTAÇÃO MODULAR",
        text: "Você ativa o núcleo imediato e evoluímos juntos os fluxos específicos da sua instituição.",
    },
];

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
    <section
        id="contato"
        class="px-4 sm:px-8 py-16 sm:py-24"
        style="background-color: var(--ed-surface-low)"
    >
        <div
            class="max-w-7xl mx-auto grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-12 items-start"
        >
            <!-- Contexto Esquerda -->
            <div class="lg:col-span-5 flex flex-col gap-6">
                <div>
                    <span
                        class="ed-label-sm uppercase inline-block mb-3"
                        style="color: var(--ed-secondary)"
                    >
                        05 / CONTATO
                    </span>
                    <h2
                        class="ed-font-headline text-2xl sm:text-4xl leading-[1.12] mb-3"
                        style="color: var(--ed-on-surface)"
                    >
                        Vamos desenhar a operação da sua escola ou centro
                        cultural?
                    </h2>
                    <p
                        class="text-sm sm:text-base leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Conte como funciona o seu modelo pedagógico ou quais
                        eventos e processos hoje dependem de planilhas
                        paralelas.
                    </p>
                </div>

                <ol class="flex flex-col gap-2.5">
                    <li
                        v-for="step in nextStepsList"
                        :key="step.code"
                        class="ed-step-card"
                    >
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-secondary)"
                        >
                            {{ step.code }}
                        </span>
                        <p
                            class="text-xs sm:text-sm leading-relaxed"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ step.text }}
                        </p>
                    </li>
                </ol>
            </div>

            <!-- Formulário Direita -->
            <div class="lg:col-span-7">
                <form class="ed-form-card" @submit.prevent="submitLead">
                    <div
                        class="flex items-center justify-between gap-2 pb-4 mb-5 border-b"
                        style="border-color: var(--ed-outline-variant)"
                    >
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-secondary)"
                        >
                            AGENDAR DEMONSTRAÇÃO
                        </span>
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-outline)"
                        >
                            RESPOSTA DIRETA · CASA/0
                        </span>
                    </div>

                    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                        <div class="flex flex-col gap-1.5">
                            <label
                                for="personName"
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                Seu nome
                            </label>
                            <input
                                id="personName"
                                v-model.trim="form.personName"
                                type="text"
                                placeholder="Ex: Marina Costa"
                                required
                                class="ed-input"
                            />
                        </div>

                        <div class="flex flex-col gap-1.5">
                            <label
                                for="companyName"
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                Instituição, escola ou centro cultural
                            </label>
                            <input
                                id="companyName"
                                v-model.trim="form.companyName"
                                type="text"
                                placeholder="Ex: Escola Livre de Cinema, Centro Cultural..."
                                required
                                class="ed-input"
                            />
                        </div>
                    </div>

                    <div class="flex flex-col gap-1.5 mt-4">
                        <label
                            for="email"
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            E-mail ou WhatsApp
                        </label>
                        <input
                            id="email"
                            v-model.trim="form.email"
                            type="text"
                            placeholder="contato@instituicao.com.br ou (11) 99999-9999"
                            required
                            class="ed-input"
                        />
                    </div>

                    <div class="flex flex-col gap-1.5 mt-4">
                        <label
                            for="message"
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            O que você precisa organizar hoje?
                        </label>
                        <textarea
                            id="message"
                            v-model.trim="form.message"
                            rows="4"
                            placeholder="Ex: turmas modulares, ensino PBL, eventos ao vivo, secretaria, estoque..."
                            required
                            class="ed-input ed-textarea"
                        />
                    </div>

                    <p
                        v-if="feedback.message"
                        role="status"
                        class="mt-4 px-4 py-3 text-xs font-semibold rounded"
                        :class="
                            feedback.type === 'success'
                                ? 'ed-feedback--ok'
                                : 'ed-feedback--err'
                        "
                    >
                        {{ feedback.message }}
                    </p>

                    <button
                        type="submit"
                        :disabled="isSubmitting"
                        class="ed-btn-primary w-full py-3.5 px-6 mt-5 inline-flex items-center justify-center gap-2 ed-label-md uppercase"
                    >
                        <span
                            v-if="isSubmitting"
                            class="ed-btn-spinner"
                            aria-hidden="true"
                        />
                        <span>
                            {{
                                isSubmitting
                                    ? "Enviando..."
                                    : "Agendar demonstração"
                            }}
                        </span>
                        <Icon
                            v-if="!isSubmitting"
                            name="ph:arrow-right-bold"
                            class="w-4 h-4"
                        />
                    </button>
                </form>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ed-step-card {
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    display: flex;
    flex-direction: column;
    gap: 3px;
}

.ed-form-card {
    padding: 24px;
    border-radius: 4px;
    border: 1px solid var(--ed-aside-border);
    background-color: var(--ed-card-bg);
}

.ed-textarea {
    resize: vertical;
    min-height: 108px;
}

.ed-feedback--ok {
    border: 1px solid var(--ed-success);
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}

.ed-feedback--err {
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid currentColor;
    border-top-color: transparent;
    animation: edBtnSpin 0.75s linear infinite;
}

@keyframes edBtnSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
