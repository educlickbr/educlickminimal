<script setup lang="ts">
import LandingHeader from "./LandingHeader.vue";
import LandingHero from "./LandingHero.vue";
import LandingSobre from "./LandingSobre.vue";
import LandingCursos from "./LandingCursos.vue";
import LandingDiferenciais from "./LandingDiferenciais.vue";
import LandingDuvidas from "./LandingDuvidas.vue";
import LandingContato from "./LandingContato.vue";
import LandingFooter from "./LandingFooter.vue";

const logoAberto = ref<string | null>(null);
const logoFechado = ref<string | null>(null);

onMounted(async () => {
    const { aplicarTemaDaEntidadePublica } = useTemaEntidade();
    const res = await aplicarTemaDaEntidadePublica();
    if (res.success && res.entidade?.branding) {
        const b = res.entidade.branding;
        logoAberto.value = b.logo_aberto || null;
        logoFechado.value = b.logo_fechado || b.logo_aberto || null;
    }
});
</script>

<template>
    <div class="ensi-landing min-h-screen flex flex-col">
        <LandingHeader :logo="logoFechado" />
        <main class="flex-1">
            <LandingHero />
            <LandingSobre />
            <LandingCursos />
            <LandingDiferenciais />
            <LandingDuvidas />
            <LandingContato />
        </main>
        <LandingFooter :logo="logoAberto" />
    </div>
</template>

<style scoped>
.ensi-landing {
    background-color: var(--ed-surface);
    color: var(--ed-on-surface);
}
</style>
