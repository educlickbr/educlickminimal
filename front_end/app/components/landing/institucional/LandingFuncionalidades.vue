<script setup lang="ts">
const modules = [
    {
        code: "MÓDULO 01 · PEDAGÓGICO ATIVO",
        title: "Ensino Não-Hierárquico & PBL",
        description:
            "Formação dinâmica de grupos de trabalho, trilhas flexíveis e registros de avaliação formativa sem depender de notas seriadas rígidas.",
        icon: "ph:git-fork-bold",
        tag: "PBL & Trilhas Livres",
        variant: "success" as const,
    },
    {
        code: "MÓDULO 02 · PALCO & PRODUÇÃO",
        title: "Gestão e Mesa de Evento Ao Vivo",
        description:
            "Monte a programação na esteira, escale colaboradores por turno, controle o tempo de cada etapa com recálculo automático e dispare músicas e efeitos sonoros com fade direto no navegador.",
        icon: "ph:sliders-horizontal-bold",
        tag: "Cronômetro & Disparo de Áudio",
        variant: "warning" as const,
    },
    {
        code: "MÓDULO 03 · CULTURA & FESTIVAIS",
        title: "Estoque, Brindes & Tarefas de Evento",
        description:
            "Organize festas, mostras e vendas de produtos ou brindes da instituição com controle de estoque, insumos e distribuição de tarefas da equipe integrada.",
        icon: "ph:package-bold",
        tag: "Operação de Eventos",
        variant: "neutral" as const,
    },
    {
        code: "MÓDULO 04 · ROTINA ACADÊMICA",
        title: "Diário de Classe Inteligente",
        description:
            "Chamada rápida com geolocalização, envio de atestados pelo aluno e processamento automático de abonos sem retrabalho manual para a secretaria.",
        icon: "ph:clipboard-text-bold",
        tag: "Automação de Frequência",
        variant: "success" as const,
    },
    {
        code: "MÓDULO 05 · ADMISSÃO & RECEITA",
        title: "Processos Seletivos, Editais & Checkout",
        description:
            "Formulários dinâmicos, envio de documentos, bancas de avaliação, assinatura de contratos e cobrança à vista, parcelada ou recorrente.",
        icon: "ph:files-bold",
        tag: "Ponta a Ponta",
        variant: "warning" as const,
    },
    {
        code: "MÓDULO 06 · INFRAESTRUTURA",
        title: "Espaços, Salas & Escala Docente",
        description:
            "Reserva de salas, estúdios e equipamentos sem choque de horário, com atribuição de professores titulares, substitutos e auxiliares.",
        icon: "ph:calendar-bold",
        tag: "Zero Conflito",
        variant: "neutral" as const,
    },
];
</script>

<template>
    <section
        id="modulos"
        class="px-4 sm:px-8 py-16 sm:py-24 border-b"
        style="
            background-color: var(--ed-surface-low);
            border-color: var(--ed-outline-variant);
        "
    >
        <div class="max-w-7xl mx-auto flex flex-col gap-10 sm:gap-12">
            <!-- Header -->
            <div
                class="flex flex-col md:flex-row md:items-end justify-between gap-4"
            >
                <div class="max-w-3xl">
                    <span
                        class="ed-label-sm uppercase inline-block mb-3"
                        style="color: var(--ed-secondary)"
                    >
                        03 / TUDO INTEGRADO
                    </span>
                    <h2
                        class="ed-font-headline text-2xl sm:text-4xl leading-[1.12]"
                        style="color: var(--ed-on-surface)"
                    >
                        O essencial da secretaria. O extraordinário da operação
                        cultural.
                    </h2>
                </div>
                <span
                    class="ed-label-sm uppercase shrink-0"
                    style="color: var(--ed-outline)"
                >
                    6 MÓDULOS CONECTADOS
                </span>
            </div>

            <!-- Grid 3x2 -->
            <div
                class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5 sm:gap-6"
            >
                <article
                    v-for="mod in modules"
                    :key="mod.code"
                    class="ed-feat-card"
                >
                    <div class="flex flex-col gap-4 flex-1 p-6">
                        <div class="flex items-center justify-between gap-3">
                            <div class="ed-feat-icon">
                                <Icon
                                    :name="mod.icon"
                                    class="w-5 h-5"
                                    style="color: var(--ed-secondary)"
                                />
                            </div>
                            <span
                                class="ed-label-sm uppercase text-right"
                                style="color: var(--ed-outline)"
                            >
                                {{ mod.code }}
                            </span>
                        </div>

                        <h3
                            class="ed-font-headline text-lg leading-snug"
                            style="color: var(--ed-on-surface)"
                        >
                            {{ mod.title }}
                        </h3>

                        <p
                            class="text-sm leading-relaxed"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            {{ mod.description }}
                        </p>
                    </div>

                    <div class="ed-feat-foot px-6 py-3.5">
                        <EdStatusPill
                            :label="mod.tag"
                            :variant="mod.variant"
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
