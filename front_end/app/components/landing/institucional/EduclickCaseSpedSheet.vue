<script setup lang="ts">
import "~/assets/css/educlick-landing.css";

const props = withDefaults(
    defineProps<{
        asOverlay?: boolean;
    }>(),
    {
        asOverlay: false,
    },
);

const emit = defineEmits<{
    (e: "back"): void;
    (e: "close"): void;
    (e: "open-contato"): void;
}>();

if (!props.asOverlay) {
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
}

const pillars = [
    {
        num: "01",
        title: "Processo seletivo múltiplo e inclusivo",
        text: "Cursos livres, técnicos, extensão e especialização têm fluxos e etapas completamente distintos entre si — incluindo avaliações presenciais. Como muitos candidatos vêm de contextos com menos acesso à tecnologia, o sistema contempla fichas impressas e fluxos presenciais integrados, garantindo que ninguém fique de fora por barreira técnica.",
        accent: "var(--ec-sage)",
    },
    {
        num: "02",
        title: "Avaliação conceitual viva",
        text: "Sem notas numéricas engessadas. A avaliação segue critérios conceituais próprios, vinculados à presença mínima em cada momento do ano. O estudante pode contestar o resultado dentro do sistema; se o docente aceitar, envia um projeto de recuperação avaliado na própria plataforma — e, aprovado, o conceito é atualizado na hora.",
        accent: "var(--ec-lilac)",
    },
    {
        num: "03",
        title: "Diário que entende a rotina de quem estuda e trabalha na área",
        text: "No diário da escola, atestado médico e justificativa são fluxos distintos. Quando o estudante falta porque está atuando profissionalmente na área da dança, pode enviar comprovação; o professor pode abonar ou solicitar um trabalho de compensação específico para aquele dia — tudo rastreado sem planilhas paralelas.",
        accent: "var(--ec-yellow)",
    },
    {
        num: "04",
        title: "Componentes optativos em contraturno",
        text: "Um módulo exclusivo da instituição onde o estudante cursa atividades extras no contraturno — e cada participação conversa diretamente com a jornada regular, impactando desde a compensação de faltas até a prioridade em bolsas.",
        accent: "var(--ec-sage)",
    },
    {
        num: "05",
        title: "Gestão automatizada de bolsas de estudo",
        text: "Cruzando automaticamente os dados de frequência, desempenho e participação que já vivem no sistema, a escola acompanha quem cumpre os critérios para manter o auxílio, gera relatórios individuais e garante transparência na alocação das bolsas.",
        accent: "var(--ec-lilac)",
    },
];

function handleBack() {
    if (props.asOverlay) {
        emit("back");
    } else {
        navigateTo("/sob-medida");
    }
}

function handleContato() {
    if (props.asOverlay) {
        emit("open-contato");
    } else {
        navigateTo("/contato");
    }
}
</script>

