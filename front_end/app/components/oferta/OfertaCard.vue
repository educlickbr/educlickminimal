<script setup lang="ts">
import type { CatalogCta, CatalogOferta, CatalogPrograma } from "~/composables/useCatalogoPublico";

const props = defineProps<{
    program: CatalogPrograma;
    ofertas: CatalogOferta[];
    inscrito: boolean;
    ctas: CatalogCta[];
}>();

const BRAZIL_TIME_ZONE = "America/Sao_Paulo";

function formatDate(dateStr: string | null): string {
    if (!dateStr) return "-";
    try {
        return new Intl.DateTimeFormat("pt-BR", { timeZone: BRAZIL_TIME_ZONE }).format(new Date(dateStr));
    } catch {
        return dateStr;
    }
}

function formatValor(centavos: number): string {
    if (centavos <= 0) return "Grátis";
    return `R$ ${(centavos / 100).toFixed(2).replace(".", ",")}`;
}

const firstOffer = computed(() => props.ofertas[0]);
</script>

<template>
    <article class="group relative bg-div-15 border border-divider rounded-xl overflow-hidden hover:border-primary/30 transition-all hover:translate-y-[-4px] shadow-xl hover:shadow-primary/5 flex flex-col">
        <div class="h-1 bg-primary opacity-30 group-hover:opacity-100 transition-opacity" />

        <div class="p-8 flex-1 flex flex-col">
            <div class="flex items-center justify-between mb-6 gap-3">
                <span class="px-3 py-1 rounded-lg bg-primary/10 border border-primary/20 text-[9px] font-black text-primary uppercase tracking-widest">
                    {{ program.nome_area || "Educação" }}
                </span>
                <div class="flex items-center gap-2 shrink-0">
                    <span v-if="props.ofertas.length > 1" class="px-3 py-1 rounded-lg bg-primary/10 border border-primary/20 text-[10px] font-black uppercase tracking-widest text-primary">
                        {{ props.ofertas.length }} opções
                    </span>
                    <span v-else-if="firstOffer" class="px-3 py-1 rounded-lg text-[10px] font-black uppercase tracking-widest bg-green-500/10 border border-green-500/20 text-green-400">
                        {{ formatValor(firstOffer.valor_centavos) }}
                    </span>
                    <div class="flex items-center gap-1.5 text-secondary/60">
                        <Icon name="ph:clock-bold" class="w-3.5 h-3.5" />
                        <span class="text-[10px] font-bold">{{ program.carga_horaria_total_horas ?? 0 }}h</span>
                    </div>
                </div>
            </div>

            <h2 class="text-xl font-black mb-3 leading-tight group-hover:text-primary transition-colors">
                {{ program.nome_display }}
            </h2>
            <p v-if="program.nome_processo" class="text-[10px] font-black text-primary/80 uppercase tracking-widest mb-3">
                {{ program.nome_processo }}
            </p>
            <p class="text-xs text-secondary leading-relaxed line-clamp-2 mb-6 opacity-70">
                {{ program.descricao || "Conheça os detalhes deste programa acadêmico e inscreva-se agora." }}
            </p>

            <div class="grid grid-cols-2 gap-4 mb-8">
                <div class="flex flex-col gap-1">
                    <span class="text-[9px] font-black text-secondary/40 uppercase tracking-widest">Início das Aulas</span>
                    <span class="text-xs font-bold text-text">{{ formatDate(program.data_inicio_aula) }}</span>
                </div>
                <div class="flex flex-col gap-1">
                    <span class="text-[9px] font-black text-secondary/40 uppercase tracking-widest">Inscrições Até</span>
                    <span class="text-xs font-bold text-orange-400">{{ formatDate(program.processo_seletivo_fim) }}</span>
                </div>
            </div>

            <div class="mt-auto p-4 rounded-xl bg-div-30 border border-divider flex items-center gap-3">
                <div class="w-8 h-8 rounded-lg bg-green-500/10 text-green-500 flex items-center justify-center shrink-0">
                    <Icon name="ph:user-plus-bold" class="w-4 h-4" />
                </div>
                <div class="flex flex-col">
                    <span class="text-[8px] font-black text-secondary/40 uppercase tracking-widest">Matrículas</span>
                    <span class="text-[10px] font-bold text-green-500/80">A partir de {{ formatDate(program.matricula_inicio) }}</span>
                </div>
            </div>
        </div>

        <div class="p-6 bg-div-15 border-t border-divider space-y-2">
            <div v-if="props.ofertas.length > 1" class="text-[9px] font-black uppercase tracking-widest text-secondary/50 mb-2">
                Escolha uma oferta
            </div>
            <template v-if="!inscrito">
                <NuxtLink
                    v-for="cta in ctas"
                    :key="cta.key"
                    :to="cta.href"
                    class="w-full py-3 rounded-xl bg-primary text-white text-xs font-black uppercase tracking-widest hover:bg-primary-dark transition-all shadow-lg shadow-primary/20 block text-center"
                >
                    {{ cta.label }}<span v-if="props.ofertas.length > 1 && cta.key.startsWith('oferta:')"> · {{ formatValor(props.ofertas.find((offer) => `oferta:${offer.id}` === cta.key)?.valor_centavos ?? 0) }}</span>
                </NuxtLink>
            </template>
            <div v-else class="w-full py-3 rounded-xl bg-amber-500/10 border border-amber-500/20 text-amber-400 text-xs font-black uppercase tracking-widest flex items-center justify-center gap-2 cursor-default">
                <Icon name="ph:seal-check-bold" class="w-4 h-4" />
                Já Inscrito
            </div>
        </div>
    </article>
</template>
