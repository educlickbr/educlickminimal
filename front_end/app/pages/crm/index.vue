<script setup lang="ts">
definePageMeta({ layout: false });

const viewModes = [
    { key: "lista", label: "LISTA" },
    { key: "kanban", label: "KANBAN" },
];

const activeView = ref("lista");
</script>

<template>
    <NuxtLayout name="wide-02">
        <template #header-tabs>
            <EdTabs
                v-model="activeView"
                :options="viewModes"
                ariaLabel="Visualização do CRM"
            />
        </template>

        <template #header-actions>
            <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">
                ADMINISTRATIVO
            </span>
        </template>

        <section class="crm-test-page">
            <header class="crm-test-heading">
                <div>
                    <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">
                        COMERCIAL / CRM
                    </span>
                    <h1 class="ed-font-headline text-3xl sm:text-4xl" style="color: var(--ed-on-surface)">
                        Relacionamento comercial
                    </h1>
                    <p class="crm-test-description">
                        A base visual do CRM está pronta. A próxima etapa será conectar esta área ao pipeline de leads por entidade.
                    </p>
                </div>

                <div class="crm-test-status" role="status">
                    <span class="crm-test-status-dot" aria-hidden="true" />
                    <span class="ed-label-sm uppercase">PÁGINA DE TESTE</span>
                </div>
            </header>

            <div class="crm-test-grid">
                <article class="crm-test-card crm-test-card--accent">
                    <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">
                        VISÃO ATIVA
                    </span>
                    <strong class="crm-test-value">{{ activeView.toUpperCase() }}</strong>
                    <p>Lista e Kanban serão alternados neste mesmo espaço.</p>
                </article>

                <article class="crm-test-card">
                    <span class="ed-label-sm uppercase" style="color: var(--ed-on-surface-variant)">
                        ESCOPO
                    </span>
                    <strong class="crm-test-value">ENTIDADE ATIVA</strong>
                    <p>Cada operação do CRM respeitará a empresa da sessão.</p>
                </article>

                <article class="crm-test-card">
                    <span class="ed-label-sm uppercase" style="color: var(--ed-on-surface-variant)">
                        ACESSO
                    </span>
                    <strong class="crm-test-value">ADMIN</strong>
                    <p>O botão e a rota estão protegidos pela permissão administrativa.</p>
                </article>
            </div>

            <div class="crm-test-workspace">
                <div>
                    <span class="ed-label-sm uppercase" style="color: var(--ed-outline)">
                        PRÓXIMA ETAPA
                    </span>
                    <h2 class="ed-font-headline text-xl sm:text-2xl" style="color: var(--ed-on-surface)">
                        Preparar o espaço de trabalho
                    </h2>
                </div>
                <p class="crm-test-description">
                    Este painel é propositalmente simples para validarmos navegação, sessão, permissão, entidade ativa e o caminho visual antes de desenhar os componentes definitivos.
                </p>
            </div>
        </section>
    </NuxtLayout>
</template>

<style scoped>
.crm-test-page {
    display: flex;
    flex-direction: column;
    gap: 24px;
    min-height: 100%;
}

.crm-test-heading {
    display: flex;
    align-items: flex-start;
    justify-content: space-between;
    gap: 24px;
    padding-bottom: 8px;
}

.crm-test-description {
    max-width: 720px;
    margin-top: 10px;
    color: var(--ed-on-surface-variant);
    font-size: 0.95rem;
    line-height: 1.65;
}

.crm-test-status {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    flex-shrink: 0;
    padding: 8px 10px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    color: var(--ed-on-surface-variant);
}

.crm-test-status-dot {
    width: 7px;
    height: 7px;
    border-radius: 50%;
    background: var(--ed-success);
}

.crm-test-grid {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    gap: 12px;
}

.crm-test-card,
.crm-test-workspace {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background: var(--ed-card-bg);
}

.crm-test-card {
    display: flex;
    flex-direction: column;
    gap: 10px;
    min-height: 150px;
    padding: 18px;
}

.crm-test-card--accent {
    border-top: 3px solid var(--ed-secondary);
}

.crm-test-card p,
.crm-test-workspace p {
    color: var(--ed-on-surface-variant);
    font-size: 0.82rem;
    line-height: 1.55;
}

.crm-test-value {
    color: var(--ed-on-surface);
    font-family: var(--ed-font-display);
    font-size: 1.35rem;
    letter-spacing: 0.02em;
}

.crm-test-workspace {
    display: flex;
    align-items: flex-start;
    justify-content: space-between;
    gap: 24px;
    min-height: 220px;
    padding: 24px;
    background: var(--ed-surface-low);
}

.crm-test-workspace p {
    max-width: 560px;
    margin-top: 0;
}

@media (max-width: 767px) {
    .crm-test-heading,
    .crm-test-workspace {
        flex-direction: column;
    }

    .crm-test-grid {
        grid-template-columns: 1fr;
    }

    .crm-test-card {
        min-height: auto;
    }
}
</style>
