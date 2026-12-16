<script setup lang="ts">
/**
 * LandingDiferenciais.vue - Diferenciais competitivos da ENSI (.ed-shell)
 */
const diferenciais = [
    {
        icon: "ph:student-bold",
        title: "Corpo docente de excelência",
        description:
            "Desenvolva-se ao lado de profissionais que são referência na assistência, na gestão, na formação e na formulação de políticas de saúde.",
    },
    {
        icon: "ph:desktop-bold",
        title: "Plataforma exclusiva",
        description:
            "Ambiente virtual de aprendizado intuitivo, moderno e acessível de qualquer dispositivo.",
    },
    {
        icon: "ph:certificate-bold",
        title: "Certificação ENSI",
        description:
            "Certificados emitidos por uma instituição comprometida com a excelência e a qualificação dos profissionais da saúde.",
    },
    {
        icon: "ph:headset-bold",
        title: "Suporte individualizado",
        description:
            "Equipe pedagógica dedicada a apoiar a sua jornada do primeiro dia até a conclusão do curso.",
    },
];
</script>

<template>
    <section id="diferenciais" class="ensi-section">
        <div class="max-w-7xl mx-auto px-4 sm:px-8 py-16 sm:py-24 space-y-12">
            <!-- Cabeçalho -->
            <div class="max-w-3xl space-y-4">
                <span class="ensi-badge ed-label-sm uppercase inline-block px-3 py-1">
                    Diferenciais ENSI
                </span>
                <h2 class="ed-font-headline text-3xl sm:text-4xl tracking-tight ensi-title">
                    Excelência que transforma trajetórias profissionais.
                </h2>
                <p class="text-base leading-relaxed ensi-body">
                    Uma infraestrutura educacional moderna projetada para oferecer a melhor experiência de aprendizagem e acompanhamento.
                </p>
            </div>

            <!-- Grid de Diferenciais -->
            <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
                <div
                    v-for="item in diferenciais"
                    :key="item.title"
                    class="ensi-card p-6 flex flex-col gap-4 relative overflow-hidden"
                >
                    <div class="ensi-accent-bar" aria-hidden="true"></div>
                    <div class="ensi-icon-box w-10 h-10 flex items-center justify-center mt-1">
                        <Icon :name="item.icon" class="w-5 h-5" />
                    </div>
                    <h3 class="ed-font-headline text-lg ensi-title">
                        {{ item.title }}
                    </h3>
                    <p class="text-sm leading-relaxed ensi-body">
                        {{ item.description }}
                    </p>
                </div>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ensi-section {
    background-color: var(--ed-surface-low);
    border-top: 1px solid var(--ed-outline-variant);
}

.ensi-badge {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-radius: 2px;
}

.ensi-title {
    color: var(--ed-on-surface);
}

.ensi-body {
    color: var(--ed-on-surface-variant);
}

.ensi-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    transition: border-color 140ms ease-out;
}

.ensi-card:hover {
    border-color: var(--ed-border-strong);
}

.ensi-accent-bar {
    position: absolute;
    top: 0;
    left: 0;
    right: 0;
    height: 3px;
    background-color: var(--ed-secondary);
}

.ensi-icon-box {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-radius: 4px;
}
</style>
