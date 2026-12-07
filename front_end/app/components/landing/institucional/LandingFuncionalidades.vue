<script setup lang="ts">
const features = [
    {
        code: "MÓDULO 01",
        title: "Diário de Classe Inteligente",
        description:
            "Frequência integrada. Aluno enviou atestado? O sistema processa e automatiza abonos — menos trabalho manual pra secretaria.",
        icon: "ph:clipboard-text-bold",
        tag: "Automação",
        variant: "success" as const,
    },
    {
        code: "MÓDULO 02",
        title: "Processo Seletivo & Matrícula Digital",
        description:
            "Da inscrição ao contrato e documentos. Fluxo completo pro aluno, painel de controle centralizado pra sua equipe.",
        icon: "ph:files-bold",
        tag: "Ponta a ponta",
        variant: "warning" as const,
    },
    {
        code: "MÓDULO 03",
        title: "Gestão de Espaços e Calendários",
        description:
            "Calendário escolar + salas integrados. Sem choque de horários, com visibilidade em tempo real.",
        icon: "ph:calendar-bold",
        tag: "Integração",
        variant: "neutral" as const,
    },
];
</script>

<template>
    <section
        id="funcionalidades"
        class="px-4 sm:px-8 py-16 sm:py-24 border-b"
        style="
            background-color: var(--ed-surface-low);
            border-color: var(--ed-outline-variant);
        "
    >
        <div class="max-w-7xl mx-auto flex flex-col gap-10 sm:gap-12">
            <!-- Header -->
            <div class="max-w-3xl">
                <span
                    class="ed-label-sm uppercase inline-block mb-3"
                    style="color: var(--ed-secondary)"
                >
                    03 / FUNCIONALIDADES
                </span>
                <h2
                    class="ed-font-headline text-2xl sm:text-4xl leading-[1.12]"
                    style="color: var(--ed-on-surface)"
                >
                    Tudo que você precisa, pronto para usar
                </h2>
            </div>

            <!-- Cards -->
            <div class="grid grid-cols-1 md:grid-cols-3 gap-5 sm:gap-6">
                <article
                    v-for="feat in features"
                    :key="feat.code"
                    class="ed-feat-card"
                >
                    <div class="flex flex-col gap-4 flex-1 p-6">
                        <div class="flex items-center justify-between gap-3">
                            <div class="ed-feat-icon">
                                <Icon
                                    :name="feat.icon"
                                    class="w-5 h-5"
                                    style="color: var(--ed-secondary)"
                                />
                            </div>
                            <span
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-outline)"
                            >
                                {{ feat.code }}
                            </span>
                        </div>

                        <h3
                            class="ed-font-headline text-lg leading-snug"
                            style="color: var(--ed-on-surface)"
                        >
                            {{ feat.title }}
                        </h3>

                        <p
                            class="text-sm leading-relaxed"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ feat.description }}
                        </p>
                    </div>

                    <div class="ed-feat-foot px-6 py-3.5">
                        <EdStatusPill
                            :label="feat.tag"
                            :variant="feat.variant"
                        />
                    </div>
                </article>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ed-feat-card {
    display: flex;
    flex-direction: column;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
    transition:
        border-color 140ms ease-out,
        background-color 140ms ease-out;
}

.ed-feat-card:hover {
    border-color: var(--ed-secondary);
}

.ed-feat-icon {
    width: 40px;
    height: 40px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-feat-foot {
    border-top: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    display: flex;
    align-items: center;
    justify-content: space-between;
}
</style>
