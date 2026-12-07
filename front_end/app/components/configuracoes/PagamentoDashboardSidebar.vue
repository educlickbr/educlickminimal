<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
    conectado: boolean;
    ambiente: string;
    contaId: string | null;
    isLoading: boolean;
}>();

const isSandbox = computed(() => props.ambiente === "testes");

const ambienteLabel = computed(() =>
    isSandbox.value ? "Sandbox" : "Produção",
);

const ambienteDescricao = computed(() => {
    if (!props.conectado) {
        return "Definido pela chave Stripe no momento do vínculo.";
    }
    return isSandbox.value
        ? "Modo de testes ativo (sem cobranças reais)."
        : "Ambiente de produção pronto para cobranças.";
});

const guideSteps = [
    {
        code: "01 / ONBOARDING OAUTH",
        text: "A instituição autoriza o vínculo via Stripe Connect OAuth com token de estado único e retorno automático ao painel.",
    },
    {
        code: "02 / SPLIT DE MATRÍCULAS E OFERTAS",
        text: "As sessões de checkout para ofertas e matrículas pagas são criadas diretamente na conta Stripe conectada da instituição.",
    },
    {
        code: "03 / WEBHOOKS DE CONFIRMAÇÃO",
        text: "Webhooks assinados (checkout.session.completed e async_payment_succeeded) confirmam pedidos e liberam matrículas.",
    },
];
</script>

<template>
    <!-- Bloco 1: Resumo da Conta & Ambiente (somente segunda natureza) -->
    <section
        aria-label="Resumo do gateway de pagamento"
        class="ed-aside-box p-5 sm:p-6 flex flex-col gap-4"
    >
        <div
            class="flex flex-wrap items-center justify-between gap-2 pb-2 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">
                PAINEL • GATEWAY
            </span>
            <span class="ed-count-pill ed-label-sm uppercase">
                STRIPE CONNECT
            </span>
        </div>

        <template v-if="isLoading">
            <div class="ed-summary-stack">
                <div class="ed-summary-cell flex flex-col gap-2">
                    <div class="ed-skeleton h-3 w-24" />
                    <div class="ed-skeleton h-5 w-20" />
                </div>
                <div class="ed-summary-cell flex flex-col gap-2">
                    <div class="ed-skeleton h-3 w-20" />
                    <div class="ed-skeleton h-5 w-24" />
                </div>
            </div>
        </template>

        <div v-else class="ed-summary-stack">
            <div class="ed-summary-cell">
                <div class="flex items-center justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        STATUS DA CONTA
                    </span>
                    <EdStatusPill
                        :label="conectado ? 'Ativa' : 'Pendente'"
                        :variant="conectado ? 'success' : 'warning'"
                    />
                </div>
                <span
                    v-if="conectado && contaId"
                    class="ed-label-sm tabular-nums truncate mt-1"
                    style="color: var(--ed-on-surface)"
                    :title="contaId"
                >
                    {{ contaId }}
                </span>
                <span
                    v-else
                    class="text-xs leading-relaxed mt-1"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Aguardando autorização OAuth no painel principal.
                </span>
            </div>

            <div class="ed-summary-cell">
                <div class="flex items-center justify-between gap-2">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        AMBIENTE
                    </span>
                    <EdStatusPill
                        :label="ambienteLabel"
                        :variant="isSandbox ? 'warning' : 'success'"
                    />
                </div>
                <span
                    class="text-xs leading-relaxed mt-1"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ ambienteDescricao }}
                </span>
            </div>
        </div>
    </section>

    <!-- Bloco 2: Guia Editorial — Como funciona o Stripe Connect -->
    <section
        aria-label="Como funciona o Stripe Connect"
        class="ed-aside-box p-5 sm:p-6 flex flex-col gap-4"
    >
        <div
            class="flex flex-col gap-1 pb-2.5 border-b"
            style="border-color: var(--ed-outline-variant)"
        >
            <span class="ed-label-sm uppercase" style="color: var(--ed-secondary)">
                GUIA EDITORIAL
            </span>
            <h3
                class="ed-font-headline text-base"
                style="color: var(--ed-on-surface)"
            >
                Como funciona o Stripe Connect
            </h3>
        </div>

        <ol class="flex flex-col gap-2.5">
            <li
                v-for="step in guideSteps"
                :key="step.code"
                class="ed-guide-step"
            >
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-secondary)"
                >
                    {{ step.code }}
                </span>
                <p
                    class="text-xs leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    {{ step.text }}
                </p>
            </li>
        </ol>
    </section>
</template>

<style scoped>
.ed-aside-box {
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

.ed-count-pill {
    padding: 3px 8px;
    border-radius: 2px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface);
}

.ed-summary-stack {
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    overflow: hidden;
}

.ed-summary-cell {
    padding: 12px 14px;
    display: flex;
    flex-direction: column;
    gap: 2px;
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ed-summary-cell:last-child {
    border-bottom: none;
}

.ed-guide-step {
    padding: 10px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    display: flex;
    flex-direction: column;
    gap: 4px;
}
</style>
