<script setup lang="ts">
import { usePublicSignup } from "~/composables/auth/usePublicSignup";
import { useAppStore } from "~~/stores/app";
import EdAuthShell from "~/components/auth/EdAuthShell.vue";

definePageMeta({ layout: false });

const supabase = useSupabaseClient();
const store = useAppStore();
const router = useRouter();
const route = useRoute();
const { completeAuthenticatedSignup } = usePublicSignup();

const email = ref("");
const password = ref("");
const showPassword = ref(false);
const loading = ref(false);
const errorMsg = ref("");
const entityName = ref<string | null>(null);

// ── Onboarding inline ──────────────────────────────────────
const onboarding = ref<{
    pode_criar_conta: boolean;
    nome: string;
    id_user_expandido: string;
} | null>(null);

const showCriarSenha = ref(false);
const codigoEnviado = ref(false);
const codigoInput = ref("");
const novaSenha = ref("");
const showNovaSenha = ref(false);
const confirmarSenha = ref("");
const showConfirmarSenha = ref(false);
const criandoConta = ref(false);
const codigoError = ref("");

let debounceTimer: ReturnType<typeof setTimeout> | null = null;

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

onBeforeUnmount(() => {
    if (debounceTimer) clearTimeout(debounceTimer);
});

async function verificarEmail() {
    onboarding.value = null;
    showCriarSenha.value = false;
    codigoEnviado.value = false;
    if (!email.value.trim()) return;

    try {
        const res = (await $fetch("/api/auth/verificar-email", {
            params: { email: email.value.trim() },
        })) as any;
        if (res?.pode_criar_conta) {
            onboarding.value = res;
        }
    } catch {
        // silent
    }
}

function onEmailInput() {
    if (debounceTimer) clearTimeout(debounceTimer);
    debounceTimer = setTimeout(verificarEmail, 500);
}

async function enviarCodigo() {
    if (!onboarding.value) return;
    codigoError.value = "";
    try {
        const res = (await $fetch("/api/auth/enviar-codigo", {
            method: "POST",
            body: {
                id_user_expandido: onboarding.value.id_user_expandido,
                email: email.value.trim(),
                nome: onboarding.value.nome,
            },
        })) as any;
        if (res?.success) {
            codigoEnviado.value = true;
        } else {
            codigoError.value = res?.message || "Erro ao enviar código.";
        }
    } catch (e: any) {
        codigoError.value = e?.message || "Erro ao enviar código.";
    }
}

async function criarConta() {
    codigoError.value = "";
    if (!codigoInput.value || codigoInput.value.length < 6) {
        codigoError.value = "Digite o código de 6 dígitos.";
        return;
    }
    if (!novaSenha.value || novaSenha.value.length < 6) {
        codigoError.value = "Senha deve ter no mínimo 6 caracteres.";
        return;
    }
    if (novaSenha.value !== confirmarSenha.value) {
        codigoError.value = "Senhas não conferem.";
        return;
    }

    criandoConta.value = true;
    try {
        // 1. Verifica código via BFF
        const res = (await $fetch("/api/auth/criar-conta", {
            method: "POST",
            body: {
                id_user_expandido: onboarding.value!.id_user_expandido,
                email: email.value.trim(),
                codigo: codigoInput.value,
                senha: novaSenha.value,
            },
        })) as any;

        if (!res?.success) {
            codigoError.value = res?.message || "Erro ao verificar código.";
            return;
        }

        // 2. Cria auth user (client-side, não precisa de service role)
        const { data: authData, error: signUpError } =
            await supabase.auth.signUp({
                email: email.value.trim(),
                password: novaSenha.value,
            });

        if (signUpError || !authData?.user) {
            codigoError.value = signUpError?.message || "Erro ao criar conta.";
            return;
        }

        // 3. Vincula auth user ao user_expandido + papel
        const vinculo = (await $fetch("/api/auth/vincular-conta", {
            method: "POST",
            body: {
                id_user_expandido: onboarding.value!.id_user_expandido,
                id_user: authData.user.id,
                email: email.value.trim(),
            },
        })) as any;

        if (vinculo?.success) {
            await store.initSession();
            const redirectTo = route.query.redirectTo as string;
            router.push(redirectTo || store.rota_inicial || "/");
        } else {
            codigoError.value = vinculo?.message || "Erro ao vincular conta.";
        }
    } catch (e: any) {
        codigoError.value = e?.message || "Erro ao criar conta.";
    } finally {
        criandoConta.value = false;
    }
}

