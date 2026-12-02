import { ref } from "vue";
import { useAppStore } from "~~/stores/app";

/**
 * Core da página /docentes — abas fixas e identidade da entidade.
 */
export function useDocentesCore() {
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

    // ── Abas fixas ──────────────────────────────────────────
    const TABS = [
        { id: "editais", label: "Editais" },
        { id: "selecao", label: "Seleção" },
        { id: "docentes", label: "Docentes" },
        { id: "curriculos", label: "Currículos" },
    ];

    const initialTab = (route.query.tab as string) || "editais";
    const activeTab = ref<string>(initialTab);

    function setActiveTab(k: string) {
        activeTab.value = k;
        router.replace({ query: { ...route.query, tab: k } });
    }

    return {
        getEntidadeAtivaId,
        garantirEntidade,
        idEntidade: () => getEntidadeAtivaId() || "",
        TABS,
        activeTab,
        setActiveTab,
    };
}