<template>
    <div class="ed-home ed-case-page">
        <header class="ed-sub-topbar">
            <div class="flex items-center gap-4">
                <button
                    type="button"
                    class="ed-home-close-btn"
                    aria-label="Voltar para Sob medida"
                    title="Voltar (Esc)"
                    @click="handleBack"
                >
                    <Icon name="ph:x-bold" class="w-5 h-5" />
                </button>
                <span
                    class="ed-home-mono text-xs uppercase tracking-wider"
                    style="color: var(--ec-ink-soft)"
                >
                    NA PRÁTICA · SP ESCOLA DE DANÇA
                </span>
            </div>

            <button
                type="button"
                class="ed-home-slash-btn"
                @click="handleContato"
            >
                <span class="ed-home-slash-prefix" aria-hidden="true">/</span>
                <span class="ed-home-slash-label">Contato</span>
            </button>
        </header>

        <article class="ed-case-main">
            <!-- Abertura Editorial -->
            <header class="flex flex-col gap-4 max-w-3xl">
                <div class="flex flex-wrap items-center gap-2">
                    <span class="ed-case-tag ed-home-mono">
                        SP ESCOLA DE DANÇA
                    </span>
                    <span class="ed-case-tag ed-case-tag--sage ed-home-mono">
                        ESTEIRA DEDICADA · CASA/0
                    </span>
                </div>

                <h1 class="ed-home-serif text-4xl sm:text-5xl lg:text-[56px] leading-[1.04]">
                    Quando o software acompanha a escola — e não o contrário.
                </h1>

                <p
                    class="text-base sm:text-lg leading-relaxed"
                    style="color: var(--ec-ink-soft)"
                >
                    Como a SP Escola de Dança migrou de três anos de operação na
                    Microsoft para uma esteira viva no EduClick, com regras
                    próprias que vão da gestão de bolsas ao relatório de
                    camisetas da secretaria.
                </p>
            </header>

            <hr class="ed-dashed-rule" />

            <!-- Bloco 1 e 2 em duas colunas editoriais -->
            <div class="grid grid-cols-1 lg:grid-cols-2 gap-8">
                <section class="ed-case-block">
                    <span class="ed-case-kicker ed-home-mono">
                        01 / A VIRADA SEM EMPURRAR SOLUÇÃO
                    </span>
                    <h2 class="ed-home-serif text-2xl sm:text-3xl leading-snug">
                        Três anos na Microsoft antes de migrar para o EduClick
                    </h2>
                    <p
                        class="text-sm sm:text-base leading-relaxed"
                        style="color: var(--ec-ink-soft)"
                    >
                        A SP Escola de Dança já trabalhava conosco havia três
                        anos: juntos, pleiteamos o ambiente educacional da
                        Microsoft e construímos aplicações sob medida para cada
                        setor da escola. Só que, com o tempo, o ecossistema
                        fechado mostrou seus limites — inclusive exigindo que
                        cada estudante mantivesse uma conta Microsoft para
                        interagir com a instituição.
                    </p>
                    <p
                        class="text-sm sm:text-base leading-relaxed"
                        style="color: var(--ec-ink-soft)"
                    >
                        Foi a partir da escuta real das demandas comuns vividas
                        na coordenação da
                        <strong style="color: var(--ec-ink)">
                            Academia Internacional de Cinema (AIC)
                        </strong>
                        , na própria
                        <strong style="color: var(--ec-ink)">
                            SP Escola de Dança
                        </strong>
                        e em outros centros culturais que o EduClick nasceu. Só
                        quando ficou claro que ele resolveria melhor essa rotina
                        é que avaliamos juntos e migramos a operação — sem nunca
                        empurrar uma troca desnecessária.
                    </p>
                </section>

                <section class="ed-case-block ed-case-block--highlight">
                    <span class="ed-case-kicker ed-home-mono">
                        02 / RESPEITO POR QUEM FAZ A ROTINA ACONTECER
                    </span>
                    <h2 class="ed-home-serif text-2xl sm:text-3xl leading-snug">
                        O relatório de camisetas em cinco segundos
                    </h2>
                    <p
                        class="text-sm sm:text-base leading-relaxed"
                        style="color: var(--ec-ink-soft)"
                    >
                        A maioria dos sistemas educacionais é desenhada apenas
                        para o painel da diretoria e da coordenação. Na SP
                        Escola de Dança, olhamos com o mesmo respeito para cada
                        pessoa que mantém a operação funcionando no dia a dia.
                    </p>
                    <p
                        class="text-sm sm:text-base leading-relaxed"
                        style="color: var(--ec-ink-soft)"
                    >
                        A cada semestre, no embarque dos estudantes, a equipe da
                        secretaria precisava passar uma tarde inteira
                        organizando manualmente a entrega de uniformes. Hoje, o
                        EduClick gera em cinco segundos um
                        <strong style="color: var(--ec-ink)">
                            relatório em ordem alfabética por tamanho de
                            camiseta
                        </strong>
                        , pronto para formar a fila e distribuir o fardamento.
                        Pode parecer pequeno para quem olha de fora — mas
                        respeitar o tempo de quem faz a rotina acontecer todos
                        os dias é o que faz um sistema ser usado de verdade.
                    </p>
                </section>
            </div>

            <!-- Bloco 3: Cinco regras que nenhum ERP de prateleira aguenta -->
            <section class="flex flex-col gap-6">
                <div class="flex flex-col gap-2">
                    <span class="ed-case-kicker ed-home-mono">
                        03 / ESTEIRA DEDICADA
                    </span>
                    <h2 class="ed-home-serif text-3xl sm:text-4xl leading-tight">
                        Cinco regras que nenhum ERP de prateleira aguenta
                    </h2>
                </div>

                <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5">
                    <div
                        v-for="item in pillars"
                        :key="item.num"
                        class="ed-rule-card"
                    >
                        <div class="flex items-center justify-between gap-2">
                            <span
                                class="ed-rule-num ed-home-mono"
                                :style="{ backgroundColor: item.accent }"
                            >
                                {{ item.num }}
                            </span>
                        </div>
                        <h3 class="ed-home-serif text-xl leading-snug">
                            {{ item.title }}
                        </h3>
                        <p
                            class="text-sm leading-relaxed"
                            style="color: var(--ec-ink-soft)"
                        >
                            {{ item.text }}
                        </p>
                    </div>
                </div>
            </section>

            <!-- Fechamento -->
            <footer class="ed-case-closing">
                <p class="ed-home-serif text-2xl sm:text-3xl leading-snug max-w-2xl">
                    Não tentamos encaixar a SP Escola de Dança nos trilhos do
                    nosso sistema. O sistema muda no ritmo em que a escola muda.
                </p>
                <div class="flex flex-wrap items-center gap-3">
                    <button
                        type="button"
                        class="ed-home-slash-btn"
                        @click="handleContato"
                    >
                        <span class="ed-home-slash-prefix" aria-hidden="true">/</span>
                        <span class="ed-home-slash-label">
                            Conversar sobre a minha instituição
                        </span>
                    </button>
                    <button
                        type="button"
                        class="ed-home-slash-btn"
                        @click="handleBack"
                    >
                        <span class="ed-home-slash-prefix" aria-hidden="true">←</span>
                        <span class="ed-home-slash-label">
                            Voltar para Sob medida
                        </span>
                    </button>
                </div>
            </footer>
        </article>
    </div>
