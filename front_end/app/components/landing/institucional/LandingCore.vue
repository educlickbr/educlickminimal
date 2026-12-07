<script setup lang="ts">
const corePillars = [
    {
        code: "01",
        title: "Base Pedagógica Reutilizável",
        description:
            "Cadastre componentes, módulos e matrizes curriculares uma única vez. Atualize no repositório central e veja o reflexo em todas as turmas — sem duplicar conteúdo manualmente.",
        icon: "ph:stack-bold",
        tag: "PLANEJAMENTO",
    },
    {
        code: "02",
        title: "Conteúdo que Acompanha o Aluno",
        description:
            "O aluno recebe o material base do curso combinado com o que há de mais novo: avisos da semana, tarefas com prazo, conteúdos temporários — tudo organizado no programa vigente.",
        icon: "ph:student-bold",
        tag: "EXECUÇÃO",
    },
    {
        code: "03",
        title: "Operação Comercial sem Atrito",
        description:
            "Crie ofertas de cursos, oficinas ou extensão em poucos cliques. O sistema organiza ciclos e gerencia requisitos automaticamente.",
        icon: "ph:shopping-cart-bold",
        tag: "CONVERSÃO",
    },
];
</script>

<template>
    <section
        id="core"
        class="px-4 sm:px-8 py-16 sm:py-24 border-b"
        style="border-color: var(--ed-outline-variant)"
    >
        <div class="max-w-7xl mx-auto flex flex-col gap-10 sm:gap-12">
            <!-- Header -->
            <div class="flex flex-col md:flex-row md:items-end justify-between gap-4">
                <div class="max-w-3xl">
                    <span
                        class="ed-label-sm uppercase inline-block mb-3"
                        style="color: var(--ed-secondary)"
                    >
                        02 / COMO FUNCIONA
                    </span>
                    <h2
                        class="ed-font-headline text-2xl sm:text-4xl leading-[1.12]"
                        style="color: var(--ed-on-surface)"
                    >
                        Uma estrutura que separa o planejamento da execução
                    </h2>
                </div>
                <span
                    class="ed-label-sm uppercase shrink-0"
                    style="color: var(--ed-on-surface-variant)"
                >
                    3 PILARES INTEGRADOS
                </span>
            </div>

            <!-- 3 Colunas em moldura editorial -->
            <div class="ed-core-grid grid grid-cols-1 md:grid-cols-3">
                <article
                    v-for="item in corePillars"
                    :key="item.code"
                    class="ed-core-card group"
                >
                    <span class="ed-core-topbar" aria-hidden="true" />

                    <div class="flex items-center justify-between gap-3">
                        <div class="ed-core-icon">
                            <Icon
                                :name="item.icon"
                                class="w-5 h-5"
                                style="color: var(--ed-secondary)"
                            />
                        </div>
                        <span
                            class="ed-label-sm uppercase tabular-nums"
                            style="color: var(--ed-outline)"
                        >
                            {{ item.code }} · {{ item.tag }}
                        </span>
                    </div>

                    <h3
                        class="ed-font-headline text-lg sm:text-xl leading-snug"
                        style="color: var(--ed-on-surface)"
                    >
                        {{ item.title }}
                    </h3>

                    <p
                        class="text-sm leading-relaxed"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        {{ item.description }}
                    </p>
                </article>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ed-core-grid {
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
}

.ed-core-card {
    position: relative;
    display: flex;
    flex-direction: column;
    gap: 16px;
    padding: 28px 24px;
    border-bottom: 1px solid var(--ed-outline-variant);
    transition: background-color 140ms ease-out;
}

.ed-core-card:last-child {
    border-bottom: none;
}

@media (min-width: 768px) {
    .ed-core-card {
        border-bottom: none;
        border-right: 1px solid var(--ed-outline-variant);
    }
    .ed-core-card:last-child {
        border-right: none;
    }
}

.ed-core-card:hover {
    background-color: var(--ed-surface-low);
}

.ed-core-topbar {
    position: absolute;
    top: 0;
    left: 0;
    right: 0;
    height: 3px;
    background-color: var(--ed-secondary);
    opacity: 0;
    transition: opacity 140ms ease-out;
}

.ed-core-card:hover .ed-core-topbar {
    opacity: 1;
}

.ed-core-icon {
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
</style>
