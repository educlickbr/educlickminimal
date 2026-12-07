import { useAuth } from './useAuth'

interface PublicSignupInput {
    nome: string
    sobrenome: string
    email: string
    password: string
    confirmPassword: string
}

interface PublicSignupResult {
    user: any
    requiresConfirmation: boolean
}

interface CompleteSignupInput {
    nome?: string | null
    sobrenome?: string | null
}

/**
 * Fluxo público de cadastro.
 *
 * A conta é criada pelo Auth. O BFF de onboarding só é chamado quando existe
 * uma sessão authenticated e nunca recebe auth_id, papel ou entidade do
 * navegador como autoridade.
 */
export function usePublicSignup() {
    const supabase = useSupabaseClient()
    const loading = ref(false)
    const errorMsg = ref('')
    const { validatePassword } = useAuth()

    async function completeAuthenticatedSignup(input: CompleteSignupInput = {}) {
        const result = await $fetch<{ success: boolean; message?: string }>('/api/auth/cadastro', {
            method: 'POST',
            body: {
                nome: input.nome?.trim() || undefined,
                sobrenome: input.sobrenome?.trim() || undefined,
            },
        })

        if (!result?.success) {
            throw new Error(result?.message || 'Não foi possível concluir o cadastro.')
        }

        return result
    }

    async function signup(input: PublicSignupInput): Promise<PublicSignupResult> {
        errorMsg.value = ''

        if (!input.nome.trim() || !input.sobrenome.trim() || !input.email.trim()) {
            throw new Error('Preencha todos os campos.')
        }

        const passwordError = validatePassword(input.password, input.confirmPassword)
        if (passwordError) throw new Error(passwordError)

        loading.value = true

        try {
            const { data, error } = await supabase.auth.signUp({
                email: input.email.trim(),
                password: input.password,
                options: {
                    data: {
                        nome: input.nome.trim(),
                        sobrenome: input.sobrenome.trim(),
                        educlick_signup: true,
                    },
                },
            })

            if (error) throw error
            if (!data.user) throw new Error('Falha ao criar usuário.')
            if (data.user.identities && data.user.identities.length === 0) {
                throw new Error('Este e-mail já está cadastrado.')
            }

            const requiresConfirmation = !Boolean(data.session)

            if (!requiresConfirmation) {
                try {
                    await completeAuthenticatedSignup({
                        nome: input.nome,
                        sobrenome: input.sobrenome,
                    })
                } catch (onboardingError) {
                    await supabase.auth.signOut()
                    throw onboardingError
                }
            }

            return {
                user: data.user,
                requiresConfirmation,
            }
        } catch (error: any) {
            errorMsg.value = error?.message || 'Erro ao realizar inscrição.'
            throw error
        } finally {
            loading.value = false
        }
    }

    return {
        loading,
        errorMsg,
        signup,
        completeAuthenticatedSignup,
    }
}
