<script setup lang="ts">
import { computed, onMounted, ref } from "vue";
import type { CatalogPrograma } from "~/composables/useCatalogoPublico";
import { useAppStore } from "~~/stores/app";

definePageMeta({ layout: false });

const supabaseUser = useSupabaseUser();
const appStore = useAppStore();
const user = computed(() => supabaseUser.value || appStore.user);
const activeArea = ref<string | null>(null);
const idEntidade = ref<string>();
const { aplicarTemaDaEntidadePublica, entidadePublica, isDark } = useTemaEntidade();
const {
    loading,
    error: catalogError,
    partialErrors,
    programas,
    areas,
    inscritos,
    getOfertasDoPrograma,
    getProgramCtas,
} = useCatalogoPublico(idEntidade, user);

const filteredProgramas = computed<CatalogPrograma[]>(() => {
    if (!activeArea.value) return programas.value;
    return programas.value.filter((programa) => programa.id_area === activeArea.value);
});

const logoUrl = computed(() => {
    const branding = entidadePublica.value?.branding;
    if (!branding?.logo_aberto) return "/educlick_logo.png";
    return isDark.value
        ? branding.logo_fechado || branding.logo_aberto
        : branding.logo_aberto;
});

const nomeEntidade = computed(() => entidadePublica.value?.nome || "EduClick");

onMounted(async () => {
    if (!appStore.initialized || !appStore.user) await appStore.initSession();

    // A entidade é sempre resolvida pelo host. A query id_entidade não é
    // encaminhada pelo fluxo da página e não pode trocar o tenant.
    const tema = await aplicarTemaDaEntidadePublica();
    idEntidade.value = tema.entidade?.id || entidadePublica.value?.id;
});
</script>

<template>
    <div class="min-h-screen bg-background text-text font-sans overflow-x-hidden">
        <OfertaHeader
            :logo-url="logoUrl"
            :nome-entidade="nomeEntidade"
            :authenticated="Boolean(user?.id)"
        />

        <OfertaHero :area-count="areas.length" :nome-entidade="nomeEntidade" />

        <main class="max-w-7xl mx-auto px-6 pb-20" aria-live="polite">
            <OfertaEstado
                v-if="loading"
                state="loading"
            />
            <OfertaEstado
                v-else-if="catalogError"
                state="error"
                :message="catalogError"
            />
            <template v-else>
                <div
                    v-if="partialErrors.length"
                    class="mb-6 rounded-xl border border-amber-500/20 bg-amber-500/10 px-4 py-3 text-xs font-bold text-amber-300"
                    data-testid="catalog-partial-error"
                    role="status"
                >
                    <p class="mb-1 uppercase tracking-widest">Catálogo parcialmente disponível</p>
                    <ul class="list-disc pl-5 space-y-1 font-normal">
                        <li v-for="item in partialErrors" :key="item.resource">{{ item.message }}</li>
                    </ul>
                </div>

                <OfertaFiltros
                    :areas="areas"
                    :active-area="activeArea"
                    :program-count="filteredProgramas.length"
                    @select="activeArea = $event"
                />

                <OfertaEstado
                    v-if="filteredProgramas.length === 0"
                    state="empty"
                />
                <div v-else class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8">
                    <OfertaCard
                        v-for="programa in filteredProgramas"
                        :key="programa.id_processo_seletivo || programa.id"
                        :program="programa"
                        :ofertas="getOfertasDoPrograma(programa.id)"
                        :inscrito="Boolean(programa.id_processo_seletivo && inscritos[programa.id_processo_seletivo])"
                        :ctas="getProgramCtas(programa)"
                    />
                </div>
            </template>
        </main>

        <OfertaFooter :logo-url="logoUrl" :nome-entidade="nomeEntidade" />
    </div>
</template>
