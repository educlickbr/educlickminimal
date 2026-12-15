<script setup lang="ts">
function scrollToContact() {
    const el = document.getElementById("contato");
    if (!el) return;
    el.scrollIntoView({ behavior: "smooth" });
    setTimeout(() => {
        document.getElementById("personName")?.focus();
    }, 450);
}
</script>

<template>
    <section
        id="diferencial"
        class="relative px-4 sm:px-8 py-16 sm:py-24 border-b overflow-hidden"
        style="border-color: var(--ed-outline-variant)"
    >
        <div class="max-w-5xl mx-auto">
            <div class="ed-manifesto-card p-8 sm:p-12 lg:p-14 text-center">
                <div class="ed-manifesto-bar" aria-hidden="true" />

                <span
                    class="ed-label-sm uppercase inline-block mb-4"
                    style="color: var(--ed-secondary)"
                >
                    04 / SUSTENTADO PELA CASA/0
                </span>

                <h2
                    class="ed-font-headline text-2xl sm:text-4xl lg:text-5xl leading-[1.08] mb-6"
                    style="color: var(--ed-on-surface)"
                >
                    O núcleo pronto no dia 1.
                    <span style="color: var(--ed-secondary)">
                        O específico moldado ao seu fluxo.
                    </span>
                </h2>

                <p
                    class="text-sm sm:text-base lg:text-lg leading-relaxed max-w-3xl mx-auto mb-8"
                    style="color: var(--ed-on-surface-variant)"
                >
                    O EduClick não é uma caixa-preta abandonada depois da venda.
                    Ele é mantido e evoluído pela engenharia de processos da
                    <strong
                        class="font-semibold"
                        style="color: var(--ed-on-surface)"
                    >
                        casa/0
                    </strong>
                    — nascida dentro da coordenação de uma escola livre. Você
                    começa com toda a base funcionando imediatamente e conta com
                    evolução contínua para adaptar regras, relatórios e fluxos
                    conforme a sua escola ou centro cultural cresce e muda.
                </p>

                <div class="flex flex-col items-center gap-4">
                    <button
                        type="button"
                        class="ed-btn-primary inline-flex items-center gap-2 px-7 py-3.5 text-xs sm:text-sm uppercase ed-label-md"
                        @click="scrollToContact"
                    >
                        <span>
                            Agendar uma conversa sobre a minha instituição
                        </span>
                        <Icon name="ph:arrow-down-bold" class="w-4 h-4" />
                    </button>

                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-outline)"
                    >
                        Sem licença por aluno · Sem contrato engessado ·
                        Evolução contínua
                    </span>
                </div>
            </div>
        </div>
    </section>
</template>

<style scoped>
.ed-manifesto-card {
    position: relative;
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    overflow: hidden;
}

.ed-manifesto-bar {
    position: absolute;
    top: 0;
    left: 0;
    right: 0;
    height: 4px;
    background-color: var(--ed-secondary);
}
</style>
