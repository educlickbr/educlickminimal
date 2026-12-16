<script setup lang="ts">
/**
 * LandingFooter.vue - Rodapé editorial da landing page ENSI (.ed-shell)
 */
import { computed, onMounted, ref } from "vue";
import { useAppStore } from "~~/stores/app";

const props = defineProps<{
    logo?: string | null;
}>();

const store = useAppStore();
const currentYear = new Date().getFullYear();
const localLogo = ref<string | null>(null);

onMounted(async () => {
    if (!props.logo) {
        const { aplicarTemaDaEntidadePublica } = useTemaEntidade();
        const res = await aplicarTemaDaEntidadePublica();
        if (res.success && res.entidade?.branding) {
            localLogo.value =
                res.entidade.branding.logo_aberto ||
                res.entidade.branding.logo_fechado ||
                null;
        }
    }
});

const currentLogo = computed(() => props.logo || localLogo.value);

const scrollTo = (id: string) => {
    if (!import.meta.client) return;
    const el = document.getElementById(id);
    if (el) {
        el.scrollIntoView({ behavior: "smooth" });
    }
};
</script>

<template>
    <footer class="ed-landing-footer">
        <div class="max-w-7xl mx-auto px-4 sm:px-8 py-12 sm:py-16 space-y-10">
            <div class="grid grid-cols-1 md:grid-cols-4 gap-8">
                <!-- Coluna 1: Logo Aberto & Resumo -->
                <div class="space-y-4">
                    <a href="#" class="inline-block">
                        <img
                            v-if="currentLogo"
                            :src="currentLogo"
                            alt="ENSI Logo"
                            class="h-10 w-auto object-contain transition-all"
                            :class="{ 'ensi-logo--dark': store.isDark }"
                        />
                        <div v-else class="ed-brand-mark">E</div>
                    </a>
                    <p class="text-sm leading-relaxed ensi-muted">
                        Escola Nacional de Saúde Integrada. Formando profissionais de excelência em saúde.
                    </p>
                </div>

                <!-- Coluna 2: Navegação -->
                <div class="space-y-3">
                    <p class="ed-label-sm uppercase ensi-accent">Navegação</p>
                    <ul class="space-y-2.5 text-sm">
                        <li>
                            <button type="button" @click="scrollTo('sobre')" class="ed-footer-link">
                                Sobre a ENSI
                            </button>
                        </li>
                        <li>
                            <button type="button" @click="scrollTo('cursos')" class="ed-footer-link">
                                Cursos & Ofertas
                            </button>
                        </li>
                        <li>
                            <button type="button" @click="scrollTo('diferenciais')" class="ed-footer-link">
                                Diferenciais
                            </button>
                        </li>
                        <li>
                            <button type="button" @click="scrollTo('duvidas')" class="ed-footer-link">
                                Dúvidas frequentes
                            </button>
                        </li>
                    </ul>
                </div>

                <!-- Coluna 3: Área do Aluno -->
                <div class="space-y-3">
                    <p class="ed-label-sm uppercase ensi-accent">Área do Aluno</p>
                    <ul class="space-y-2.5 text-sm">
                        <li>
                            <NuxtLink to="/auth/login" class="ed-footer-link inline-flex items-center gap-1.5">
                                <Icon name="ph:sign-in-bold" class="w-4 h-4 ensi-accent" />
                                <span>Acessar ambiente virtual</span>
                            </NuxtLink>
                        </li>
                        <li>
                            <NuxtLink to="/auth/recuperar_senha" class="ed-footer-link">
                                Recuperar senha
                            </NuxtLink>
                        </li>
                        <li>
                            <NuxtLink to="/auth/cadastro" class="ed-footer-link">
                                Novo cadastro
                            </NuxtLink>
                        </li>
                    </ul>
                </div>

                <!-- Coluna 4: Conecte-se -->
                <div class="space-y-3">
                    <p class="ed-label-sm uppercase ensi-accent">Conecte-se</p>
                    <div class="flex items-center gap-2 pt-1">
                        <a
                            href="https://wa.me/5511944998004"
                            target="_blank"
                            rel="noopener noreferrer"
                            class="ed-icon-btn"
                            aria-label="WhatsApp ENSI"
                            title="WhatsApp"
                        >
                            <Icon name="ph:whatsapp-logo-bold" class="w-4 h-4" />
                        </a>
                        <a
                            href="mailto:contato@ensi.com.br"
                            class="ed-icon-btn"
                            aria-label="E-mail ENSI"
                            title="E-mail"
                        >
                            <Icon name="ph:envelope-simple-bold" class="w-4 h-4" />
                        </a>
                    </div>
                </div>
            </div>

            <!-- Divisor e Copyright -->
            <div class="pt-8 ensi-divider flex flex-col sm:flex-row items-center justify-between gap-4">
                <p class="ed-label-sm uppercase ensi-muted-soft text-center sm:text-left">
                    © {{ currentYear }} ENSI — Escola Nacional de Saúde Integrada. Todos os direitos reservados.
                </p>
                <p class="ed-label-sm uppercase ensi-muted-soft">
                    Powered by EduClick
                </p>
            </div>
        </div>
    </footer>
</template>

<style scoped>
.ed-landing-footer {
    background-color: var(--ed-header-bg);
    border-top: 1px solid var(--ed-header-border);
    color: var(--ed-on-surface);
}

.ensi-logo--dark {
    filter: brightness(0) invert(1);
}

.ensi-accent {
    color: var(--ed-secondary);
}

.ensi-muted {
    color: var(--ed-on-surface-variant);
}

.ensi-muted-soft {
    color: var(--ed-outline);
}

.ensi-divider {
    border-top: 1px solid var(--ed-outline-variant);
}

.ed-footer-link {
    background: transparent;
    border: none;
    padding: 0;
    color: var(--ed-on-surface-variant);
    text-decoration: none;
    cursor: pointer;
    font-weight: 500;
    transition: color 140ms ease-out;
}

.ed-footer-link:hover {
    color: var(--ed-secondary);
}
</style>
