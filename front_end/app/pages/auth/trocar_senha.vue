<script setup lang="ts">
import { useToast } from '~/composables/useToast'
const supabase = useSupabaseClient()
const route = useRoute()
const router = useRouter()
import { useAppStore } from '~~/stores/app'
const store = useAppStore()
const { showToast } = useToast()

const password = ref('')
const confirmPassword = ref('')
const showPassword = ref(false)
const showConfirmPassword = ref(false)
const loading = ref(false)
const authChecking = ref(true)
const authReady = ref(false)
const authError = ref('')
let authSubscription: { unsubscribe: () => void } | null = null

const queryString = (value: unknown) =>
    typeof value === 'string' ? value : ''

const prepareRecoverySession = async () => {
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
            await router.replace({ path: route.path, query: cleanQuery })
        }

        authReady.value = true
        authError.value = ''
    } catch (error) {
        console.error('Recovery session error:', error)
        authReady.value = false
        authError.value =
            'Não foi possível validar este link. Solicite um novo link de recuperação e abra-o no mesmo navegador.'
    } finally {
        authChecking.value = false
    }
}

// Aplica o tema/branding da entidade (via BFF) quando deslogado;
// se não houver entidade resolvida, respeita a preferência manual.
onMounted(async () => {
    const { data } = supabase.auth.onAuthStateChange((event, session) => {
        if ((event === 'PASSWORD_RECOVERY' || event === 'SIGNED_IN') && session) {
            authReady.value = true
            authError.value = ''
            authChecking.value = false
        }
    })
    authSubscription = data.subscription

    const { aplicarTemaDaEntidadePublica } = useTemaEntidade()
    const [, aplicouEntidade] = await Promise.all([
        prepareRecoverySession(),
        aplicarTemaDaEntidadePublica(),
    ])

    if (!aplicouEntidade?.success) store.initTheme()
})

onBeforeUnmount(() => {
    authSubscription?.unsubscribe()
})

const handleUpdate = async () => {
    if (!authReady.value) {
        showToast('O link de recuperação não está mais válido.', { type: 'error' })
        return
    }

    if (!password.value || !confirmPassword.value) {
        showToast('Preencha todos os campos.', { type: 'error' })
        return
    }

    if (password.value !== confirmPassword.value) {
        showToast('As senhas não conferem.', { type: 'error' })
        return
    }

    if (password.value.length < 6) {
        showToast('A senha deve ter pelo menos 6 caracteres.', { type: 'error' })
        return
    }

    loading.value = true
    try {
        const { error } = await supabase.auth.updateUser({
            password: password.value
        })

        if (error) throw error

        store.setStatusMessage({
            title: 'Senha Alterada!',
            message: 'Sua senha foi atualizada com sucesso. Você já pode fazer login com a nova credencial.',
            type: 'success',
            actionLabel: 'Ir para Login',
            actionPath: '/auth/login'
        })
        
        router.push('/mensagem')

    } catch (err: any) {
        console.error('Update password error:', err)
        showToast(err.message || 'Erro ao atualizar senha.', { type: 'error' })
    } finally {
        loading.value = false
    }
}
</script>

