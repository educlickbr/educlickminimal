import { useAuth } from './useAuth'

interface RecoveryRouteLike {
    path: string
    query: Record<string, unknown>
}

/**
 * Operações Auth dos fluxos de recuperação e troca de senha.
 * As páginas apenas orquestram mensagens, tema e navegação.
 */
export function usePasswordRecovery() {
    const supabase = useSupabaseClient()
    const router = useRouter()
    const { validatePassword } = useAuth()

    const loading = ref(false)
    const authChecking = ref(true)
    const authReady = ref(false)
    const authError = ref('')

    const queryString = (value: unknown) =>
        typeof value === 'string' ? value : ''

    async function requestPasswordReset(email: string) {
        const normalizedEmail = email.trim()
        if (!normalizedEmail) throw new Error('Por favor, informe seu e-mail.')

        loading.value = true
        try {
            const redirectTo = `${window.location.origin}/auth/trocar_senha`
            const { error } = await supabase.auth.resetPasswordForEmail(
                normalizedEmail,
                { redirectTo },
            )

            if (error) throw error
        } finally {
            loading.value = false
        }
    }

    async function updatePassword(password: string, confirmPassword: string) {
        const passwordError = validatePassword(password, confirmPassword)
        if (passwordError) throw new Error(passwordError)

        loading.value = true
        try {
            const { error } = await supabase.auth.updateUser({ password })
            if (error) throw error
        } finally {
            loading.value = false
        }
    }

    function subscribeToRecoverySession() {
        const { data } = supabase.auth.onAuthStateChange((event, session) => {
            if ((event === 'PASSWORD_RECOVERY' || event === 'SIGNED_IN') && session) {
                authReady.value = true
                authError.value = ''
                authChecking.value = false
            }
        })

        return data.subscription
    }

    async function prepareRecoverySession(route: RecoveryRouteLike) {
        try {
            const { data: currentSession } = await supabase.auth.getSession()
            const code = queryString(route.query.code)
            const flowId = queryString(route.query.sb_flow_id)

            if (!currentSession.session) {
                if (!code) {
                    throw new Error('Link de recuperação sem código de validação.')
                }

                const { error } = await supabase.auth.exchangeCodeForSession(
                    code,
                    flowId ? { flowId } : undefined,
                )

                if (error) throw error
            }

            const { data: resolvedSession } = await supabase.auth.getSession()
            if (!resolvedSession.session) {
                throw new Error('A sessão de recuperação não foi estabelecida.')
            }

            if (code || flowId) {
                const cleanQuery = { ...route.query }
                delete cleanQuery.code
                delete cleanQuery.sb_flow_id
                await router.replace({ path: route.path, query: cleanQuery as any })
            }

            authReady.value = true
            authError.value = ''
        } catch (error) {
            authReady.value = false
            authError.value =
                'Não foi possível validar este link. Solicite um novo link de recuperação e abra-o no mesmo navegador.'
        } finally {
            authChecking.value = false
        }
    }

    return {
        loading,
        authChecking,
        authReady,
        authError,
        requestPasswordReset,
        updatePassword,
        subscribeToRecoverySession,
        prepareRecoverySession,
    }
}
