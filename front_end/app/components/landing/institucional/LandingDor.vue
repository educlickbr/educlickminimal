<template>
    <section
        id="problema"
        class="px-4 sm:px-8 py-16 sm:py-24 border-b"
        style="
            background-color: var(--ed-surface-low);
            border-color: var(--ed-outline-variant);
        "
    >
        <div class="max-w-7xl mx-auto flex flex-col gap-10">
            <!-- Header -->
            <div class="max-w-3xl">
                <span
                    class="ed-label-sm uppercase inline-block mb-3"
                    style="color: var(--ed-secondary)"
                >
                    01 / POR QUE OS ERPS TRAVAM
                </span>
                <h2
                    class="ed-font-headline text-2xl sm:text-4xl leading-[1.12]"
                    style="color: var(--ed-on-surface)"
                >
                    Sistemas escolares foram feitos para caixas fechadas. A sua
                    instituição, não.
                </h2>
            </div>

            <div
                class="grid grid-cols-1 lg:grid-cols-12 gap-6 lg:gap-8 items-stretch"
            >
                <!-- Coluna Esquerda: O Apartamento Alugado -->
                <div class="lg:col-span-6 flex">
                    <div class="ed-dor-card flex-1 flex flex-col justify-between">
                        <div>
                            <div
                                class="flex items-center justify-between gap-3 mb-5"
                            >
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-outline)"
                                >
                                    O SAAS TRADICIONAL
                                </span>
                                <EdStatusPill
                                    label="O Apartamento Alugado"
                                    variant="neutral"
                                />
                            </div>

                            <p
                                class="text-sm sm:text-base leading-relaxed mb-4"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                A maioria dos ERPs educacionais exige ensino
                                seriado, nota bimestral e paredes rígidas de
                                alvenaria. Quando a sua escola de dança, música,
                                cinema, artes ou centro cultural trabalha com
                                <strong
                                    class="font-semibold"
                                    style="color: var(--ed-on-surface)"
                                >
                                    Aprendizagem Baseada em Problemas (PBL)
                                </strong>
                                , grupos dinâmicos, avaliação não-hierárquica ou
                                realiza mostras, festas e eventos culturais, o
                                sistema te abandona.
                            </p>

                            <p
                                class="text-sm sm:text-base leading-relaxed"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                A equipe volta para o Excel, o cronômetro no
                                celular e o controle manual de estoque —
                                pagando por um software que não acompanha a vida
                                real do espaço.
                            </p>
                        </div>

                        <div class="mt-6 pt-5 border-t flex flex-wrap gap-2" style="border-color: var(--ed-outline-variant)">
                            <EdStatusPill
                                label="Ensino seriado engessado"
                                variant="danger"
                            />
                            <EdStatusPill
                                label="Planilhas paralelas"
                                variant="warning"
                            />
                            <EdStatusPill
                                label="Eventos fora do sistema"
                                variant="neutral"
                            />
                        </div>
                    </div>
                </div>

                <!-- Coluna Direita: A Casa de Paredes Modulares -->
                <div class="lg:col-span-6 flex">
                    <div class="ed-virada-card flex-1">
                        <div class="ed-virada-topbar" aria-hidden="true" />

                        <div class="flex items-center justify-between gap-3 mb-5">
                            <div class="ed-virada-icon">
                                <Icon
                                    name="ph:squares-four-bold"
                                    class="w-5 h-5"
                                    style="color: var(--ed-secondary)"
                                />
                            </div>
                            <span
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-secondary)"
                            >
                                A CASA DE PAREDES MODULARES
                            </span>
                        </div>

                        <h3
                            class="ed-font-headline text-xl sm:text-2xl leading-snug mb-3"
                            style="color: var(--ed-on-surface)"
                        >
                            O núcleo já vem pronto para morar no dia 1.
                            <span style="color: var(--ed-secondary)">
                                As paredes se movem
                            </span>
                            conforme a sua operação.
                        </h3>

                        <p
                            class="text-sm leading-relaxed mb-6"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            No EduClick, o básico acadêmico funciona de fábrica,
                            mas a estrutura é feita de blocos reutilizáveis.
                            Você reorganiza trilhas, cria fluxos próprios de
                            avaliação e opera eventos culturais inteiros sem
                            precisar deformar a rotina da equipe para caber no
                            software.
                        </p>

                        <!-- Tabela comparativa sintética -->
                        <div class="ed-compare-grid mt-auto">
                            <div class="ed-compare-row">
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    MODELO PEDAGÓGICO
                                </span>
                                <span
                                    class="text-xs font-semibold text-right"
                                    style="color: var(--ed-on-surface)"
                                >
                                    Não-hierárquico, PBL ou seriado tradicional
                                </span>
                            </div>
                            <div class="ed-compare-row">
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    OPERAÇÃO CULTURAL
                                </span>
                                <span
                                    class="text-xs font-semibold text-right"
                                    style="color: var(--ed-on-surface)"
                                >
                                    Do palco ao estoque de brindes no mesmo
                                    lugar
                                </span>
                            </div>
                            <div class="ed-compare-row">
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    FEITO PARA
                                </span>
                                <span
                                    class="text-xs font-semibold text-right"
                                    style="color: var(--ed-secondary)"
                                >
                                    Escolas livres, artes, dança, música, cinema
                                    &amp; centros culturais
                                </span>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ed-dor-card {
    padding: 24px 28px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

.ed-virada-card {
    position: relative;
    display: flex;
    flex-direction: column;
    padding: 24px 28px;
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
}

.ed-virada-topbar {
    position: absolute;
    top: 0;
    left: 0;
    right: 0;
    height: 3px;
    background-color: var(--ed-secondary);
}

.ed-virada-icon {
    width: 38px;
    height: 38px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-compare-grid {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    overflow: hidden;
    background-color: var(--ed-surface-lowest);
}

.ed-compare-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding: 10px 14px;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-compare-row:last-child {
    border-bottom: none;
}
</style>