// ── Login normal ──────────────────────────────────────────
const handleLogin = async () => {
    loading.value = true;
    errorMsg.value = "";

    try {
        const { data, error } = await supabase.auth.signInWithPassword({
            email: email.value,
            password: password.value,
        });

        if (error) throw error;

        if (data.user) {
            const metadata = (data.user.user_metadata || {}) as Record<
                string,
                unknown
            >;

            // O cadastro com confirmação de e-mail só ganha sessão neste
            // momento. Completa o onboarding uma única vez que o usuário
            // entra, sem aceitar IDs ou entidade vindos do formulário.
            if (metadata.educlick_signup === true) {
                try {
                    await completeAuthenticatedSignup({
                        nome:
                            typeof metadata.nome === "string"
                                ? metadata.nome
                                : null,
                        sobrenome:
                            typeof metadata.sobrenome === "string"
                                ? metadata.sobrenome
                                : null,
                    });
                } catch (onboardingError: any) {
                    await supabase.auth.signOut();
                    throw new Error(
                        onboardingError?.message ||
                            "Não foi possível concluir o cadastro.",
                    );
                }
            }

            await store.initSession();
            const redirectTo = route.query.redirectTo as string;
            router.push(redirectTo || store.rota_inicial || "/");
        }
    } catch (err: any) {
        errorMsg.value = err.message || "Erro ao realizar login";
    } finally {
        loading.value = false;
    }
};
</script>

