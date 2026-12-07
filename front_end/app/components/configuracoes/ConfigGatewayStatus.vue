<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
    conectado: boolean;
    conectando: boolean;
    ambiente: string;
    contaId: string | null;
}>();

defineEmits<{
    conectar: [];
    reconectar: [];
}>();

const isSandbox = computed(() => props.ambiente === "testes");
</script>

<template>
    <article class="ed-gateway-card">
        <!-- Barra superior de status -->
        <div
            class="ed-status-bar"
            :style="{
                backgroundColor: conectado
                    ? 'var(--ed-success)'
                    : 'var(--ed-warning)',
            }"
            aria-hidden="true"
        />

        <div class="p-6 sm:p-8 flex flex-col gap-6">
            <!-- Cabeçalho -->
            <header class="flex flex-wrap items-start justify-between gap-4">
                <div class="flex items-center gap-4 min-w-0">
                    <div
                        class="ed-gateway-icon"
                        :style="
                            conectado
                                ? {
                                      backgroundColor:
                                          'var(--ed-success-container)',
                                      color: 'var(--ed-on-success-container)',
                                  }
                                : {
                                      backgroundColor:
                                          'var(--ed-warning-container)',
                                      color: 'var(--ed-on-warning-container)',
                                  }
                        "
                    >
                        <Icon
                            v-if="conectado"
                            name="ph:check-circle-bold"
                            class="w-5 h-5"
                        />
                        <Icon
                            v-else
                            name="ph:warning-circle-bold"
                            class="w-5 h-5"
                        />
                    </div>

                    <div class="flex flex-col gap-0.5 min-w-0">
                        <span
                            class="ed-label-sm uppercase"
                            style="color: var(--ed-secondary)"
                        >
                            GATEWAY DE PAGAMENTO
                        </span>
                        <h2
                            class="ed-font-headline text-xl"
                            style="color: var(--ed-on-surface)"
                        >
                            Stripe
                        </h2>
                    </div>
                </div>

                <EdStatusPill
                    :label="conectado ? 'Conectado' : 'Não conectado'"
                    :variant="conectado ? 'success' : 'warning'"
                />
            </header>

            <!-- Detalhes da conta conectada ou instrução inicial -->
            <div v-if="conectado" class="flex flex-col gap-2.5">
                <div class="ed-info-row">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        CONTA
                    </span>
                    <span
                        class="ed-label-md tabular-nums break-all"
                        style="color: var(--ed-on-surface)"
                    >
                        {{ contaId || "—" }}
                    </span>
                </div>

                <div class="ed-info-row">
                    <span
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        AMBIENTE
                    </span>
                    <span
                        class="ed-label-sm uppercase inline-flex items-center gap-1.5"
                        :style="{
                            color: isSandbox
                                ? 'var(--ed-warning)'
                                : 'var(--ed-success)',
                        }"
                    >
                        <span
                            class="ed-env-dot"
                            :style="{
                                backgroundColor: isSandbox
                                    ? 'var(--ed-warning)'
                                    : 'var(--ed-success)',
                            }"
                            aria-hidden="true"
                        />
                        {{ ambiente }}
                    </span>
                </div>
            </div>

            <div v-else class="ed-info-row ed-info-row--stacked">
                <span
                    class="ed-label-sm uppercase"
                    style="color: var(--ed-secondary)"
                >
                    INTEGRAÇÃO OAUTH CONNECT
                </span>
                <p
                    class="text-sm leading-relaxed"
                    style="color: var(--ed-on-surface-variant)"
                >
                    Conecte sua conta Stripe para receber pagamentos das
                    matrículas e vendas realizadas na plataforma.
                </p>
            </div>

            <!-- Ação primária / secundária (sempre no workspace principal) -->
            <div
                class="pt-2 border-t"
                style="border-color: var(--ed-outline-variant)"
            >
                <button
                    v-if="!conectado"
                    type="button"
                    :disabled="conectando"
                    class="ed-btn-primary w-full py-3 px-5 inline-flex items-center justify-center gap-2"
                    @click="$emit('conectar')"
                >
                    <span
                        v-if="conectando"
                        class="ed-btn-spinner"
                        aria-hidden="true"
                    />
                    <Icon
                        v-else
                        name="ph:plugs-connected-bold"
                        class="w-4 h-4 shrink-0"
                    />
                    <span>{{
                        conectando ? "Conectando..." : "Conectar Stripe"
                    }}</span>
                </button>

                <button
                    v-else
                    type="button"
                    :disabled="conectando"
                    class="ed-btn-secondary w-full py-3 px-5 inline-flex items-center justify-center gap-2"
                    @click="$emit('reconectar')"
                >
                    <span
                        v-if="conectando"
                        class="ed-btn-spinner ed-btn-spinner--secondary"
                        aria-hidden="true"
                    />
                    <Icon
                        v-else
                        name="ph:arrows-clockwise-bold"
                        class="w-4 h-4 shrink-0"
                    />
                    <span>{{
                        conectando ? "Reconectando..." : "Reconectar"
                    }}</span>
                </button>
            </div>
        </div>
    </article>
</template>

<style scoped>
.ed-gateway-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-border-strong);
    border-radius: 4px;
    overflow: hidden;
}

.ed-status-bar {
    height: 4px;
    width: 100%;
}

.ed-gateway-icon {
    width: 44px;
    height: 44px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}

.ed-info-row {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    justify-content: space-between;
    gap: 10px 16px;
    padding: 12px 14px;
    border-radius: 4px;
    background-color: var(--ed-surface-low);
    border: 1px solid var(--ed-outline-variant);
}

.ed-info-row--stacked {
    flex-direction: column;
    align-items: flex-start;
    gap: 6px;
}

.ed-env-dot {
    width: 6px;
    height: 6px;
    border-radius: 9999px;
    flex-shrink: 0;
}

.ed-btn-spinner {
    width: 16px;
    height: 16px;
    border-radius: 9999px;
    border: 2px solid color-mix(in srgb, var(--ed-on-primary) 30%, transparent);
    border-top-color: var(--ed-on-primary);
    animation: edBtnSpin 0.75s linear infinite;
    flex-shrink: 0;
}

.ed-btn-spinner--secondary {
    border: 2px solid var(--ed-outline-variant);
    border-top-color: var(--ed-secondary);
}

@keyframes edBtnSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
