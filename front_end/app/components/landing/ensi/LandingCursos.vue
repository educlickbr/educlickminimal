<script setup lang="ts">
/**
 * LandingCursos.vue - Vitrine Dinâmica de Cursos & Ofertas da ENSI (.ed-shell)
 *
 * Busca dinamicamente os programas, áreas e ofertas do BFF público (/api/public/*),
 * com filtro por área, suporte a paginação/setas (máx. 4 cursos por visualização)
 * e redirecionamento de "Saiba mais" para /oferta.
 */
const loading = ref(true);
const programas = ref<any[]>([]);
const areas = ref<any[]>([]);
const ofertas = ref<any[]>([]);
const activeArea = ref<string | null>(null);

const currentPage = ref(0);
const PAGE_SIZE = 4;
const idEntidadeResolved = ref<string | null>(null);

const scrollToContato = () => {
    if (!import.meta.client) return;
    const el = document.getElementById("contato");
    if (el) {
        el.scrollIntoView({ behavior: "smooth" });
    }
};

async function fetchCursosData() {
    loading.value = true;
    try {
        const { aplicarTemaDaEntidadePublica } = useTemaEntidade();
        const resTema = await aplicarTemaDaEntidadePublica();

        const idEnt = resTema.success ? resTema.entidade?.id : null;
        idEntidadeResolved.value = idEnt ?? null;

        if (!idEnt) return;

        const results = await Promise.allSettled([
            $fetch("/api/public/programas", { params: { id_entidade: idEnt } }),
            $fetch("/api/public/areas", { params: { id_entidade: idEnt } }),
            $fetch("/api/public/ofertas", { params: { id_entidade: idEnt } }),
        ]);

        const [progRes, areaRes, ofertaRes] = results;

        if (progRes.status === "fulfilled" && (progRes.value as any)?.success) {
            programas.value = (progRes.value as any).itens || [];
        }

        if (areaRes.status === "fulfilled" && (areaRes.value as any)?.success) {
            areas.value = (areaRes.value as any).itens || [];
        }

        if (ofertaRes.status === "fulfilled") {
            const val = ofertaRes.value as any;
            if (Array.isArray(val)) {
                ofertas.value = val;
            } else if (val?.success && Array.isArray(val.itens)) {
                ofertas.value = val.itens;
            }
        }
    } catch (err) {
        console.error("[LandingCursos] Erro ao carregar ofertas públicas:", err);
    } finally {
        loading.value = false;
    }
}

onMounted(() => {
    fetchCursosData();
});

const ofertasPorPrograma = computed(() => {
    const map: Record<string, any> = {};
    for (const of of ofertas.value) {
        if (of.programa_id) map[of.programa_id] = of;
    }
    return map;
});

const filteredProgramas = computed(() => {
    if (!activeArea.value) return programas.value;
    return programas.value.filter((p) => p.id_area === activeArea.value);
});

const totalPages = computed(() => {
    return Math.ceil(filteredProgramas.value.length / PAGE_SIZE) || 1;
});

const displayedProgramas = computed(() => {
    const start = currentPage.value * PAGE_SIZE;
    return filteredProgramas.value.slice(start, start + PAGE_SIZE);
});

function selectArea(areaId: string | null) {
    activeArea.value = areaId;
    currentPage.value = 0;
}

function prevPage() {
    if (currentPage.value > 0) {
        currentPage.value--;
    }
}

function nextPage() {
    if (currentPage.value < totalPages.value - 1) {
        currentPage.value++;
    }
}

function formatValor(centavos: number): string {
    if (!centavos || centavos <= 0) return "Grátis";
    return `R$ ${(centavos / 100).toFixed(2).replace(".", ",")}`;
}
</script>

