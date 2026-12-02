import { ref } from "vue";
import { useAppStore } from "~~/stores/app";

/**
 * Core da página /processos — áreas, tabs e identidade da entidade.
 */
export function useProcessosCore() {
    const store = useAppStore();
    const route = useRoute();
    const router = useRouter();

    function getEntidadeAtivaId(): string | null {
        return store.entidade_ativa?.id || null;
    }

    async function garantirEntidade(): Promise<string> {
        let id = getEntidadeAtivaId();
        if (!id) {
            await store.initSession();
            id = getEntidadeAtivaId();
        }
        if (!id) throw new Error("Entidade ativa não encontrada");
        return id;
    }

    const loadingAreas = ref(true);
    const areas = ref<any[]>([]);

    async function fetchAreas() {
        loadingAreas.value = true;
        try {
            await garantirEntidade();
            const res = (await $fetch("/api/processos")) as any;
            if (res?.success && Array.isArray(res.itens)) {
                areas.value = res.itens;
            }
        } catch (e) {
            console.error("Erro ao carregar áreas:", e);
        } finally {
            loadingAreas.value = false;
        }
    }

    async function init() {
        await garantirEntidade();
        await fetchAreas();

        const q = useRoute().query.tab as string | undefined;
        if (
            q &&
            (q === "todas" || areas.value.some((area: any) => area.id === q))
        ) {
            activeTab.value = q;
        }
    }

    const activeTab = ref<string>("todas");
    function setActiveTab(k: string) {
        activeTab.value = k;
        router.replace({ query: { ...route.query, tab: k } });
    }

    return {
        getEntidadeAtivaId,
        garantirEntidade,
        init,
        loadingAreas,
        areas,
        activeTab,
        setActiveTab,
        fetchAreas,
    };
}
