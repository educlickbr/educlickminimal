<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from "vue";
import { useAppStore } from "~~/stores/app";
import "~/assets/css/editorial.css";

interface MenuItemDef {
    ilha: string;
    botao: string;
    label: string;
    description: string;
    path: string;
    icon: string;
    disabled?: boolean;
}

interface MenuIslandDef {
    key: string;
    title: string;
    subtitle: string;
    items: MenuItemDef[];
}

const props = withDefaults(
    defineProps<{
        isOpen?: boolean;
        isStatic?: boolean;
    }>(),
    {
        isOpen: false,
        isStatic: false,
    },
);

const emit = defineEmits<{
    close: [];
}>();

const router = useRouter();
const route = useRoute();
const store = useAppStore();

// Garante fontes editoriais mesmo quando montado fora de base-02 (ex.: index.vue)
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
            href: "https://fonts.googleapis.com/css2?family=Geist+Mono:wght@400;500;600&family=Geist:wght@400;500;600;700&family=Raleway:wght@700;800&display=swap",
        },
    ],
});

const MENU_ISLANDS: MenuIslandDef[] = [
    {
        key: "academico",
        title: "Acadêmico",
        subtitle: "Estrutura pedagógica, turmas e rotinas",
        items: [
            {
                ilha: "academico",
                botao: "oferta_cursos",
                label: "Oferta de Cursos",
                description: "Áreas, componentes, módulos, cursos e programas",
                path: "/academico_oferta",
                icon: "ph:books-bold",
            },
            {
                ilha: "academico",
                botao: "formularios",
                label: "Formulários",
                description: "Construtor de formulários, seções e perguntas",
                path: "/formularios",
                icon: "ph:clipboard-text-bold",
            },
            {
                ilha: "academico",
                botao: "processo_seletivo",
                label: "Processo Seletivo Estudantes",
                description: "Candidaturas, documentação e avaliações",
                path: "/processos",
                icon: "ph:users-three-bold",
            },
            {
                ilha: "academico",
                botao: "matriculas",
                label: "Matrículas",
                description: "Gestão de estudantes matriculados e status",
                path: "/matriculas",
                icon: "ph:student-bold",
            },
            {
                ilha: "academico",
                botao: "docentes",
                label: "Docentes",
                description: "Editais, seleção, cadastro e currículos",
                path: "/docentes",
                icon: "ph:chalkboard-teacher-bold",
            },
            {
                ilha: "academico",
                botao: "calendario_escolar",
                label: "Calendário Escolar",
                description: "Feriados, eventos e cronograma de aulas",
                path: "/academico_calendario",
                icon: "ph:calendar-dots-bold",
            },
            {
                ilha: "academico",
                botao: "calendario_salas",
                label: "Calendário de Salas",
                description: "Salas, horários e grade de reservas",
                path: "/calendario-salas",
                icon: "ph:door-open-bold",
            },
            {
                ilha: "academico",
                botao: "atribuicao",
                label: "Atribuição",
                description: "Escala e alocação docente por ciclo",
                path: "/atribuicao",
                icon: "ph:user-check-bold",
            },
            {
                ilha: "academico",
                botao: "programacao_atividades",
                label: "Programação Atividades",
                description: "Repositório, distribuição e currículo LMS",
                path: "/programacao_atividades",
                icon: "ph:list-checks-bold",
            },
            {
                ilha: "academico",
                botao: "avaliacoes",
                label: "Avaliações",
                description: "Provas, critérios avaliativos e notas",
                path: "/avaliacoes",
                icon: "ph:exam-bold",
            },
            {
                ilha: "academico",
                botao: "diario_classe",
                label: "Gestão de Frequência",
                description: "Diário, justificativas e atestados",
                path: "/gestao_frequencia",
                icon: "ph:notebook-bold",
            },
        ],
    },
    {
        key: "comercial",
        title: "Comercial",
        subtitle: "Catálogo, cobranças e performance",
        items: [
            {
                ilha: "comercial",
                botao: "produtos",
                label: "Produtos",
                description: "Catálogo comercial, valores e ofertas",
                path: "/produtos",
                icon: "ph:tag-bold",
            },
            {
                ilha: "comercial",
                botao: "gateway",
                label: "Gateway",
                description: "Integração Stripe Connect e cobranças",
                path: "/configuracoes/pagamento",
                icon: "ph:credit-card-bold",
            },
            {
                ilha: "comercial",
                botao: "vendas",
                label: "Vendas",
                description: "Pedidos, pagamentos e transações",
                path: "/vendas",
                icon: "ph:shopping-cart-bold",
            },
            {
                ilha: "comercial",
                botao: "dashboard",
                label: "Dashboard",
                description: "Indicadores e faturamento comercial",
                path: "/dashboard_vendas",
                icon: "ph:chart-line-up-bold",
            },
            {
                ilha: "comercial",
                botao: "crm",
                label: "CRM",
                description: "Leads, relacionamento e pipeline comercial",
                path: "/crm",
                icon: "ph:users-four-bold",
            },
        ],
    },
    {
        key: "portal_aluno",
        title: "Portal do Aluno",
        subtitle: "Jornada de estudos e acompanhamentos",
        items: [
            {
                ilha: "portal_aluno",
                botao: "meus_processos",
                label: "Meus Processos",
                description: "Acompanhe suas inscrições seletivas",
                path: "/meus-processos",
                icon: "ph:file-search-bold",
            },
            {
                ilha: "portal_aluno",
                botao: "meus_cursos",
                label: "Meus Cursos",
                description: "Cursos adquiridos e acesso ao LMS",
                path: "/meus-cursos",
                icon: "ph:graduation-cap-bold",
            },
            {
                ilha: "portal_aluno",
                botao: "minhas_atividades",
                label: "Minhas Atividades",
                description: "Aulas, materiais, entregas e avaliações",
                path: "/minhas_atividades",
                icon: "ph:book-open-text-bold",
            },
            {
                ilha: "portal_aluno",
                botao: "certificados",
                label: "Meus Certificados",
                description: "Certificados emitidos e validação",
                path: "/certificados",
                icon: "ph:certificate-bold",
            },
            {
                ilha: "portal_aluno",
                botao: "gestao_faltas",
                label: "Gestão de Faltas",
                description: "Resumo de frequência e presenças",
                path: "/gestao_faltas",
                icon: "ph:calendar-check-bold",
            },
        ],
    },
    {
        key: "portal_docente",
        title: "Portal Docente",
        subtitle: "Correções e acompanhamento de turmas",
        items: [
            {
                ilha: "portal_docente",
                botao: "atividades_entregas",
                label: "Atividades e Entregas",
                description: "Correção de entregas, gabaritos e feedbacks",
                path: "/portal-docente/entregas",
                icon: "ph:clipboard-text-bold",
            },
            {
                ilha: "portal_docente",
                botao: "minha_conta",
                label: "Minha Conta",
                description: "Perfil profissional e preferências docentes",
                path: "/portal-docente/conta",
                icon: "ph:user-circle-bold",
                disabled: true,
            },
        ],
    },
];