<template>
    <section id="cursos" class="ensi-section">
        <div class="max-w-7xl mx-auto px-4 sm:px-8 py-16 sm:py-24 space-y-10">
            <!-- Cabeçalho da Seção -->
            <div class="flex flex-col md:flex-row md:items-end justify-between gap-6">
                <div class="space-y-3 max-w-2xl">
                    <span class="ensi-badge ed-label-sm uppercase inline-block px-3 py-1">
                        Cursos & Ofertas
                    </span>
                    <h2 class="ed-font-headline text-3xl sm:text-4xl tracking-tight ensi-title">
                        Formação continuada e especializada na área da saúde
                    </h2>
                </div>
                <div class="flex items-center gap-3 self-start md:self-auto">
                    <button
                        type="button"
                        @click="scrollToContato"
                        class="ed-btn-secondary px-5 py-2.5 ed-label-sm uppercase"
                    >
                        Falar com consultor
                    </button>
                </div>
            </div>

            <!-- Seletor de Áreas + Paginação -->
            <div class="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 pb-4 ensi-divider-b">
                <!-- Pills das Áreas -->
                <div class="flex items-center gap-2 overflow-x-auto w-full sm:w-auto pb-2 sm:pb-0 scrollbar-none">
                    <button
                        type="button"
                        @click="selectArea(null)"
                        class="ensi-tab ed-label-sm uppercase shrink-0"
                        :class="{ 'ensi-tab--active': !activeArea }"
                    >
                        Todas as áreas
                    </button>
                    <button
                        v-for="a in areas"
                        :key="a.id"
                        type="button"
                        @click="selectArea(a.id)"
                        class="ensi-tab ed-label-sm uppercase shrink-0"
                        :class="{ 'ensi-tab--active': activeArea === a.id }"
                    >
                        {{ a.nome_area }}
                    </button>
                </div>

                <!-- Setas de Avançar/Voltar -->
                <div v-if="filteredProgramas.length > PAGE_SIZE" class="flex items-center gap-3 shrink-0 self-end sm:self-auto">
                    <span class="ed-label-sm uppercase ensi-muted tabular-nums">
                        Página {{ currentPage + 1 }} de {{ totalPages }}
                    </span>
                    <div class="flex items-center gap-1.5">
                        <button
                            type="button"
                            @click="prevPage"
                            :disabled="currentPage === 0"
                            class="ed-icon-btn"
                            title="Página anterior"
                            aria-label="Página anterior"
                        >
                            <Icon name="ph:caret-left-bold" class="w-4 h-4" />
                        </button>
                        <button
                            type="button"
                            @click="nextPage"
                            :disabled="currentPage >= totalPages - 1"
                            class="ed-icon-btn"
                            title="Próxima página"
                            aria-label="Próxima página"
                        >
                            <Icon name="ph:caret-right-bold" class="w-4 h-4" />
                        </button>
                    </div>
                </div>
            </div>

            <!-- Skeleton -->
            <div v-if="loading" class="grid grid-cols-1 md:grid-cols-2 gap-6">
                <div v-for="i in 4" :key="i" class="ensi-skeleton h-60 animate-pulse"></div>
            </div>

            <!-- Estado Vazio -->
            <div
                v-else-if="filteredProgramas.length === 0"
                class="ensi-empty p-10 sm:p-12 text-center space-y-4"
            >
                <div class="ensi-icon-box w-14 h-14 flex items-center justify-center mx-auto">
                    <Icon name="ph:folder-open-bold" class="w-6 h-6" />
                </div>
                <h3 class="ed-font-headline text-xl ensi-title">
                    Sem ofertas de curso no momento
                </h3>
                <p class="text-sm sm:text-base ensi-muted max-w-md mx-auto">
                    Não encontramos turmas abertas para a área selecionada. Tente selecionar outra área ou volte mais tarde.
                </p>
                <button
                    v-if="activeArea"
                    type="button"
                    @click="selectArea(null)"
                    class="ed-btn-secondary px-4 py-2 ed-label-sm uppercase"
                >
                    Ver todas as áreas
                </button>
            </div>

            <!-- Grid Dinâmico de Cursos -->
            <div v-else class="grid grid-cols-1 md:grid-cols-2 gap-6">
                <div
                    v-for="prog in displayedProgramas"
                    :key="prog.id_processo_seletivo || prog.id"
                    class="ensi-course-card p-6 sm:p-7 flex flex-col justify-between gap-6 group"
                >
                    <div class="space-y-4">
                        <div class="flex items-center justify-between gap-2 flex-wrap">
                            <span class="ensi-badge ed-label-sm uppercase px-2.5 py-1">
                                {{ prog.nome_area || "Saúde integrada" }}
                            </span>
                            <span
                                v-if="ofertasPorPrograma[prog.id]"
                                class="ensi-price-badge ed-label-sm uppercase px-2.5 py-1 tabular-nums"
                            >
                                {{ formatValor(ofertasPorPrograma[prog.id].valor_centavos) }}
                            </span>
                            <span v-else class="ensi-status-badge ed-label-sm uppercase px-2.5 py-1">
                                Inscrições abertas
                            </span>
                        </div>

                        <h3 class="ed-font-headline text-xl leading-snug ensi-title ensi-course-title">
                            {{ prog.nome_display || prog.nome }}
                        </h3>

                        <p class="text-sm leading-relaxed ensi-muted line-clamp-2">
                            {{ prog.descricao || "Capacitação completa e atualizada com o corpo docente da ENSI." }}
                        </p>
                    </div>

                    <div class="pt-5 ensi-divider-t flex items-center justify-between gap-4">
                        <div class="flex items-center gap-3 text-xs font-medium ensi-muted flex-wrap">
                            <span class="inline-flex items-center gap-1.5">
                                <Icon name="ph:clock-bold" class="w-4 h-4 ensi-accent" />
                                {{ prog.carga_horaria_total_horas ? prog.carga_horaria_total_horas + "h" : "Carga completa" }}
                            </span>
                            <span aria-hidden="true">·</span>
                            <span class="inline-flex items-center gap-1.5">
                                <Icon name="ph:monitor-bold" class="w-4 h-4 ensi-accent" />
                                Presencial / EAD
                            </span>
                        </div>

                        <NuxtLink
                            to="/oferta"
                            class="ensi-link ed-label-sm uppercase inline-flex items-center gap-1 shrink-0 no-underline"
                        >
                            <span>Saiba mais</span>
                            <Icon name="ph:caret-right-bold" class="w-4 h-4" />
                        </NuxtLink>
                    </div>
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

