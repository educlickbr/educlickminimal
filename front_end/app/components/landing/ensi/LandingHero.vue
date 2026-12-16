<script setup lang="ts">
/**
 * LandingHero.vue - Seção Hero editorial da ENSI (.ed-shell)
 *
 * Apresentação principal da marca, chamadas para ação e métricas oficiais (Accolades).
 */
const scrollTo = (id: string) => {
    if (!import.meta.client) return;
    const el = document.getElementById(id);
    if (el) {
        el.scrollIntoView({ behavior: "smooth" });
    }
};

const accolades = [
    {
        icon: "ph:seal-check-bold",
        value: "10 Anos",
        label: "No mercado",
    },
    {
        icon: "ph:users-three-bold",
        value: "Mais de 1.000",
        label: "Alunos",
    },
    {
        icon: "ph:certificate-bold",
        value: "+ de 40 cursos",
        label: "Realizados",
    },
    {
        icon: "ph:brain-bold",
        value: "Dezenas de",
        label: "Produções científicas",
    },
];
</script>

<template>
    <section class="ensi-hero">
        <div class="max-w-7xl mx-auto px-4 sm:px-8 py-16 sm:py-24 lg:py-28 space-y-14 sm:space-y-16">
            <div class="max-w-3xl space-y-6">
                <!-- Eyebrow -->
                <div class="ensi-eyebrow inline-flex items-center gap-2 px-3 py-1.5">
                    <span class="ensi-eyebrow-dot" aria-hidden="true"></span>
                    <span class="ed-label-sm uppercase">
                        Escola Nacional de Saúde Integrada · Desde 2013
                    </span>
                </div>

                <!-- Headline -->
                <h1 class="ed-font-headline text-4xl sm:text-5xl lg:text-6xl leading-[1.08] tracking-tight ensi-title">
                    Formando profissionais de excelência na
                    <span class="ensi-accent">área da saúde</span>
                </h1>

                <!-- Frase da Marca -->
                <p class="text-base sm:text-lg leading-relaxed max-w-2xl ensi-subtitle">
                    Somos mais que uma escola de saúde, somos uma casa onde seus integrantes partilham dos mesmos valores e objetivos.
                </p>

                <!-- CTAs -->
                <div class="flex flex-col sm:flex-row items-stretch sm:items-center gap-3 pt-2">
                    <button
                        type="button"
                        @click="scrollTo('cursos')"
                        class="ed-btn-primary inline-flex items-center justify-center gap-2.5 px-6 py-3.5 ed-label-md uppercase"
                    >
                        <span>Conhecer nossos cursos</span>
                        <Icon name="ph:arrow-right-bold" class="w-4 h-4" />
                    </button>

                    <NuxtLink
                        to="/auth/login"
                        class="ed-btn-secondary inline-flex items-center justify-center gap-2 px-6 py-3.5 ed-label-md uppercase no-underline"
                    >
                        <Icon name="ph:user-bold" class="w-4 h-4 ensi-accent" />
                        <span>Ambiente do aluno</span>
                    </NuxtLink>
                </div>
            </div>

            <!-- Métricas Oficiais (Accolades) -->
            <div class="grid grid-cols-2 lg:grid-cols-4 gap-4 pt-10 ensi-divider">
                <div
                    v-for="item in accolades"
                    :key="item.value"
                    class="ensi-stat-card p-5 sm:p-6 flex flex-col gap-3"
                >
                    <div class="ensi-icon-box w-10 h-10 flex items-center justify-center">
                        <Icon :name="item.icon" class="w-5 h-5" />
                    </div>
                    <div>
                        <p class="ed-font-headline text-xl sm:text-2xl ensi-title">
                            {{ item.value }}
                        </p>
                        <p class="ed-label-sm uppercase mt-1 ensi-muted">
                            {{ item.label }}
                        </p>
                    </div>
                </div>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ensi-hero {
    background-color: var(--ed-surface);
}

.ensi-eyebrow {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border: 1px solid color-mix(in srgb, var(--ed-secondary) 30%, transparent);
    border-radius: 2px;
}

.ensi-eyebrow-dot {
    width: 6px;
    height: 6px;
    border-radius: 9999px;
    background-color: var(--ed-secondary);
}

.ensi-title {
    color: var(--ed-on-surface);
}

.ensi-accent {
    color: var(--ed-secondary);
}

.ensi-subtitle {
    color: var(--ed-on-surface-variant);
}

.ensi-muted {
    color: var(--ed-on-surface-variant);
}

.ensi-divider {
    border-top: 1px solid var(--ed-outline-variant);
}

.ensi-stat-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    transition: border-color 140ms ease-out;
}

.ensi-stat-card:hover {
    border-color: var(--ed-border-strong);
}

.ensi-icon-box {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-radius: 4px;
}
</style>