const searchQuery = ref("");
const activeIslandFilter = ref<string>("all");
const searchInputRef = ref<HTMLInputElement | null>(null);
const scrollContainerRef = ref<HTMLElement | null>(null);

const isVisible = computed(() => props.isOpen || props.isStatic);
const themeAttr = computed(() => (store.isDark ? "dark" : "light"));

const userName = computed(() => {
    if (store.nome) return store.nome;
    if (store.user && store.user.email) return store.user.email.split("@")[0];
    return "Convidado";
});

const firstName = computed(() => userName.value.split(" ")[0] || "Convidado");

const userInitial = computed(() =>
    userName.value ? userName.value.charAt(0).toUpperCase() : "C",
);

const entityName = computed(
    () =>
        store.entidade_ativa?.nome ||
        store.entidade_ativa?.nome_entidade ||
        "EduClick",
);

const primaryRoleLabel = computed(() => {
    const first = Array.isArray(store.papeis) ? store.papeis[0] : null;
    if (!first) return "Menu Principal";
    return typeof first === "string"
        ? first
        : first.nome || first.papel || "Menu Principal";
});

function normalizeText(value: string): string {
    return value
        .normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "")
        .toLowerCase()
        .trim();
}

// Ilhas permitidas ao usuário (com numeração editorial sequencial)
const permittedIslands = computed(() => {
    const list: Array<MenuIslandDef & { indexLabel: string }> = [];
    let idx = 1;
    for (const island of MENU_ISLANDS) {
        if (!store.temIlha(island.key)) continue;
        const allowedItems = island.items.filter((item) =>
            store.temPermissao(item.ilha, item.botao),
        );
        if (allowedItems.length === 0) continue;
        list.push({
            ...island,
            items: allowedItems,
            indexLabel: String(idx).padStart(2, "0"),
        });
        idx++;
    }
    return list;
});

// Ilhas após filtro de busca e chip de ilha (mobile)
const filteredIslands = computed(() => {
    const q = normalizeText(searchQuery.value);
    const islandFilter = q ? "all" : activeIslandFilter.value;

    return permittedIslands.value
        .filter((island) => islandFilter === "all" || island.key === islandFilter)
        .map((island) => {
            if (!q) return island;
            const islandMatches = normalizeText(island.title).includes(q);
            const items = islandMatches
                ? island.items
                : island.items.filter(
                      (item) =>
                          normalizeText(item.label).includes(q) ||
                          normalizeText(item.description).includes(q),
                  );
            return { ...island, items };
        })
        .filter((island) => island.items.length > 0);
});

const totalPermittedCount = computed(() =>
    permittedIslands.value.reduce((acc, i) => acc + i.items.length, 0),
);

const totalVisibleItems = computed(() =>
    filteredIslands.value.flatMap((i) => i.items.filter((it) => !it.disabled)),
);

