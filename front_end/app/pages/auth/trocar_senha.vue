<script setup lang="ts">
import { useToast } from "~/composables/useToast";
import { usePasswordRecovery } from "~/composables/auth/usePasswordRecovery";
import { useAppStore } from "~~/stores/app";
import EdAuthShell from "~/components/auth/EdAuthShell.vue";

definePageMeta({ layout: false });

const route = useRoute();
const router = useRouter();
const store = useAppStore();
const { showToast } = useToast();
const {
    loading,
    authChecking,
    authReady,
    authError,
    subscribeToRecoverySession,
    prepareRecoverySession,
    updatePassword,
} = usePasswordRecovery();

const password = ref("");
const confirmPassword = ref("");
const showPassword = ref(false);
const showConfirmPassword = ref(false);
const entityName = ref<string | null>(null);
let authSubscription: { unsubscribe: () => void } | null = null;

// Aplica o tema/branding da entidade (via BFF) quando deslogado;
// se não houver entidade resolvida, respeita a preferência manual.
onMounted(async () => {
    authSubscription = subscribeToRecoverySession();

    const { aplicarTemaDaEntidadePublica } = useTemaEntidade();
    const [, aplicouEntidade] = await Promise.all([
        prepareRecoverySession(route),
        aplicarTemaDaEntidadePublica(),
    ]);

    if (aplicouEntidade?.success) {
        entityName.value = aplicouEntidade.entidade?.nome || null;
        const docTheme = document.documentElement.getAttribute("data-theme");
        store.isDark = docTheme !== "light";
    } else {
        store.initTheme();
    }
});

onBeforeUnmount(() => {
    authSubscription?.unsubscribe();
});

const handleUpdate = async () => {
    if (!authReady.value) {
        showToast("O link de recuperação não está mais válido.", {
            type: "error",
        });
        return;
    }

    if (!password.value || !confirmPassword.value) {
        showToast("Preencha todos os campos.", { type: "error" });
        return;
    }

    try {
        await updatePassword(password.value, confirmPassword.value);

        store.setStatusMessage({
            title: "Senha Alterada!",
            message:
                "Sua senha foi atualizada com sucesso. Você já pode fazer login com a nova credencial.",
            type: "success",
            actionLabel: "Ir para Login",
            actionPath: "/auth/login",
        });

        router.push("/mensagem");
    } catch (err: any) {
        console.error("Update password error:", err);
        showToast(err.message || "Erro ao atualizar senha.", { type: "error" });
    }
};
</script>

<template>
    <EdAuthShell
        eyebrow="04 / REDEFINIÇÃO"
        :entity-name="entityName"
        back-to="/auth/login"
        back-label="Login"
    >
        <div class="flex flex-col gap-1.5 mb-6">
            <h1
                class="ed-font-headline text-2xl sm:text-3xl tracking-tight"
                style="color: var(--ed-on-surface)"
            >
                Nova Senha
            </h1>
            <p
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Defina sua nova senha de acesso
            </p>
        </div>

        <div
            v-if="authChecking"
            class="py-8 flex flex-col items-center justify-center gap-3 text-center"
        >
            <div class="ed-spinner" />
            <p
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Validando link de recuperação...
            </p>
        </div>

        <div
            v-else-if="authError"
            class="flex flex-col items-center gap-5 py-2 text-center"
        >
            <div class="ed-alert--error w-full text-xs sm:text-sm font-medium">
                {{ authError }}
            </div>

            <NuxtLink
                to="/auth/recuperar_senha"
                class="ed-btn-primary w-full py-3 px-5 inline-flex items-center justify-center ed-label-sm uppercase no-underline"
            >
                Solicitar novo link
            </NuxtLink>
        </div>

        <form v-else class="flex flex-col gap-4" @submit.prevent="handleUpdate">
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

            <button
                type="submit"
                :disabled="loading"
                class="ed-btn-primary w-full py-3.5 px-6 mt-2 inline-flex items-center justify-center gap-2 ed-label-md uppercase"
            >
                <span
                    v-if="loading"
                    class="ed-btn-spinner"
                    aria-hidden="true"
                />
                <span>{{
                    loading ? "Atualizando..." : "Atualizar Senha"
                }}</span>
            </button>
        </form>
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
    padding: 14px;
    border-radius: 4px;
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
