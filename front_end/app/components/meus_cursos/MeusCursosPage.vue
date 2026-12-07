<script setup lang="ts">
import { computed, unref } from "vue";
import type { useMeusCursos } from "~/composables/meus-cursos/useMeusCursos";

const props = defineProps<{
    ctx: ReturnType<typeof useMeusCursos>;
}>();

const pedidosList = computed<any[]>(() => unref(props.ctx.pedidos) || []);
const isLoading = computed<boolean>(() => Boolean(unref(props.ctx.loading)));

function formatarValor(centavos: number | null | undefined): string {
    const val = Number(centavos || 0);
    if (val === 0) return "Gratuito";
    return (val / 100).toLocaleString("pt-BR", {
        style: "currency",
        currency: "BRL",
    });
}
</script>

<template>
    <div class="flex flex-col gap-5 min-w-0">
        <!-- Barra superior com contador + CTA de primeira natureza sempre visível -->
        <div class="flex flex-wrap items-center justify-between gap-3 shrink-0">
            <span
                class="ed-label-sm uppercase tabular-nums"
                style="color: var(--ed-on-surface-variant)"
            >
                {{
                    isLoading
                        ? "Carregando..."
                        : `${pedidosList.length} curso(s) adquirido(s)`
                }}
            </span>

            <NuxtLink
                v-if="!isLoading && pedidosList.length > 0"
                to="/oferta"
                class="ed-btn-secondary inline-flex items-center gap-2 px-3.5 py-2 text-xs sm:text-sm shrink-0"
            >
                <Icon name="ph:compass-bold" class="w-4 h-4" />
                <span>Explorar Ofertas</span>
            </NuxtLink>
        </div>

        <!-- Estado de carregamento -->
        <div
            v-if="isLoading"
            class="py-16 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando cursos...
            </span>
        </div>

        <!-- Estado vazio -->
        <div v-else-if="pedidosList.length === 0" class="ed-empty-box">
            <Icon
                name="ph:graduation-cap-bold"
                class="w-10 h-10 mb-3"
                style="color: var(--ed-outline)"
            />
            <p class="text-base font-semibold" style="color: var(--ed-on-surface)">
                Nenhum curso adquirido
            </p>
            <p
                class="text-xs mt-1 max-w-md"
                style="color: var(--ed-on-surface-variant)"
            >
                Você ainda não possui cursos adquiridos nesta entidade. Explore
                os programas disponíveis para iniciar seus estudos.
            </p>
            <NuxtLink
                to="/oferta"
                class="ed-btn-primary inline-flex items-center gap-2 px-4 py-2.5 mt-5 text-xs sm:text-sm"
            >
                <Icon name="ph:compass-bold" class="w-4 h-4" />
                <span>Ver cursos disponíveis</span>
            </NuxtLink>
        </div>

        <!-- Grade de Cursos -->
        <div
            v-else
            class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4 min-w-0"
        >
            <button
                v-for="ped in pedidosList"
                :key="ped.id"
                type="button"
                class="ed-curso-card text-left"
                :class="{
                    'ed-curso-card--ativo': ped.status === 'concluido',
                }"
                @click="ctx.entrarNoCurso(ped)"
            >
                <span class="ed-curso-accent" aria-hidden="true" />

                <!-- Cabeçalho do cartão -->
                <div class="flex items-start justify-between gap-3 w-full">
                    <div class="flex items-start gap-3 min-w-0">
                        <div class="ed-curso-avatar shrink-0">
                            {{
                                (
                                    ped.programa_descricao ||
                                    ped.nome_curso ||
                                    "C"
                                )
                                    .charAt(0)
                                    .toUpperCase()
                            }}
                        </div>
                        <div class="min-w-0">
                            <h3
                                class="text-sm font-semibold leading-snug line-clamp-2"
                                style="color: var(--ed-on-surface)"
                            >
                                {{
                                    ped.programa_descricao ||
                                    ped.nome_curso ||
                                    "—"
                                }}
                            </h3>
                            <p
                                v-if="ped.nome_curto"
                                class="ed-label-sm uppercase mt-0.5 truncate"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{ ped.nome_curto }}
                            </p>
                        </div>
                    </div>

                    <EdStatusPill
                        :label="ped.status === 'concluido' ? 'Ativo' : 'Pendente'"
                        :variant="
                            ped.status === 'concluido' ? 'success' : 'warning'
                        "
                    />
                </div>

                <!-- Metadados de pagamento e data -->
                <div class="ed-curso-meta">
                    <span class="text-xs font-medium tabular-nums">
                        {{
                            Number(ped.valor_pago_centavos || 0) > 0
                                ? `Pago: ${formatarValor(ped.valor_pago_centavos)}`
                                : "Acesso gratuito"
                        }}
                    </span>
                    <span
                        class="text-xs tabular-nums"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Adquirido em {{ ctx.formatarData(ped.criado_em) }}
                    </span>
                </div>

                <!-- Rodapé de ação -->
                <div class="ed-curso-footer">
                    <span
                        v-if="ped.status === 'concluido'"
                        class="ed-curso-open ed-label-sm uppercase"
                    >
                        <span>Abrir</span>
                        <Icon
                            name="ph:arrow-right-bold"
                            class="w-3.5 h-3.5 transition-transform ed-curso-arrow"
                        />
                    </span>
                    <span
                        v-else
                        class="ed-label-sm uppercase"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        Aguardando liberação
                    </span>
                </div>
            </button>
        </div>
    </div>
</template>

<style scoped>
.ed-empty-box {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 56px 24px;
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    text-align: center;
}

.ed-curso-card {
    position: relative;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
    gap: 14px;
    padding: 18px 18px 14px 22px;
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
    cursor: pointer;
    overflow: hidden;
    transition:
        border-color 140ms ease-out,
        background-color 140ms ease-out;
}

.ed-curso-card:hover {
    border-color: var(--ed-secondary);
    background-color: var(--ed-surface-low);
}

.ed-curso-card:focus-visible {
    outline: 2px solid var(--ed-secondary);
    outline-offset: 2px;
}

.ed-curso-accent {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-outline-variant);
    transition: background-color 140ms ease-out;
}

.ed-curso-card--ativo .ed-curso-accent {
    background-color: var(--ed-success);
}

.ed-curso-card:hover .ed-curso-accent {
    background-color: var(--ed-secondary);
}

.ed-curso-avatar {
    width: 36px;
    height: 36px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-secondary);
    display: flex;
    align-items: center;
    justify-content: center;
    font-family: var(--ed-font-display);
    font-size: 16px;
    font-weight: 700;
}

.ed-curso-meta {
    display: flex;
    flex-direction: column;
    gap: 4px;
    padding-top: 10px;
    border-top: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface);
}

.ed-curso-footer {
    display: flex;
    align-items: center;
    justify-content: flex-end;
    padding-top: 8px;
    border-top: 1px solid var(--ed-outline-variant);
}

.ed-curso-open {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    color: var(--ed-secondary);
}

.ed-curso-card:hover .ed-curso-arrow {
    transform: translateX(2px);
}
</style>