// Layout assimétrico quando há uma ilha densa (6+ itens) acompanhada de outras ilhas
const featuredIsland = computed(() => {
    if (filteredIslands.value.length <= 1) return null;
    const dense = filteredIslands.value.find((i) => i.items.length >= 6);
    return dense || null;
});

const secondaryIslands = computed(() => {
    if (!featuredIsland.value) return filteredIslands.value;
    return filteredIslands.value.filter(
        (i) => i.key !== featuredIsland.value!.key,
    );
});

function isActive(path: string): boolean {
    return route.path === path || route.path.startsWith(path + "/");
}

function handleNavigation(item: MenuItemDef) {
    if (!item.path || item.disabled) return;
    router.push(item.path);
    if (!props.isStatic) {
        emit("close");
    }
}

function closeMenu() {
    if (props.isStatic) return;
    emit("close");
}

async function handleLogout() {
    await store.logout();
    if (!props.isStatic) emit("close");
    await navigateTo("/auth/login");
}

function handleSearchEnter() {
    if (totalVisibleItems.value.length === 1 && totalVisibleItems.value[0]) {
        handleNavigation(totalVisibleItems.value[0]);
    }
}

function clearFilters() {
    searchQuery.value = "";
    activeIslandFilter.value = "all";
    nextTick(() => searchInputRef.value?.focus());
}

function onKeydown(event: KeyboardEvent) {
    if (!isVisible.value) return;

    if (event.key === "Escape" && !props.isStatic) {
        event.preventDefault();
        closeMenu();
        return;
    }

    const target = event.target as HTMLElement | null;
    const isTyping =
        target &&
        (target.tagName === "INPUT" ||
            target.tagName === "TEXTAREA" ||
            target.isContentEditable);

    if (
        (event.key === "/" && !isTyping) ||
        ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "k")
    ) {
        event.preventDefault();
        searchInputRef.value?.focus();
    }
}

function setBodyScrollLock(locked: boolean) {
    if (typeof document === "undefined" || props.isStatic) return;
    document.body.style.overflow = locked ? "hidden" : "";
}

watch(
    () => props.isOpen,
    (open) => {
        setBodyScrollLock(open);
        if (open) {
            searchQuery.value = "";
            activeIslandFilter.value = "all";
            nextTick(() => {
                if (scrollContainerRef.value) {
                    scrollContainerRef.value.scrollTop = 0;
                }
            });
        }
    },
    { immediate: true },
);

onMounted(() => {
    document.addEventListener("keydown", onKeydown);
});

onBeforeUnmount(() => {
    document.removeEventListener("keydown", onKeydown);
    setBodyScrollLock(false);
});
</script>

