<script setup lang="ts">
/**
 * LandingDuvidas.vue - Seção de Dúvidas Frequentes (FAQ Accordion) da ENSI (.ed-shell)
 */
const openIndex = ref<number | null>(null);

const toggleAccordion = (index: number) => {
    openIndex.value = openIndex.value === index ? null : index;
};

const duvidas = [
    {
        pergunta: "É possível fazer aulas isoladas dos cursos de aprimoramento, formação e capacitação?",
        resposta: "Se for a primeira vez que participa NÃO é possível fazer aulas isoladas dentro dos cursos de capacitação, formação e aprimoramento, pois os conteúdos são interligados e obedecem a uma sequência ordenada e progressiva. Queremos que você tenha a melhor formação e para isso nossa equipe acompanha de perto a evolução de cada aluno.",
    },
    {
        pergunta: "Sou aluno ENSI, posso refazer aulas isoladas do curso que conclui?",
        resposta: "SIM. Se você já fez o curso na ENSI, você pode repetir a(s) aula(s) que desejar de forma isolada. Desta maneira, você estará reforçando o aprendizado.",
    },
    {
        pergunta: "O que acontece se eu faltar em alguma aula do curso?",
        resposta: "Todo aluno que não comparece a uma ou mais aulas de forma justificada é convidado a realizar reposição em outra turma. A ENSI quer que todos os alunos tenham a mesma experiência e qualidade na sua formação.",
    },
    {
        pergunta: "Os cursos on-line ficam gravados?",
        resposta: "Alguns sim, outros não. Na modalidade on-line, os cursos podem ter atividades síncronas e/ou assíncronas, interativas ou não, a depender dos objetivos e programa. Ao se inscrever verifique em qual modelo o curso pretendido se encaixa.",
    },
    {
        pergunta: "Quais são as formas de pagamento?",
        resposta: "Os pagamentos podem ser realizados por cartão de crédito, PIX, boleto bancário ou transferência bancária.",
    },
    {
        pergunta: "Alunos ENSI tem desconto em outros cursos?",
        resposta: "SIM. É considerado aluno ENSI com direito a desconto, aquele que está matriculado em curso de longa duração ou que já realizou um total de 120 h/a em cursos diversos.",
    },
];
</script>

<template>
    <section id="duvidas" class="ensi-section">
        <div class="max-w-7xl mx-auto px-4 sm:px-8 py-16 sm:py-24 grid grid-cols-1 lg:grid-cols-12 gap-10 lg:gap-12 items-start">
            <!-- Coluna da Esquerda -->
            <div class="lg:col-span-5 space-y-4">
                <span class="ensi-badge ed-label-sm uppercase inline-block px-3 py-1">
                    Dúvidas frequentes
                </span>
                <h2 class="ed-font-headline text-3xl sm:text-4xl tracking-tight leading-tight ensi-title">
                    Esclarecimentos para as dúvidas mais comuns.
                </h2>
                <p class="text-base leading-relaxed ensi-body">
                    Veja se as respostas ao lado já atendem você ou entre em contato com nossa equipe pelos canais oficiais.
                </p>
            </div>

            <!-- Coluna da Direita: Acordeão -->
            <div class="lg:col-span-7 ensi-faq-list">
                <div
                    v-for="(item, idx) in duvidas"
                    :key="idx"
                    class="ensi-faq-item"
                >
                    <button
                        type="button"
                        @click="toggleAccordion(idx)"
                        :aria-expanded="openIndex === idx"
                        class="ensi-faq-trigger w-full py-5 text-left flex items-center justify-between gap-4 ed-focus-ring"
                    >
                        <span class="text-base font-semibold leading-snug pr-2">
                            {{ item.pergunta }}
                        </span>
                        <span
                            class="ensi-faq-caret w-7 h-7 flex items-center justify-center shrink-0 transition-transform duration-200"
                            :class="{ 'ensi-faq-caret--open': openIndex === idx }"
                        >
                            <Icon name="ph:caret-right-bold" class="w-4 h-4" />
                        </span>
                    </button>

                    <Transition
                        enter-active-class="transition-all duration-200 ease-out overflow-hidden"
                        enter-from-class="max-h-0 opacity-0"
                        enter-to-class="max-h-96 opacity-100"
                        leave-active-class="transition-all duration-150 ease-in overflow-hidden"
                        leave-from-class="max-h-96 opacity-100"
                        leave-to-class="max-h-0 opacity-0"
                    >
                        <div v-show="openIndex === idx" class="pb-5">
                            <div class="ensi-faq-answer p-4 sm:p-5 text-sm sm:text-base leading-relaxed">
                                {{ item.resposta }}
                            </div>
                        </div>
                    </Transition>
                </div>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ensi-section {
    background-color: var(--ed-surface);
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

.ensi-faq-list {
    border-top: 1px solid var(--ed-outline-variant);
}

.ensi-faq-item {
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ensi-faq-trigger {
    background: transparent;
    border: none;
    color: var(--ed-on-surface);
    cursor: pointer;
    transition: color 140ms ease-out;
}

.ensi-faq-trigger:hover {
    color: var(--ed-secondary);
}

.ensi-faq-caret {
    border-radius: 4px;
    color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
}

.ensi-faq-caret--open {
    transform: rotate(90deg);
}

.ensi-faq-answer {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    color: var(--ed-on-surface-variant);
}
</style>
