<script setup lang="ts">
import { useToast } from "~/composables/useToast";
import { usePublicSignup } from "~/composables/auth/usePublicSignup";
import { useAppStore } from "~~/stores/app";
import EdAuthShell from "~/components/auth/EdAuthShell.vue";

definePageMeta({ layout: false });

const store = useAppStore();
const router = useRouter();
const route = useRoute();
const { showToast } = useToast();
const { loading, errorMsg, signup } = usePublicSignup();

const nome = ref("");
const sobrenome = ref("");
const email = ref("");
const password = ref("");
const confirmPassword = ref("");
const showPassword = ref(false);
const showConfirmPassword = ref(false);
const entityName = ref<string | null>(null);

// Aplica o tema/branding da entidade (via BFF) quando deslogado;
// suporta ID de entidade/empresa recebido via URL (?id_entidade=, ?id_empresa= ou ?id=);
// se não houver entidade resolvida, respeita a preferência manual.
const { aplicarTemaDaEntidadePublica } = useTemaEntidade();

onMounted(async () => {
    const idDaUrl =
        (route.query.id_entidade as string) ||
        (route.query.id_empresa as string) ||
        (route.query.id as string) ||
        undefined;
    const aplicouEntidade = await aplicarTemaDaEntidadePublica(idDaUrl);
    if (aplicouEntidade?.success) {
        entityName.value = aplicouEntidade.entidade?.nome || null;
        const docTheme = document.documentElement.getAttribute("data-theme");
        store.isDark = docTheme !== "light";
    } else {
        store.initTheme();
    }
});

const handleSignup = async () => {
    errorMsg.value = "";

    try {
        const result = await signup({
            nome: nome.value,
            sobrenome: sobrenome.value,
            email: email.value,
            password: password.value,
            confirmPassword: confirmPassword.value,
        });

        const message = result.requiresConfirmation
            ? "Conta criada. Confirme o e-mail e depois faça login."
            : "Inscrição realizada com sucesso! 🎉";
        showToast(message, { type: "info" });

        nome.value = "";
        sobrenome.value = "";
        email.value = "";
        password.value = "";
        confirmPassword.value = "";

        setTimeout(() => {
            router.push("/auth/login");
        }, 1500);
    } catch (err: any) {
        console.error("Erro no cadastro:", err);
        errorMsg.value = err.message || "Erro ao realizar inscrição";
        showToast(errorMsg.value, { type: "error" });
    }
};
</script>

<template>
    <EdAuthShell
        eyebrow="02 / CADASTRO"
        :entity-name="entityName"
        back-to="/auth/login"
        back-label="Login"
    >
        <div class="flex flex-col gap-1.5 mb-6">
            <h1
                class="ed-font-headline text-2xl sm:text-3xl tracking-tight"
                style="color: var(--ed-on-surface)"
            >
                CADASTRO
            </h1>
            <p
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Inscreva-se agora
            </p>
        </div>

        <form class="flex flex-col gap-4" @submit.prevent="handleSignup">
            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <!-- Nome Field -->
                <div class="flex flex-col gap-1.5">
                    <label
                        for="nome"
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Nome
                    </label>
                    <input
                        id="nome"
                        v-model="nome"
                        type="text"
                        autocomplete="given-name"
                        required
                        placeholder="Seu nome"
                        class="ed-input"
                    />
                </div>

                <!-- Sobrenome Field -->
                <div class="flex flex-col gap-1.5">
                    <label
                        for="sobrenome"
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Sobrenome
                    </label>
                    <input
                        id="sobrenome"
                        v-model="sobrenome"
                        type="text"
                        autocomplete="family-name"
                        required
                        placeholder="Seu sobrenome"
                        class="ed-input"
                    />
                </div>
            </div>

            <!-- Email Field -->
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

            <!-- Password Field -->
            <div class="flex flex-col gap-1.5">
                <label
                    for="password"
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Senha
                </label>
                <div class="relative">
                    <input
                        id="password"
                        v-model="password"
                        :type="showPassword ? 'text' : 'password'"
                        autocomplete="new-password"
                        required
                        placeholder="••••••••"
                        class="ed-input ed-input--with-icon"
                    />
                    <button
                        type="button"
                        class="ed-eye-btn"
                        :aria-label="
                            showPassword ? 'Ocultar senha' : 'Mostrar senha'
                        "
                        @click="showPassword = !showPassword"
                    >
                        <Icon
                            :name="
                                showPassword
                                    ? 'ph:eye-closed-bold'
                                    : 'ph:eye-bold'
                            "
                            class="w-4 h-4"
                        />
                    </button>
                </div>
            </div>

            <!-- Confirm Password Field -->
            <div class="flex flex-col gap-1.5">
                <label
                    for="confirmPassword"
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Confirmar Senha
                </label>
                <div class="relative">
                    <input
                        id="confirmPassword"
                        v-model="confirmPassword"
                        :type="showConfirmPassword ? 'text' : 'password'"
                        autocomplete="new-password"
                        required
                        placeholder="••••••••"
                        class="ed-input ed-input--with-icon"
                    />
                    <button
                        type="button"
                        class="ed-eye-btn"
                        :aria-label="
                            showConfirmPassword
                                ? 'Ocultar senha'
                                : 'Mostrar senha'
                        "
                        @click="showConfirmPassword = !showConfirmPassword"
                    >
                        <Icon
                            :name="
                                showConfirmPassword
                                    ? 'ph:eye-closed-bold'
                                    : 'ph:eye-bold'
                            "
                            class="w-4 h-4"
                        />
                    </button>
                </div>
            </div>

            <!-- Error Message and Submit -->
            <Transition name="fade">
                <div
                    v-if="errorMsg"
                    role="alert"
                    class="ed-alert--error text-xs font-medium"
                >
                    {{ errorMsg }}
                </div>
            </Transition>

            <button
                type="submit"
                :disabled="loading"
                class="ed-btn-primary w-full py-3.5 px-6 mt-1 inline-flex items-center justify-center gap-2 ed-label-md uppercase"
            >
                <span
                    v-if="loading"
                    class="ed-btn-spinner"
                    aria-hidden="true"
                />
                <span>{{ loading ? "Cadastrando..." : "Inscrever-se" }}</span>
                <Icon
                    v-if="!loading"
                    name="ph:arrow-right-bold"
                    class="w-4 h-4"
                />
            </button>
        </form>

        <div
            class="mt-6 pt-6 border-t flex flex-col gap-3 text-center"
            style="border-color: var(--ed-outline-variant)"
        >
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Já tem uma conta?
            </span>
            <NuxtLink
                to="/auth/login"
                class="ed-btn-secondary w-full py-3 px-5 inline-flex items-center justify-center ed-label-sm uppercase no-underline"
            >
                Entrar
            </NuxtLink>
        </div>
    </EdAuthShell>
</template>

<style scoped>
.ed-input--with-icon {
    padding-right: 42px !important;
}

.ed-eye-btn {
    position: absolute;
    right: 6px;
    top: 50%;
    transform: translateY(-50%);
    width: 32px;
    height: 32px;
    border-radius: 4px;
    border: none;
    background: transparent;
    color: var(--ed-on-surface-variant);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
}

.ed-eye-btn:hover {
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-alert--error {
    padding: 12px 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
    text-align: center;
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

.fade-enter-active,
.fade-leave-active {
    transition: opacity 0.2s ease;
}
.fade-enter-from,
.fade-leave-to {
    opacity: 0;
}
</style>