<template>
  <div class="min-h-screen flex items-center justify-center bg-background p-6 font-sans relative overflow-hidden">
    
    <!-- Background Accents -->
    <div class="absolute inset-0 pointer-events-none">
        <div class="absolute top-[20%] left-[20%] w-[300px] h-[300px] bg-primary/20 rounded-full blur-[150px]"></div>
    </div>

    <div class="w-full max-w-md relative z-10">
        
        <!-- Card -->
        <div class="bg-div-15 backdrop-blur-2xl border border-divider rounded-[2.5rem] p-8 md:p-12 shadow-2xl">
            
            <div class="flex flex-col items-center mb-8">
                <h1 class="text-2xl font-black text-text uppercase tracking-[0.2em] text-center">
                    Nova Senha
                </h1>
                <p class="text-xs font-bold text-secondary/60 uppercase tracking-widest mt-2 text-center">
                    Defina sua nova senha de acesso
                </p>
            </div>

            <div v-if="authChecking" class="space-y-3 py-6 text-center">
                <span class="mx-auto block w-6 h-6 border-2 border-primary/30 border-t-primary rounded-full animate-spin"></span>
                <p class="text-xs font-bold text-secondary/60 uppercase tracking-widest">
                    Validando link de recuperação...
                </p>
            </div>

            <div v-else-if="authError" class="space-y-5 py-4 text-center">
                <p class="text-sm font-bold text-secondary/80 leading-relaxed">
                    {{ authError }}
                </p>
                <NuxtLink
                    to="/auth/recuperar_senha"
                    class="inline-block text-[10px] font-black uppercase tracking-widest text-primary hover:text-primary-dark transition-colors"
                >
                    Solicitar novo link
                </NuxtLink>
            </div>

            <form v-else @submit.prevent="handleUpdate" class="space-y-4">
                
                <!-- Password Field -->
                <div class="space-y-2">
                    <label for="password" class="text-[10px] font-black uppercase tracking-widest text-secondary/60 ml-1">Senha</label>
                    <div class="relative group">
                        <input 
                            v-model="password"
                            :type="showPassword ? 'text' : 'password'" 
                            id="password"
                            required
                            placeholder="••••••••"
                            class="w-full bg-field border border-field-border rounded-2xl px-5 py-4 text-sm font-bold text-field-text focus:outline-none focus:ring-2 focus:ring-primary/40 focus:border-primary/40 transition-all placeholder:field-placeholder group-hover:border-field-border"
                        />
                        <button 
                            type="button"
                            @click="showPassword = !showPassword"
                            class="absolute right-5 top-1/2 -translate-y-1/2 text-field-placeholder hover:text-primary transition-colors focus:outline-none"
                        >
                            <svg v-if="!showPassword" class="w-5 h-5" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"></path><circle cx="12" cy="12" r="3"></circle></svg>
                            <svg v-else class="w-5 h-5" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24"></path><line x1="1" y1="1" x2="23" y2="23"></line></svg>
                        </button>
                    </div>
                </div>

                <!-- Confirm Password Field -->
                <div class="space-y-2">
                    <label for="confirmPassword" class="text-[10px] font-black uppercase tracking-widest text-secondary/60 ml-1">Confirmar Senha</label>
                    <div class="relative group">
                        <input 
                            v-model="confirmPassword"
                            :type="showConfirmPassword ? 'text' : 'password'" 
                            id="confirmPassword"
                            required
                            placeholder="••••••••"
                            class="w-full bg-field border border-field-border rounded-2xl px-5 py-4 text-sm font-bold text-field-text focus:outline-none focus:ring-2 focus:ring-primary/40 focus:border-primary/40 transition-all placeholder:field-placeholder group-hover:border-field-border"
                        />
                        <button 
                            type="button"
                            @click="showConfirmPassword = !showConfirmPassword"
                            class="absolute right-5 top-1/2 -translate-y-1/2 text-field-placeholder hover:text-primary transition-colors focus:outline-none"
                        >
                            <svg v-if="!showConfirmPassword" class="w-5 h-5" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"></path><circle cx="12" cy="12" r="3"></circle></svg>
                            <svg v-else class="w-5 h-5" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24"></path><line x1="1" y1="1" x2="23" y2="23"></line></svg>
                        </button>
                    </div>
                </div>

                <div class="pt-4">
                     <button 
                        type="submit" 
                        :disabled="loading"
                        class="w-full bg-primary text-white font-black py-5 rounded-2xl text-sm uppercase tracking-[0.2em] shadow-lg shadow-primary/20 hover:bg-primary-dark hover:shadow-primary/40 hover:-translate-y-0.5 transition-all active:scale-[0.98] flex items-center justify-center gap-3 disabled:opacity-50 disabled:pointer-events-none"
                    >
                        <span v-if="loading" class="w-4 h-4 border-2 border-white/30 border-t-white rounded-full animate-spin"></span>
                        {{ loading ? 'Atualizando...' : 'Atualizar Senha' }}
                    </button>
                </div>

            </form>

        </div>

    </div>
  </div>
</template>

<style scoped>
/* SFC Style */
</style>