<template>
    <EdAuthShell
        eyebrow="01 / AUTENTICAÇÃO"
        :entity-name="entityName"
        back-to="/"
        back-label="Início"
    >
        <!-- Cabeçalho -->
        <div class="flex flex-col gap-1.5 mb-6">
            <h1
                class="ed-font-headline text-2xl sm:text-3xl tracking-tight"
                style="color: var(--ed-on-surface)"
            >
                LOGIN
            </h1>
            <p
                v-if="route.query.redirectTo"
                class="ed-label-sm uppercase"
                style="color: var(--ed-secondary)"
            >
                Faça login para continuar sua inscrição
            </p>
            <p
                v-else
                class="text-xs sm:text-sm"
                style="color: var(--ed-on-surface-variant)"
            >
                Entre com seu e-mail institucional ou pessoal cadastrado.
            </p>
        </div>

        <!-- ── Fluxo 1: Login normal ── -->
        <div v-if="!showCriarSenha">
            <form class="flex flex-col gap-5" @submit.prevent="handleLogin">
                <!-- Email -->
                <div class="flex flex-col gap-1.5">
                    <label
                        for="login-email"
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        E-mail
                    </label>
                    <input
                        id="login-email"
                        v-model="email"
                        type="email"
                        autocomplete="email"
                        required
                        placeholder="seu@email.com"
                        class="ed-input"
                        @input="onEmailInput"
                        @blur="verificarEmail"
                    />
                </div>

                <!-- Onboarding banner -->
                <button
                    v-if="onboarding"
                    type="button"
                    class="ed-onboarding-banner"
                    @click="showCriarSenha = true"
                >
                    <span class="ed-onboarding-icon shrink-0">
                        <Icon
                            name="ph:magic-wand-bold"
                            class="w-5 h-5"
                            style="color: var(--ed-secondary)"
                        />
                    </span>
                    <span class="flex flex-col text-left min-w-0 flex-1">
                        <span
                            class="text-sm font-semibold"
                            style="color: var(--ed-on-surface)"
                        >
                            Olá,
                            <span style="color: var(--ed-secondary)">
                                {{ onboarding.nome }}
                            </span>
                            !
                        </span>
                        <span
                            class="text-xs mt-0.5 leading-snug"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Você ainda não tem senha. Clique aqui para criar sua
                            conta.
                        </span>
                    </span>
                    <Icon
                        name="ph:arrow-right-bold"
                        class="w-4 h-4 shrink-0"
                        style="color: var(--ed-secondary)"
                    />
                </button>

                <!-- Password (só aparece se NÃO está no onboarding) -->
                <template v-if="!onboarding">
                    <div class="flex flex-col gap-1.5">
                        <div class="flex items-center justify-between gap-2">
                            <label
                                for="login-password"
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                Senha
                            </label>
                            <NuxtLink
                                to="/auth/recuperar_senha"
                                class="ed-link ed-label-sm uppercase no-underline"
                            >
                                Esqueceu?
                            </NuxtLink>
                        </div>

                        <div class="relative">
                            <input
                                id="login-password"
                                v-model="password"
                                :type="showPassword ? 'text' : 'password'"
                                autocomplete="current-password"
                                required
                                placeholder="••••••••"
                                class="ed-input ed-input--with-icon"
                            />
                            <button
                                type="button"
                                class="ed-eye-btn"
                                :aria-label="
                                    showPassword
                                        ? 'Ocultar senha'
                                        : 'Mostrar senha'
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

                    <!-- Error -->
                    <div
                        v-if="errorMsg"
                        role="alert"
                        class="ed-alert ed-alert--error text-xs font-medium"
                    >
                        {{ errorMsg }}
                    </div>

                    <!-- Submit -->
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
                        <span>{{
                            loading ? "Sincronizando..." : "Entrar"
                        }}</span>
                    </button>
                </template>
            </form>

            <!-- Cadastro link -->
            <div
                v-if="!onboarding"
                class="mt-6 pt-6 border-t flex flex-col gap-3 text-center"
                style="border-color: var(--ed-outline-variant)"
            >
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Ainda não tem uma conta?
                </span>
                <NuxtLink
                    to="/auth/cadastro"
                    class="ed-btn-secondary w-full py-3 px-5 inline-flex items-center justify-center ed-label-sm uppercase no-underline"
                >
                    Criar conta / Inscrever-se
                </NuxtLink>
            </div>
        </div>

        <!-- ── Fluxo 2: Criar senha (onboarding) ── -->
        <div v-else class="flex flex-col gap-5">
            <div
                class="flex flex-col items-center text-center gap-2 pb-4 border-b"
                style="border-color: var(--ed-outline-variant)"
            >
                <div class="ed-onboarding-avatar">
                    <Icon
                        name="ph:user-bold"
                        class="w-6 h-6"
                        style="color: var(--ed-secondary)"
                    />
                </div>
                <h2
                    class="ed-font-headline text-lg"
                    style="color: var(--ed-on-surface)"
                >
                    Bem-vindo, {{ onboarding?.nome || "..." }}!
                </h2>
                <p
                    class="text-xs leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Você está pré-cadastrado. Crie sua senha para ativar sua
                    conta.
                </p>
            </div>

            <!-- Passo 1: Enviar código -->
            <div v-if="!codigoEnviado" class="flex flex-col gap-4">
                <div class="ed-info-box text-center">
                    <p
                        class="text-xs leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Vamos enviar um código de verificação para:
                    </p>
                    <strong
                        class="text-xs sm:text-sm font-semibold block mt-1 break-all"
                        style="color: var(--ed-on-surface)"
                    >
                        {{ email }}
                    </strong>
                </div>

                <div
                    v-if="codigoError"
                    role="alert"
                    class="ed-alert ed-alert--error text-xs font-medium"
                >
                    {{ codigoError }}
                </div>

                <button
                    type="button"
                    class="ed-btn-primary w-full py-3.5 px-5 inline-flex items-center justify-center gap-2 ed-label-md uppercase"
                    @click="enviarCodigo"
                >
                    <Icon name="ph:envelope-bold" class="w-4 h-4" />
                    <span>Enviar Código</span>
                </button>

                <button
                    type="button"
                    class="ed-btn-secondary w-full py-2.5 px-4 ed-label-sm uppercase"
                    @click="showCriarSenha = false"
                >
                    Voltar
                </button>
            </div>

            <!-- Passo 2: Código + Senha -->
            <div v-else class="flex flex-col gap-4">
                <div class="ed-alert ed-alert--success text-xs font-semibold text-center">
                    ✓ Código enviado! Verifique seu email.
                </div>

                <div class="flex flex-col gap-1.5">
                    <label
                        for="onboarding-codigo"
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Código de verificação
                    </label>
                    <input
                        id="onboarding-codigo"
                        v-model="codigoInput"
                        type="text"
                        inputmode="numeric"
                        maxlength="6"
                        placeholder="000000"
                        class="ed-input ed-code-input text-center tabular-nums"
                    />
                </div>

                <div class="flex flex-col gap-1.5">
                    <label
                        for="onboarding-nova-senha"
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Nova senha
                    </label>
                    <div class="relative">
                        <input
                            id="onboarding-nova-senha"
                            v-model="novaSenha"
                            :type="showNovaSenha ? 'text' : 'password'"
                            autocomplete="new-password"
                            placeholder="Mínimo 6 caracteres"
                            class="ed-input ed-input--with-icon"
                        />
                        <button
                            type="button"
                            class="ed-eye-btn"
                            :aria-label="
                                showNovaSenha
                                    ? 'Ocultar senha'
                                    : 'Mostrar senha'
                            "
                            @click="showNovaSenha = !showNovaSenha"
                        >
                            <Icon
                                :name="
                                    showNovaSenha
                                        ? 'ph:eye-closed-bold'
                                        : 'ph:eye-bold'
                                "
                                class="w-4 h-4"
                            />
                        </button>
                    </div>
                </div>

                <div class="flex flex-col gap-1.5">
                    <label
                        for="onboarding-confirmar-senha"
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Confirmar senha
                    </label>
                    <div class="relative">
                        <input
                            id="onboarding-confirmar-senha"
                            v-model="confirmarSenha"
                            :type="showConfirmarSenha ? 'text' : 'password'"
                            autocomplete="new-password"
                            placeholder="Repita a senha"
                            class="ed-input ed-input--with-icon"
                        />
                        <button
                            type="button"
                            class="ed-eye-btn"
                            :aria-label="
                                showConfirmarSenha
                                    ? 'Ocultar senha'
                                    : 'Mostrar senha'
                            "
                            @click="showConfirmarSenha = !showConfirmarSenha"
                        >
                            <Icon
                                :name="
                                    showConfirmarSenha
                                        ? 'ph:eye-closed-bold'
                                        : 'ph:eye-bold'
                                "
                                class="w-4 h-4"
                            />
                        </button>
                    </div>
                </div>

                <div
                    v-if="codigoError"
                    role="alert"
                    class="ed-alert ed-alert--error text-xs font-medium"
                >
                    {{ codigoError }}
                </div>

                <button
                    type="button"
                    :disabled="criandoConta"
                    class="ed-btn-primary w-full py-3.5 px-5 inline-flex items-center justify-center gap-2 ed-label-md uppercase"
                    @click="criarConta"
                >
                    <span
                        v-if="criandoConta"
                        class="ed-btn-spinner"
                        aria-hidden="true"
                    />
                    <span>Criar Conta e Entrar</span>
                </button>

                <button
                    type="button"
                    class="ed-btn-secondary w-full py-2.5 px-4 ed-label-sm uppercase"
                    @click="codigoEnviado = false"
                >
                    Reenviar Código
                </button>
            </div>
        </div>
    </EdAuthShell>
</template>

<style scoped>
.ed-link {
    color: var(--ed-secondary);
    transition: opacity 140ms ease-out;
}

.ed-link:hover {
    opacity: 0.8;
}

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

.ed-onboarding-banner {
    width: 100%;
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    cursor: pointer;
    transition: opacity 140ms ease-out;
}

.ed-onboarding-banner:hover {
    opacity: 0.92;
}

.ed-onboarding-icon {
    width: 38px;
    height: 38px;
    border-radius: 4px;
    border: 1px solid var(--ed-secondary);
    background-color: var(--ed-card-bg);
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-onboarding-avatar {
    width: 48px;
    height: 48px;
    border-radius: 4px;
    border: 1px solid var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-info-box {
    padding: 14px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
}

.ed-code-input {
    font-family: var(--ed-font-mono);
    font-size: 20px !important;
    font-weight: 700 !important;
    letter-spacing: 0.45em;
}

.ed-alert {
    padding: 12px 14px;
    border-radius: 4px;
    text-align: center;
}

.ed-alert--error {
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.ed-alert--success {
    border: 1px solid var(--ed-success);
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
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
