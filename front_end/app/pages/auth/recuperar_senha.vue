<script setup lang="ts">
import { useToast } from "~/composables/useToast";
import { usePasswordRecovery } from "~/composables/auth/usePasswordRecovery";
import { useAppStore } from "~~/stores/app";
import EdAuthShell from "~/components/auth/EdAuthShell.vue";

definePageMeta({ layout: false });

const router = useRouter();
const store = useAppStore();
const { showToast } = useToast();
const { loading, requestPasswordReset } = usePasswordRecovery();

const email = ref("");
const entityName = ref<string | null>(null);

// Aplica o tema/branding da entidade (via BFF) quando deslogado;
// se não houver entidade resolvida, respeita a preferência manual.
onMounted(async () => {
    const { aplicarTemaDaEntidadePublica } = useTemaEntidade();
    const aplicouEntidade = await aplicarTemaDaEntidadePublica();
    if (aplicouEntidade?.success) {
        entityName.value = aplicouEntidade.entidade?.nome || null;
        const docTheme = document.documentElement.getAttribute("data-theme");
        store.isDark = docTheme !== "light";
    } else {
        store.initTheme();
    }
});

const handleRecover = async () => {
    try {
        await requestPasswordReset(email.value);

        store.setStatusMessage({
            title: "Verifique seu E-mail",
            message: `Enviamos um link de recuperação para ${email.value}. Clique no link para criar uma nova senha.`,
            type: "success",
            actionLabel: "Voltar ao Login",
            actionPath: "/auth/login",
        });

        router.push("/mensagem");
    } catch (err: any) {
        console.error("Recover error:", err);
        showToast(err.message || "Erro ao enviar e-mail de recuperação.", {
            type: "error",
        });
    }
};
</script>

<template>
    <EdAuthShell
        eyebrow="03 / RECUPERAÇÃO"
        :entity-name="entityName"
        back-to="/auth/login"
        back-label="Login"
    >
        <div class="flex flex-col gap-1.5 mb-6">
            <h1
                class="ed-font-headline text-2xl sm:text-3xl tracking-tight"
                style="color: var(--ed-on-surface)"
            >
                Recuperar Senha
            </h1>
            <p
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Informe seu e-mail para receber o link
            </p>
        </div>

        <form class="flex flex-col gap-5" @submit.prevent="handleRecover">
            <div class="flex flex-col gap-1.5">
                <label
                    for="email"
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    E-mail
                </label>
                <div class="relative">
                    <input
                        id="email"
                        v-model="email"
                        type="email"
                        autocomplete="email"
                        required
                        placeholder="seu@email.com"
                        class="ed-input ed-input--with-icon"
                    />
                    <Icon
                        name="ph:envelope-bold"
                        class="w-4 h-4 absolute right-3.5 top-1/2 -translate-y-1/2 pointer-events-none"
                        style="color: var(--ed-outline)"
                    />
                </div>
            </div>

            <button
                type="submit"
                :disabled="loading"
                class="ed-btn-primary w-full py-3.5 px-6 inline-flex items-center justify-center gap-2 ed-label-md uppercase"
            >
                <span
                    v-if="loading"
                    class="ed-btn-spinner"
                    aria-hidden="true"
                />
                <span>{{ loading ? "Enviando..." : "Enviar Link" }}</span>
            </button>
        </form>

        <div
            class="mt-6 pt-6 border-t text-center"
            style="border-color: var(--ed-outline-variant)"
        >
            <NuxtLink
                to="/auth/login"
                class="ed-back-login ed-label-sm uppercase no-underline inline-flex items-center gap-1.5"
            >
                ← Voltar para Login
            </NuxtLink>
        </div>
    </EdAuthShell>
</template>

<style scoped>
.ed-input--with-icon {
    padding-right: 42px !important;
}

.ed-back-login {
    color: var(--ed-on-surface-variant);
    transition: color 140ms ease-out;
}

.ed-back-login:hover {
    color: var(--ed-secondary);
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
