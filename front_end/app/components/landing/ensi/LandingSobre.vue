<script setup lang="ts">
/**
 * LandingSobre.vue - Seção Institucional / História da ENSI (.ed-shell)
 *
 * Apresenta a história oficial da ENSI, fundada em 2013 por docentes universitários da área da saúde.
 */
const pilares = [
    {
        icon: "ph:first-aid-kit-bold",
        title: "Saúde integrada",
        description:
            "Visão holística e interdisciplinar que une diferentes saberes da saúde para o cuidado completo do paciente.",
    },
    {
        icon: "ph:graduation-cap-bold",
        title: "Docentes de excelência",
        description:
            "Corpo docente que integra excelência acadêmica, experiência prática e compromisso com a transformação da saúde.",
    },
    {
        icon: "ph:atom-bold",
        title: "Produção científica",
        description:
            "Forte embasamento teórico e incentivo à pesquisa e desenvolvimento de evidências científicas.",
    },
];
</script>

<template>
    <section id="sobre" class="ensi-section">
        <div class="max-w-7xl mx-auto px-4 sm:px-8 py-16 sm:py-24 space-y-12 sm:space-y-16">
            <!-- Cabeçalho da Seção -->
            <div class="max-w-3xl space-y-4">
                <span class="ensi-badge ed-label-sm uppercase inline-block px-3 py-1">
                    História & Propósito
                </span>
                <h2 class="ed-font-headline text-3xl sm:text-4xl tracking-tight ensi-title">
                    Nossa trajetória na formação em saúde
                </h2>
                <p class="text-base sm:text-lg italic ensi-accent">
                    “Somos mais que uma escola de saúde, somos uma casa onde seus integrantes partilham dos mesmos valores e objetivos.”
                </p>
            </div>

            <!-- História Oficial da ENSI -->
            <div class="ensi-story-card p-6 sm:p-10 space-y-6">
                <div class="space-y-4 text-base leading-relaxed ensi-body">
                    <p class="ed-font-headline text-xl sm:text-2xl leading-snug ensi-title">
                        Fundada em 2013, a Escola Nacional de Saúde Integrada (ENSI) teve sua história iniciada antes mesmo de sua concepção.
                    </p>
                    <p>
                        Ela se configurou a partir da experiência de um grupo de docentes universitários envolvidos na formação de profissionais de diversos cursos da área da saúde, entre elas a biomedicina, a enfermagem, a farmácia, a fisioterapia, a fonoaudiologia, a nutrição e a psicologia. Este grupo partilhava a experiência de desenvolver disciplinas integradas na graduação.
                    </p>
                </div>

                <!-- Formação Interdisciplinar e Multiprofissional -->
                <div class="pt-5 ensi-divider">
                    <p class="ed-label-md ensi-accent font-semibold">
                        FORMAÇÃO INTERDISCIPLINAR e MULTIPROFISSIONAL
                    </p>
                </div>
            </div>

            <!-- Três Pilares ENSI -->
            <div class="grid grid-cols-1 md:grid-cols-3 gap-6">
                <div
                    v-for="pilar in pilares"
                    :key="pilar.title"
                    class="ensi-card p-6 sm:p-8 flex flex-col gap-4"
                >
                    <div class="ensi-icon-box w-11 h-11 flex items-center justify-center">
                        <Icon :name="pilar.icon" class="w-5 h-5" />
                    </div>
                    <h3 class="ed-font-headline text-xl ensi-title">
                        {{ pilar.title }}
                    </h3>
                    <p class="text-sm sm:text-base leading-relaxed ensi-body">
                        {{ pilar.description }}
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

.ensi-accent {
    color: var(--ed-secondary);
}

.ensi-divider {
    border-top: 1px solid var(--ed-outline-variant);
}

.ensi-story-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-border-strong);
    border-radius: 4px;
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

.ensi-icon-box {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-radius: 4px;
}
</style>
