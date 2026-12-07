<script setup lang="ts">
import { computed, onMounted } from "vue";
import { useRoute } from "vue-router";
import { useConfigGateway } from "~/composables/configuracao-gateway/useConfigGateway";
import { useToast } from "~/composables/useToast";
import ConfigGatewayStatus from "~/components/configuracoes/ConfigGatewayStatus.vue";
import PagamentoDashboardSidebar from "~/components/configuracoes/PagamentoDashboardSidebar.vue";

definePageMeta({ layout: false });

const route = useRoute();
const toast = useToast();
const conectadoAgora = computed(() => route.query.stripe === "connected");

const {
    isLoading,
    conectando,
    stripeConectado,
    ambiente,
    contaId,
    fetchConfig,
    conectarStripe,
} = useConfigGateway({ toast });

onMounted(() => {
    fetchConfig();
});
</script>

<template>
    <NuxtLayout name="base-02">
        <template #default>
            <!-- Banner de sucesso ao retornar do Stripe Connect -->
            <div
                v-if="conectadoAgora"
                role="status"
                class="ed-success-banner max-w-xl w-full shrink-0"
            >
                <Icon name="ph:check-circle-bold" class="w-4 h-4 shrink-0" />
                <span class="ed-label-md">
                    Conta Stripe conectada com sucesso!
                </span>
            </div>

            <div
                v-if="isLoading"
                class="flex-1 py-16 flex flex-col items-center justify-center gap-3"
            >
                <div class="ed-spinner" />
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Carregando configurações do gateway...
                </span>
            </div>

            <div
                v-else
                class="flex-1 min-h-0 lg:overflow-y-auto ed-scrollbar"
            >
                <div class="max-w-xl w-full flex flex-col gap-5 pb-2">
                    <header class="flex flex-col gap-1.5">
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-secondary)"
                        >
                            CONFIGURAÇÕES • COMERCIAL
                        </span>
                        <h1
                            class="ed-font-headline text-2xl"
                            style="color: var(--ed-on-surface)"
                        >
                            Gateway de Pagamento
                        </h1>
                        <p
                            class="text-sm leading-relaxed"
                            style="color: var(--ed-on-surface-variant)"
                        >
                            Configure o gateway de pagamento para receber
                            pagamentos de matrículas e vendas. Atualmente apenas
                            Stripe é suportado.
                        </p>
                    </header>

                    <ConfigGatewayStatus
                        :conectado="stripeConectado"
                        :conectando="conectando"
                        :ambiente="ambiente"
                        :conta-id="contaId"
                        @conectar="conectarStripe"
                        @reconectar="conectarStripe"
                    />
                </div>
            </div>
        </template>

        <template #sidebar>
            <PagamentoDashboardSidebar
                :conectado="stripeConectado"
                :ambiente="ambiente"
                :conta-id="contaId"
                :is-loading="isLoading"
            />
        </template>
    </NuxtLayout>
</template>

<style scoped>
.ed-success-banner {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 12px 16px;
    border-radius: 4px;
    background-color: var(--ed-success-container);
    border: 1px solid var(--ed-success);
    color: var(--ed-success);
}
</style>
