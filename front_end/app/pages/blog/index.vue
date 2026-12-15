<script setup lang="ts">
import "~/assets/css/educlick-landing.css";

definePageMeta({ layout: false });

useHead({
    link: [
        { rel: "preconnect", href: "https://fonts.googleapis.com" },
        {
            rel: "preconnect",
            href: "https://fonts.gstatic.com",
            crossorigin: "",
        },
        {
            rel: "stylesheet",
            href: "https://fonts.googleapis.com/css2?family=Geist+Mono:wght@400;500;600&family=Geist:wght@400;500;600;700&family=Newsreader:ital,opsz,wght@0,6..72,400;0,6..72,500;1,6..72,400&display=swap",
        },
    ],
});

const draftEntries = [
    {
        code: "01",
        tag: "ARQUITETURA",
        title: "Por que sistemas escolares genéricos travam escolas livres e centros culturais",
        excerpt:
            "A diferença entre operar sobre um apartamento alugado de paredes fixas e construir sobre blocos modulares reutilizáveis.",
        status: "EM BREVE",
        accent: "var(--ec-sage)",
    },
    {
        code: "02",
        tag: "OPERAÇÃO DE PALCO",
        title: "Do diário de classe à mesa de som: por que eventos culturais pertencem ao núcleo do sistema",
        excerpt:
            "Como escaleta ao vivo, cronômetro regressivo, disparo de áudio e estoque de brindes eliminam planilhas e retrabalho.",
        status: "EM BREVE",
        accent: "var(--ec-lilac)",
    },
    {
        code: "03",
        tag: "NA PRÁTICA",
        title: "SP Escola de Dança: bastidores de uma operação modular feita sob medida",
        excerpt:
            "Relato real sobre substituição docente inteligente, diário adaptado e evolução contínua com a casa/0.",
        status: "EM BREVE",
        accent: "var(--ec-yellow)",
    },
];
</script>

<template>
    <div class="ed-home ed-blog-page">
        <header class="ed-sub-topbar">
            <div class="flex items-center gap-4">
                <NuxtLink
                    to="/"
                    class="ed-home-close-btn"
                    aria-label="Voltar para a capa"
                    title="Voltar para a capa"
                >
                    <Icon name="ph:x-bold" class="w-5 h-5" />
                </NuxtLink>
                <span
                    class="ed-home-mono text-xs uppercase tracking-wider"
                    style="color: var(--ec-ink-soft)"
                >
                    / BLOG · EDUCLICK &amp; CASA/0
                </span>
            </div>

            <NuxtLink to="/contato" class="ed-home-slash-btn">
                <span class="ed-home-slash-prefix" aria-hidden="true">/</span>
                <span class="ed-home-slash-label">Contato</span>
            </NuxtLink>
        </header>

        <main class="ed-blog-main">
            <div class="max-w-2xl flex flex-col gap-3">
                <h1 class="ed-home-serif text-4xl sm:text-5xl leading-[1.04]">
                    Caderno editorial
                </h1>
                <p
                    class="text-sm sm:text-base leading-relaxed"
                    style="color: var(--ec-ink-soft)"
                >
                    Notas de produto, arquitetura modular, bastidores de
                    instituições culturais e atualizações do EduClick construídas
                    pela casa/0.
                </p>
            </div>

            <hr class="ed-dashed-rule" />

            <div class="grid grid-cols-1 md:grid-cols-3 gap-6">
                <article
                    v-for="post in draftEntries"
                    :key="post.code"
                    class="ed-blog-card"
                >
                    <div class="flex items-center justify-between gap-2">
                        <span
                            class="ed-blog-tag ed-home-mono"
                            :style="{ backgroundColor: post.accent }"
                        >
                            {{ post.code }} · {{ post.tag }}
                        </span>
                        <span
                            class="ed-home-mono text-[10px] uppercase"
                            style="color: var(--ec-ink-muted)"
                        >
                            {{ post.status }}
                        </span>
                    </div>

                    <h2
                        class="ed-home-serif text-2xl leading-snug"
                        style="color: var(--ec-ink)"
                    >
                        {{ post.title }}
                    </h2>

                    <p
                        class="text-sm leading-relaxed"
                        style="color: var(--ec-ink-soft)"
                    >
                        {{ post.excerpt }}
                    </p>
                </article>
            </div>
        </main>
    </div>
</template>

<style scoped>
.ed-blog-page {
    display: flex;
    flex-direction: column;
    min-height: 100dvh;
}

.ed-sub-topbar {
    width: 100%;
    max-width: 1440px;
    margin: 0 auto;
    padding: 20px 24px 0;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
}

@media (min-width: 1024px) {
    .ed-sub-topbar {
        padding: 24px 36px 0;
    }
}

.ed-blog-main {
    width: 100%;
    max-width: 1320px;
    margin: 0 auto;
    padding: 36px 24px 72px;
    display: flex;
    flex-direction: column;
    gap: 28px;
}

@media (min-width: 1024px) {
    .ed-blog-main {
        padding: 48px 36px 72px;
    }
}

.ed-dashed-rule {
    border: none;
    border-top: 1px dashed var(--ec-line-soft);
    margin: 0;
}

.ed-blog-card {
    border: 1px solid var(--ec-line);
    background-color: var(--ec-card);
    padding: 24px;
    display: flex;
    flex-direction: column;
    gap: 14px;
}

.ed-blog-tag {
    padding: 3px 8px;
    font-size: 10.5px;
    border: 1px solid var(--ec-line);
    color: var(--ec-ink);
}
</style>