.ensi-price-badge {
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
    border-radius: 2px;
}

.ensi-status-badge {
    background-color: var(--ed-surface-container);
    color: var(--ed-on-surface-variant);
    border-radius: 2px;
}

.ensi-title {
    color: var(--ed-on-surface);
}

.ensi-muted {
    color: var(--ed-on-surface-variant);
}

.ensi-accent {
    color: var(--ed-secondary);
}

.ensi-divider-b {
    border-bottom: 1px solid var(--ed-outline-variant);
}

.ensi-divider-t {
    border-top: 1px solid var(--ed-outline-variant);
}

.ensi-tab {
    padding: 8px 14px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-card-bg);
    color: var(--ed-on-surface-variant);
    cursor: pointer;
    transition: border-color 120ms ease-out, background-color 120ms ease-out, color 120ms ease-out;
}

.ensi-tab:hover {
    border-color: var(--ed-border-strong);
    color: var(--ed-on-surface);
}

.ensi-tab--active {
    background-color: var(--ed-primary);
    border-color: var(--ed-primary);
    color: var(--ed-on-primary);
}

.ensi-tab--active:hover {
    color: var(--ed-on-primary);
}

.ensi-skeleton {
    background-color: var(--ed-surface-container);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
}

.ensi-empty {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
}

.ensi-icon-box {
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
    border-radius: 4px;
}

.ensi-course-card {
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    border-radius: 4px;
    transition: border-color 140ms ease-out;
}

.ensi-course-card:hover {
    border-color: var(--ed-border-strong);
}

.ensi-course-card:hover .ensi-course-title {
    color: var(--ed-secondary);
}

.ensi-link {
    color: var(--ed-secondary);
    transition: color 120ms ease-out;
}

.ensi-link:hover {
    color: var(--ed-on-surface);
}

.scrollbar-none::-webkit-scrollbar {
    display: none;
}
.scrollbar-none {
    -ms-overflow-style: none;
    scrollbar-width: none;
}
</style>
