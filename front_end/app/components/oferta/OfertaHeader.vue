<script setup lang="ts">
defineProps<{
    logoUrl: string;
    nomeEntidade: string;
    authenticated: boolean;
}>();
</script>

<template>
    <header class="sticky top-0 z-50 bg-background/80 backdrop-blur-xl border-b border-divider">
        <div class="max-w-7xl mx-auto px-6 h-16 flex items-center justify-between">
            <NuxtLink to="/oferta" class="flex items-center gap-3" :aria-label="`${nomeEntidade} — cursos`">
                <img :src="logoUrl" :alt="nomeEntidade" class="h-8 w-auto rounded" />
            </NuxtLink>

            <nav class="hidden md:flex items-center gap-8" aria-label="Navegação principal">
                <NuxtLink to="/" class="text-xs font-bold text-secondary/50 hover:text-primary transition-colors">Início</NuxtLink>
                <NuxtLink to="/oferta" class="text-xs font-bold text-text">Cursos</NuxtLink>
                <a href="#sobre" class="text-xs font-bold text-secondary/50 hover:text-primary transition-colors">Sobre</a>
            </nav>

            <NuxtLink
                v-if="!authenticated"
                to="/auth/login"
                class="text-xs font-black uppercase tracking-widest text-primary hover:text-primary/80 transition-colors"
            >
                Entrar
            </NuxtLink>
            <NuxtLink
                v-else
                to="/meus-processos"
                class="text-xs font-black uppercase tracking-widest text-primary hover:text-primary/80 transition-colors"
            >
                Meus Cursos
            </NuxtLink>
        </div>
    </header>
</template>