</template>

<style scoped>
.ed-case-page {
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

.ed-case-main {
    width: 100%;
    max-width: 1240px;
    margin: 0 auto;
    padding: 36px 24px 72px;
    display: flex;
    flex-direction: column;
    gap: 36px;
}

@media (min-width: 1024px) {
    .ed-case-main {
        padding: 48px 36px 84px;
        gap: 44px;
    }
}

.ed-case-tag {
    padding: 4px 10px;
    font-size: 11px;
    border: 1px solid var(--ec-line);
    background-color: var(--ec-lilac);
    color: var(--ec-ink);
}

.ed-case-tag--sage {
    background-color: var(--ec-sage);
}

.ed-dashed-rule {
    border: none;
    border-top: 1px dashed var(--ec-line-soft);
    margin: 0;
}

.ed-case-kicker {
    font-size: 11px;
    letter-spacing: 0.06em;
    color: var(--ec-purple);
}

.ed-case-block {
    border: 1px solid var(--ec-line);
    background-color: var(--ec-card);
    padding: 28px;
    display: flex;
    flex-direction: column;
    gap: 14px;
}

.ed-case-block--highlight {
    background-color: var(--ec-surface);
    box-shadow: 5px 5px 0 rgba(27, 28, 26, 0.08);
}

.ed-rule-card {
    border: 1px solid var(--ec-line);
    background-color: var(--ec-card);
    padding: 22px;
    display: flex;
    flex-direction: column;
    gap: 12px;
}

.ed-rule-num {
    padding: 3px 9px;
    font-size: 11px;
    font-weight: 600;
    border: 1px solid var(--ec-line);
    color: var(--ec-ink);
}

.ed-case-closing {
    border: 1px solid var(--ec-line);
    border-left: 4px solid var(--ec-purple);
    background-color: var(--ec-card);
    padding: 28px;
    display: flex;
    flex-direction: column;
    gap: 20px;
}
</style>