<template>
    <Transition name="ed-menu-reveal">
        <div
            v-if="isVisible"
            class="ed-shell ed-menu-root flex flex-col"
            :class="
                isStatic
                    ? 'min-h-screen relative'
                    : 'fixed inset-0 z-[100] h-screen h-[100dvh] overflow-hidden'
            "
            :data-ed-theme="themeAttr"
            :role="isStatic ? 'region' : 'dialog'"
            :aria-modal="!isStatic ? 'true' : undefined"
            aria-label="Menu principal de navegação"
        >
            <!-- 1. Masthead Editorial (alinhado pixel a pixel com base-02 / wide-02) -->
            <header class="ed-menu-header shrink-0">
                <div class="w-full px-4 sm:px-8 flex flex-col">
                    <!-- Linha 1: Identidade + Busca (desktop) + Ações -->
                    <div
                        class="h-14 sm:h-16 flex items-center justify-between gap-3 sm:gap-4"
                    >
                        <div class="flex items-center gap-2.5 sm:gap-3 min-w-0">
                            <div class="ed-user-avatar shrink-0">
                                <img
                                    v-if="store.imagem_user && store.hash_base"
                                    :src="store.hash_base + store.imagem_user"
                                    class="w-full h-full object-cover"
                                    alt="Foto do perfil"
                                />
                                <span v-else>{{ userInitial }}</span>
                            </div>

                            <div class="flex flex-col min-w-0">
                                <h2
                                    class="ed-font-headline text-sm sm:text-base leading-tight truncate"
                                    style="color: var(--ed-on-surface)"
                                >
                                    Olá, {{ firstName }}
                                </h2>
                                <p
                                    class="ed-label-sm uppercase truncate mt-0.5"
                                    style="color: var(--ed-on-surface-variant)"
                                >
                                    {{ entityName }}
                                    <span class="mx-1 opacity-50">·</span>
                                    <span style="color: var(--ed-secondary)">
                                        {{ primaryRoleLabel }}
                                    </span>
                                </p>
                            </div>
                        </div>

                        <!-- Busca no Desktop (integrada ao Masthead) -->
                        <div
                            v-if="totalPermittedCount > 4"
                            class="hidden md:flex items-center relative flex-1 max-w-md mx-4"
                        >
                            <Icon
                                name="ph:magnifying-glass-bold"
                                class="w-4 h-4 absolute left-3 pointer-events-none"
                                style="color: var(--ed-outline)"
                            />
                            <input
                                ref="searchInputRef"
                                v-model="searchQuery"
                                type="search"
                                placeholder="Ir para módulo..."
                                aria-label="Buscar módulo no menu"
                                class="ed-input ed-menu-search"
                                @keydown.enter="handleSearchEnter"
                            />
                            <button
                                v-if="searchQuery"
                                type="button"
                                class="ed-search-clear"
                                aria-label="Limpar busca"
                                @click="clearFilters"
                            >
                                <Icon name="ph:x-bold" class="w-3.5 h-3.5" />
                            </button>
                            <kbd
                                v-else
                                class="ed-kbd ed-label-sm"
                                aria-hidden="true"
                            >
                                /
                            </kbd>
                        </div>

                        <!-- Controles do Topo -->
                        <div class="flex items-center gap-1.5 sm:gap-2 shrink-0">
                            <button
                                type="button"
                                class="ed-icon-btn"
                                :aria-label="
                                    store.isDark
                                        ? 'Alternar para modo claro'
                                        : 'Alternar para modo escuro'
                                "
                                :title="
                                    store.isDark ? 'Modo claro' : 'Modo escuro'
                                "
                                @click="store.toggleTheme()"
                            >
                                <Icon
                                    :name="
                                        store.isDark
                                            ? 'ph:sun-bold'
                                            : 'ph:moon-bold'
                                    "
                                    class="w-4 h-4"
                                />
                            </button>

                            <button
                                type="button"
                                class="ed-icon-btn"
                                aria-label="Sair da conta"
                                title="Sair da conta"
                                @click="handleLogout"
                            >
                                <Icon
                                    name="ph:sign-out-bold"
                                    class="w-4 h-4"
                                />
                            </button>

                            <button
                                v-if="!isStatic"
                                type="button"
                                class="ed-close-btn"
                                aria-label="Fechar menu"
                                title="Fechar (Esc)"
                                @click="closeMenu"
                            >
                                <span
                                    class="hidden sm:inline ed-label-sm uppercase"
                                >
                                    ESC
                                </span>
                                <Icon name="ph:x-bold" class="w-4 h-4" />
                            </button>
                        </div>
                    </div>

                    <!-- Linha 2 (Mobile): Busca + Pills de Ilha -->
                    <div
                        v-if="totalPermittedCount > 4 || permittedIslands.length > 1"
                        class="flex flex-col gap-2.5 pb-3 md:hidden"
                    >
                        <div
                            v-if="totalPermittedCount > 4"
                            class="relative flex items-center"
                        >
                            <Icon
                                name="ph:magnifying-glass-bold"
                                class="w-4 h-4 absolute left-3 pointer-events-none"
                                style="color: var(--ed-outline)"
                            />
                            <input
                                v-model="searchQuery"
                                type="search"
                                placeholder="Buscar módulo..."
                                aria-label="Buscar módulo no menu"
                                class="ed-input ed-menu-search"
                                @keydown.enter="handleSearchEnter"
                            />
                            <button
                                v-if="searchQuery"
                                type="button"
                                class="ed-search-clear"
                                aria-label="Limpar busca"
                                @click="clearFilters"
                            >
                                <Icon name="ph:x-bold" class="w-3.5 h-3.5" />
                            </button>
                        </div>

                        <div
                            v-if="
                                permittedIslands.length > 1 &&
                                !searchQuery.trim()
                            "
                            class="flex items-center gap-1.5 overflow-x-auto pb-0.5 ed-no-scrollbar"
                            role="tablist"
                            aria-label="Filtrar seções do menu"
                        >
                            <button
                                type="button"
                                role="tab"
                                :aria-selected="activeIslandFilter === 'all'"
                                class="ed-island-pill ed-label-sm uppercase"
                                :class="{
                                    'ed-island-pill--on':
                                        activeIslandFilter === 'all',
                                }"
                                @click="activeIslandFilter = 'all'"
                            >
                                Todas
                            </button>
                            <button
                                v-for="island in permittedIslands"
                                :key="'pill_' + island.key"
                                type="button"
                                role="tab"
                                :aria-selected="
                                    activeIslandFilter === island.key
                                "
                                class="ed-island-pill ed-label-sm uppercase"
                                :class="{
                                    'ed-island-pill--on':
                                        activeIslandFilter === island.key,
                                }"
                                @click="activeIslandFilter = island.key"
                            >
                                <span>{{ island.indexLabel }}</span>
                                <span>{{ island.title }}</span>
                            </button>
                        </div>
                    </div>
                </div>
            </header>

            <!-- 2. Índice Editorial (Corpo Rolável) -->
            <main
                ref="scrollContainerRef"
                class="flex-1 min-h-0 overflow-y-auto ed-scrollbar"
            >
                <div
                    class="w-full px-4 sm:px-8 py-4 sm:py-8 flex flex-col gap-6"
                >
                    <!-- Estado vazio de busca -->
                    <div
                        v-if="filteredIslands.length === 0"
                        class="ed-empty-box py-16 px-6 flex flex-col items-center justify-center text-center gap-3"
                    >
                        <Icon
                            name="ph:compass-bold"
                            class="w-9 h-9"
                            style="color: var(--ed-outline)"
                        />
                        <div class="flex flex-col gap-1">
                            <p
                                class="ed-font-headline text-base"
                                style="color: var(--ed-on-surface)"
                            >
                                {{
                                    searchQuery.trim()
                                        ? `Nenhum módulo encontrado para “${searchQuery.trim()}”`
                                        : "Nenhum módulo disponível"
                                }}
                            </p>
                            <p
                                class="text-xs"
                                style="color: var(--ed-on-surface-variant)"
                            >
                                {{
                                    searchQuery.trim()
                                        ? "Tente outro termo ou limpe a busca para ver o índice completo."
                                        : "Sua conta ainda não possui permissões de acesso configuradas."
                                }}
                            </p>
                        </div>
                        <button
                            v-if="searchQuery.trim()"
                            type="button"
                            class="ed-btn-secondary px-4 py-2 text-xs mt-1"
                            @click="clearFilters"
                        >
                            Limpar busca
                        </button>
                    </div>

                    <!-- MODO A: Faixa superior 3 colunas (Acadêmico) + faixa inferior em até 3 colunas (Comercial, Portais) -->
                    <div
                        v-else-if="featuredIsland"
                        class="flex flex-col gap-6 sm:gap-7"
                    >
                        <!-- Faixa 1: Ilha Principal (Acadêmico — 1 col mobile / 2 col tablet / 3 col desktop) -->
                        <section
                            :aria-label="featuredIsland.title"
                            class="ed-section-card"
                        >
                            <header class="ed-section-head">
                                <div class="flex items-baseline gap-2.5 min-w-0">
                                    <span
                                        class="ed-label-sm uppercase tabular-nums"
                                        style="color: var(--ed-secondary)"
                                    >
                                        {{ featuredIsland.indexLabel }} /
                                    </span>
                                    <h3
                                        class="ed-font-headline text-base sm:text-lg truncate"
                                        style="color: var(--ed-on-surface)"
                                    >
                                        {{ featuredIsland.title }}
                                    </h3>
                                </div>
                                <span
                                    class="ed-count-pill ed-label-sm uppercase tabular-nums shrink-0"
                                >
                                    {{ featuredIsland.items.length }}
                                </span>
                            </header>

                            <div
                                class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-x-6 ed-items-grid-3"
                            >
                                <button
                                    v-for="item in featuredIsland.items"
                                    :key="item.path"
                                    type="button"
                                    class="ed-menu-item group"
                                    :class="{
                                        'ed-menu-item--active': isActive(
                                            item.path,
                                        ),
                                        'ed-menu-item--disabled': item.disabled,
                                    }"
                                    :disabled="item.disabled"
                                    :aria-current="
                                        isActive(item.path) ? 'page' : undefined
                                    "
                                    @click="handleNavigation(item)"
                                >
                                    <span
                                        class="ed-item-accent"
                                        aria-hidden="true"
                                    />
                                    <span class="ed-item-icon">
                                        <Icon
                                            :name="item.icon"
                                            class="w-4 h-4"
                                        />
                                    </span>
                                    <span class="ed-item-body">
                                        <span class="ed-item-title">
                                            {{ item.label }}
                                        </span>
                                        <span class="ed-item-desc">
                                            {{ item.description }}
                                        </span>
                                    </span>
                                    <span class="ed-item-trail">
                                        <span
                                            v-if="isActive(item.path)"
                                            class="ed-trail-badge ed-label-sm uppercase"
                                        >
                                            ATUAL
                                        </span>
                                        <span
                                            v-else-if="item.disabled"
                                            class="ed-trail-badge ed-trail-badge--muted ed-label-sm uppercase"
                                        >
                                            BREVE
                                        </span>
                                        <Icon
                                            v-else
                                            name="ph:arrow-right-bold"
                                            class="w-3.5 h-3.5 ed-item-arrow"
                                        />
                                    </span>
                                </button>
                            </div>
                        </section>

                        <!-- Faixa 2: Ilhas Secundárias divididas em até 3 colunas (Comercial, Portal do Aluno, Portal Docente) -->
                        <div
                            class="grid gap-6 items-start"
                            :class="
                                secondaryIslands.length === 1
                                    ? 'grid-cols-1'
                                    : secondaryIslands.length === 2
                                      ? 'grid-cols-1 md:grid-cols-2'
                                      : 'grid-cols-1 md:grid-cols-2 lg:grid-cols-3'
                            "
                        >
                            <section
                                v-for="island in secondaryIslands"
                                :key="island.key"
                                :aria-label="island.title"
                                class="ed-section-card"
                            >
                                <header class="ed-section-head">
                                    <div
                                        class="flex items-baseline gap-2.5 min-w-0"
                                    >
                                        <span
                                            class="ed-label-sm uppercase tabular-nums"
                                            style="color: var(--ed-secondary)"
                                        >
                                            {{ island.indexLabel }} /
                                        </span>
                                        <h3
                                            class="ed-font-headline text-base truncate"
                                            style="color: var(--ed-on-surface)"
                                        >
                                            {{ island.title }}
                                        </h3>
                                    </div>
                                    <span
                                        class="ed-count-pill ed-label-sm uppercase tabular-nums shrink-0"
                                    >
                                        {{ island.items.length }}
                                    </span>
                                </header>

                                <div class="flex flex-col ed-items-stack">
                                    <button
                                        v-for="item in island.items"
                                        :key="item.path"
                                        type="button"
                                        class="ed-menu-item group"
                                        :class="{
                                            'ed-menu-item--active': isActive(
                                                item.path,
                                            ),
                                            'ed-menu-item--disabled':
                                                item.disabled,
                                        }"
                                        :disabled="item.disabled"
                                        :aria-current="
                                            isActive(item.path)
                                                ? 'page'
                                                : undefined
                                        "
                                        @click="handleNavigation(item)"
                                    >
                                        <span
                                            class="ed-item-accent"
                                            aria-hidden="true"
                                        />
                                        <span class="ed-item-icon">
                                            <Icon
                                                :name="item.icon"
                                                class="w-4 h-4"
                                            />
                                        </span>
                                        <span class="ed-item-body">
                                            <span class="ed-item-title">
                                                {{ item.label }}
                                            </span>
                                            <span class="ed-item-desc">
                                                {{ item.description }}
                                            </span>
                                        </span>
                                        <span class="ed-item-trail">
                                            <span
                                                v-if="isActive(item.path)"
                                                class="ed-trail-badge ed-label-sm uppercase"
                                            >
                                                ATUAL
                                            </span>
                                            <span
                                                v-else-if="item.disabled"
                                                class="ed-trail-badge ed-trail-badge--muted ed-label-sm uppercase"
                                            >
                                                BREVE
                                            </span>
                                            <Icon
                                                v-else
                                                name="ph:arrow-right-bold"
                                                class="w-3.5 h-3.5 ed-item-arrow"
                                            />
                                        </span>
                                    </button>
                                </div>
                            </section>
                        </div>
                    </div>

                    <!-- MODO B: Ilha única ou ilhas equilibradas (ex.: perfil aluno ou docente) -->
                    <div
                        v-else
                        class="grid gap-6 sm:gap-8 items-start"
                        :class="
                            filteredIslands.length === 1
                                ? 'grid-cols-1'
                                : filteredIslands.length === 2
                                  ? 'grid-cols-1 md:grid-cols-2'
                                  : 'grid-cols-1 md:grid-cols-2 lg:grid-cols-3'
                        "
                    >
                        <section
                            v-for="island in filteredIslands"
                            :key="island.key"
                            :aria-label="island.title"
                            class="ed-section-card"
                        >
                            <header class="ed-section-head">
                                <div class="flex items-baseline gap-2.5 min-w-0">
                                    <span
                                        class="ed-label-sm uppercase tabular-nums"
                                        style="color: var(--ed-secondary)"
                                    >
                                        {{ island.indexLabel }} /
                                    </span>
                                    <h3
                                        class="ed-font-headline text-base sm:text-lg truncate"
                                        style="color: var(--ed-on-surface)"
                                    >
                                        {{ island.title }}
                                    </h3>
                                </div>
                                <span
                                    class="ed-count-pill ed-label-sm uppercase tabular-nums shrink-0"
                                >
                                    {{ island.items.length }}
                                </span>
                            </header>

                            <div
                                :class="
                                    filteredIslands.length === 1
                                        ? 'grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-x-6 ed-items-grid-3'
                                        : 'flex flex-col ed-items-stack'
                                "
                            >
                                <button
                                    v-for="item in island.items"
                                    :key="item.path"
                                    type="button"
                                    class="ed-menu-item group"
                                    :class="{
                                        'ed-menu-item--active': isActive(
                                            item.path,
                                        ),
                                        'ed-menu-item--disabled': item.disabled,
                                    }"
                                    :disabled="item.disabled"
                                    :aria-current="
                                        isActive(item.path) ? 'page' : undefined
                                    "
                                    @click="handleNavigation(item)"
                                >
                                    <span
                                        class="ed-item-accent"
                                        aria-hidden="true"
                                    />
                                    <span class="ed-item-icon">
                                        <Icon
                                            :name="item.icon"
                                            class="w-4 h-4"
                                        />
                                    </span>
                                    <span class="ed-item-body">
                                        <span class="ed-item-title">
                                            {{ item.label }}
                                        </span>
                                        <span class="ed-item-desc">
                                            {{ item.description }}
                                        </span>
                                    </span>
                                    <span class="ed-item-trail">
                                        <span
                                            v-if="isActive(item.path)"
                                            class="ed-trail-badge ed-label-sm uppercase"
                                        >
                                            ATUAL
                                        </span>
                                        <span
                                            v-else-if="item.disabled"
                                            class="ed-trail-badge ed-trail-badge--muted ed-label-sm uppercase"
                                        >
                                            BREVE
                                        </span>
                                        <Icon
                                            v-else
                                            name="ph:arrow-right-bold"
                                            class="w-3.5 h-3.5 ed-item-arrow"
                                        />
                                    </span>
                                </button>
                            </div>
                        </section>
                    </div>
                </div>
            </main>

            <!-- 3. Rodapé Editorial -->
            <footer class="ed-menu-footer shrink-0">
                <div
                    class="w-full px-4 sm:px-8 py-4 sm:py-6 flex items-center justify-between gap-3"
                >
                    <span
                        class="ed-label-sm uppercase tabular-nums truncate"
                        style="color: var(--ed-on-surface-variant)"
                    >
                        EDUCLICK · {{ totalPermittedCount }} MÓDULO(S)
                    </span>

                    <div
                        class="hidden sm:flex items-center gap-3 ed-label-sm uppercase"
                        style="color: var(--ed-outline)"
                    >
                        <span v-if="totalPermittedCount > 4">
                            <kbd class="ed-kbd-inline">/</kbd> Buscar
                        </span>
                        <span v-if="!isStatic">
                            <kbd class="ed-kbd-inline">ESC</kbd> Fechar
                        </span>
                    </div>

                    <button
                        type="button"
                        class="sm:hidden ed-label-sm uppercase inline-flex items-center gap-1.5"
                        style="color: var(--ed-on-surface-variant)"
                        @click="handleLogout"
                    >
                        <Icon name="ph:sign-out-bold" class="w-3.5 h-3.5" />
                        <span>Sair</span>
                    </button>
                </div>
            </footer>
        </div>
    </Transition>
