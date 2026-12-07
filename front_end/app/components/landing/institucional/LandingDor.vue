<template>
    <section
        id="dor"
        class="px-4 sm:px-8 py-16 sm:py-24 border-b"
        style="
            background-color: var(--ed-surface-low);
            border-color: var(--ed-outline-variant);
        "
    >
        <div class="max-w-7xl mx-auto">
            <div class="grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-12 items-stretch">
                <!-- Coluna Esquerda: O Problema -->
                <div class="lg:col-span-6 flex flex-col justify-between gap-6">
                    <div>
                        <span
                            class="ed-label-sm uppercase inline-block mb-3"
                            style="color: var(--ed-secondary)"
                        >
                            01 / O PROBLEMA
                        </span>
                        <h2
                            class="ed-font-headline text-2xl sm:text-4xl leading-[1.12]"
                            style="color: var(--ed-on-surface)"
                        >
                            Por que os sistemas prontos deixam sua equipe na mão?
                        </h2>
                    </div>

                    <div class="ed-dor-card">
                        <p
                            class="text-sm sm:text-base leading-relaxed mb-4"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            A maioria dos sistemas educacionais força sua escola
                            a se encaixar em um
                            <strong
                                class="font-semibold"
                                style="color: var(--ed-on-surface)"
                            >
                                modelo fechado
                            </strong>
                            . Seu modelo pedagógico muda, o sistema não acompanha.
                        </p>
                        <p
                            class="text-sm sm:text-base leading-relaxed"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Resultado? Sua equipe cria planilhas paralelas,
                            retrabalho e ruído entre dois registros da mesma
                            informação.
                        </p>

                        <div class="mt-6 flex flex-wrap gap-2">
                            <EdStatusPill
                                label="Planilhas paralelas"
                                variant="danger"
                            />
                            <EdStatusPill label="Retrabalho" variant="warning" />
                            <EdStatusPill
                                label="Dupla informação"
                                variant="neutral"
                            />
                        </div>
                    </div>
                </div>

                <!-- Coluna Direita: A Virada de Chave -->
                <div class="lg:col-span-6 flex">
                    <div class="ed-virada-card flex-1">
                        <div class="ed-virada-topbar" aria-hidden="true" />

                        <div class="flex items-center justify-between gap-3 mb-5">
                            <div class="ed-virada-icon">
                                <Icon
                                    name="ph:lightbulb-filament-bold"
                                    class="w-5 h-5"
                                    style="color: var(--ed-secondary)"
                                />
                            </div>
                            <span
                                class="ed-label-sm uppercase"
                                style="color: var(--ed-secondary)"
                            >
                                A VIRADA EDUCLICK
                            </span>
                        </div>

                        <h3
                            class="ed-font-headline text-xl sm:text-2xl leading-snug mb-3"
                            style="color: var(--ed-on-surface)"
                        >
                            O Educlick resolve o que é comum a toda escola, mas
                            foi feito para ser
                            <span style="color: var(--ed-secondary)">
                                adaptado
                            </span>
                            exatamente onde sua operação é única.
                        </h3>

                        <p
                            class="text-sm leading-relaxed mb-6"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Não é só mais um sistema. É uma base sólida que
                            cresce com você.
                        </p>

                        <!-- Tabela comparativa sintética -->
                        <div class="ed-compare-grid mt-auto">
                            <div class="ed-compare-row">
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    FLUXO PEDAGÓGICO
                                </span>
                                <span
                                    class="text-xs font-semibold"
                                    style="color: var(--ed-on-surface)"
                                >
                                    Regras próprias sem gambiarra
                                </span>
                            </div>
                            <div class="ed-compare-row">
                                <span
                                    class="ed-label-sm uppercase"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    DADOS CENTRALIZADOS
                                </span>
                                <span
                                    class="text-xs font-semibold"
                                    style="color: var(--ed-on-surface)"
                                >
                                    Zero planilha paralela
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
    padding: 24px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    border-left: 3px solid var(--ed-error);
    background-color: var(--ed-card-bg);
}

.ed-virada-card {
    position: relative;
    display: flex;
    flex-direction: column;
    padding: 28px 24px 24px;
    border-radius: 4px;
    border: 1px solid var(--ed-aside-border);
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
    width: 40px;
    height: 40px;
    border-radius: 4px;
    border: 1px solid var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    display: flex;
    align-items: center;
    justify-content: center;
}

.ed-compare-grid {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    overflow: hidden;
}

.ed-compare-row {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    padding: 10px 14px;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-compare-row:last-child {
    border-bottom: none;
}
</style>