</template>

<style scoped>
.ed-menu-root {
    --ed-menu-well: color-mix(in srgb, var(--ed-surface-low) 92%, #000000);
    --ed-menu-item-hover: var(--ed-surface-low);
    background-color: var(--ed-surface);
    color: var(--ed-on-surface);
}

.ed-menu-root[data-ed-theme="dark"] {
    --ed-menu-well: color-mix(in srgb, var(--ed-card-bg) 80%, #000000);
    --ed-menu-item-hover: var(--ed-surface-container);
}

.ed-menu-header {
    background-color: var(--ed-header-bg);
    border-bottom: 1px solid var(--ed-header-border);
}

.ed-menu-footer {
    background-color: var(--ed-header-bg);
    border-top: 1px solid var(--ed-outline-variant);
}

.ed-user-avatar {
    width: 36px;
    height: 36px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-secondary-container);
    color: var(--ed-secondary);
    display: flex;
    align-items: center;
    justify-content: center;
    font-family: var(--ed-font-display);
    font-size: 15px;
    font-weight: 800;
    overflow: hidden;
}

/* ── Busca no Masthead ─────────────────────────── */
.ed-menu-search {
    width: 100%;
    padding-top: 8px;
    padding-bottom: 8px;
    padding-left: 36px !important;
    padding-right: 36px !important;
    height: 38px;
}

.ed-search-clear {
    position: absolute;
    right: 8px;
    width: 24px;
    height: 24px;
    border-radius: 2px;
    border: none;
    background: transparent;
    color: var(--ed-on-surface-variant);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
}

.ed-search-clear:hover {
    color: var(--ed-on-surface);
    background-color: var(--ed-surface-container);
}

.ed-kbd {
    position: absolute;
    right: 10px;
    padding: 1px 6px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    pointer-events: none;
}

.ed-kbd-inline {
    padding: 1px 5px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    font-family: var(--ed-font-mono);
    margin-right: 3px;
}

.ed-close-btn {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    height: 36px;
    padding: 0 10px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface);
    cursor: pointer;
    transition:
        border-color 140ms ease-out,
        background-color 140ms ease-out,
        color 140ms ease-out;
}

.ed-close-btn:hover {
    border-color: var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

/* ── Pills de filtro no Mobile ─────────────────── */
.ed-island-pill {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    padding: 5px 10px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    white-space: nowrap;
    flex-shrink: 0;
    cursor: pointer;
    transition:
        border-color 120ms ease-out,
        background-color 120ms ease-out,
        color 120ms ease-out;
}

.ed-island-pill--on {
    border-color: var(--ed-secondary);
    background-color: var(--ed-secondary-container);
    color: var(--ed-on-secondary-container);
}

.ed-no-scrollbar::-webkit-scrollbar {
    display: none;
}
.ed-no-scrollbar {
    scrollbar-width: none;
}

/* ── Seções e Cards Editoriais ─────────────────── */
.ed-section-card {
    border: 1px solid var(--ed-aside-border);
    border-radius: 4px;
    background-color: var(--ed-menu-well);
    overflow: hidden;
}

.ed-section-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding: 13px 16px;
    border-bottom: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-menu-well);
}

.ed-count-pill {
    padding: 2px 8px;
    border-radius: 2px;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

/* Hairline dividers internos */
.ed-items-stack > .ed-menu-item {
    border-bottom: 1px solid var(--ed-outline-variant);
}
.ed-items-stack > .ed-menu-item:last-child {
    border-bottom: none;
}

.ed-items-grid-3 {
    margin-bottom: -1px;
}

.ed-items-grid-3 > .ed-menu-item {
    border-bottom: 1px solid var(--ed-outline-variant);
}

/* Tablet: 2 colunas alinhadas com md:grid-cols-2 gap-6 */
@media (min-width: 768px) and (max-width: 1023px) {
    .ed-items-grid-3 > .ed-menu-item:nth-child(odd) {
        border-right: 1px solid var(--ed-outline-variant);
    }
    .ed-items-grid-3 > .ed-menu-item:nth-child(even) {
        border-left: 1px solid var(--ed-outline-variant);
    }
}

/* Desktop: 3 colunas alinhadas pixel a pixel com lg:grid-cols-3 gap-6 abaixo */
@media (min-width: 1024px) {
    .ed-items-grid-3 > .ed-menu-item:nth-child(3n + 1) {
        border-right: 1px solid var(--ed-outline-variant);
    }
    .ed-items-grid-3 > .ed-menu-item:nth-child(3n + 2) {
        border-left: 1px solid var(--ed-outline-variant);
        border-right: 1px solid var(--ed-outline-variant);
    }
    .ed-items-grid-3 > .ed-menu-item:nth-child(3n) {
        border-left: 1px solid var(--ed-outline-variant);
    }
}

/* ── Item Individual ───────────────────────────── */
.ed-menu-item {
    position: relative;
    display: flex;
    align-items: center;
    gap: 12px;
    width: 100%;
    min-height: 60px;
    padding: 12px 14px 12px 16px;
    background-color: var(--ed-card-bg);
    text-align: left;
    cursor: pointer;
    transition: background-color 140ms ease-out;
}

.ed-menu-item:hover:not(:disabled) {
    background-color: var(--ed-menu-item-hover);
}

.ed-menu-item:focus-visible {
    outline: 2px solid var(--ed-secondary);
    outline-offset: -2px;
}

.ed-menu-item--active,
.ed-menu-item--active:hover:not(:disabled) {
    background-color: var(--ed-secondary-container);
}

.ed-menu-item--disabled {
    opacity: 0.5;
    cursor: not-allowed;
}

.ed-item-accent {
    position: absolute;
    left: 0;
    top: 0;
    bottom: 0;
    width: 3px;
    background-color: var(--ed-secondary);
    opacity: 0;
    transition: opacity 140ms ease-out;
}

.ed-menu-item:hover:not(:disabled) .ed-item-accent,
.ed-menu-item--active .ed-item-accent {
    opacity: 1;
}

.ed-item-icon {
    width: 34px;
    height: 34px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    display: inline-flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
    transition:
        background-color 140ms ease-out,
        border-color 140ms ease-out,
        color 140ms ease-out;
}

.ed-menu-item:hover:not(:disabled) .ed-item-icon,
.ed-menu-item--active .ed-item-icon {
    background-color: var(--ed-secondary-container);
    border-color: var(--ed-secondary);
    color: var(--ed-secondary);
}

.ed-item-body {
    display: flex;
    flex-direction: column;
    gap: 2px;
    flex: 1;
    min-width: 0;
}

.ed-item-title {
    font-size: 14px;
    line-height: 18px;
    font-weight: 600;
    color: var(--ed-on-surface);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.ed-menu-item--active .ed-item-title {
    color: var(--ed-on-secondary-container);
}

.ed-item-desc {
    font-size: 12px;
    line-height: 16px;
    color: var(--ed-on-surface-variant);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.ed-item-trail {
    display: inline-flex;
    align-items: center;
    flex-shrink: 0;
    margin-left: 4px;
}

.ed-item-arrow {
    color: var(--ed-outline);
    transition:
        color 140ms ease-out,
        transform 140ms ease-out;
}

.ed-menu-item:hover:not(:disabled) .ed-item-arrow {
    color: var(--ed-secondary);
    transform: translateX(2px);
}

.ed-trail-badge {
    padding: 2px 6px;
    border-radius: 2px;
    background-color: var(--ed-card-bg);
    border: 1px solid var(--ed-secondary);
    color: var(--ed-secondary);
}

.ed-trail-badge--muted {
    border-color: var(--ed-outline-variant);
    color: var(--ed-on-surface-variant);
}

.ed-empty-box {
    border: 1px dashed var(--ed-outline-variant);
    border-radius: 4px;
    background-color: var(--ed-card-bg);
}

/* ── Transição de abertura/fechamento ──────────── */
.ed-menu-reveal-enter-active,
.ed-menu-reveal-leave-active {
    transition:
        opacity 200ms ease-out,
        transform 220ms cubic-bezier(0.16, 1, 0.3, 1);
}

.ed-menu-reveal-enter-from,
.ed-menu-reveal-leave-to {
    opacity: 0;
    transform: translateY(10px);
}
</style>
