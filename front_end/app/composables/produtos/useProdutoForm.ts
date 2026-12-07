import { computed, onMounted, reactive, ref, type Ref } from "vue";

type ProdutoFormDeps = {
    produto: Ref<any | null>;
    programaFiltro: Ref<string | null | undefined>;
    programas: Ref<any[]>;
    onSave: (data: any) => Promise<boolean>;
};

export function useProdutoForm(deps: ProdutoFormDeps) {
    const saving = ref(false);
    const errorMessage = ref("");

    const form = reactive({
        id: null as string | null,
        id_programa: "",
        nome_produto: "",
        descricao: "",
        is_ativo: true,
    });

    const programasOptions = computed(() =>
        deps.programas.value.map((programa) => ({
            id: programa.id,
            nome: `${programa.descricao || "—"} (${programa.nome_curso || "Sem curso"})`,
        })),
    );

    function carregarFormulario() {
        const produto = deps.produto.value;

        form.id = produto?.id || null;
        form.id_programa = produto?.id_programa || deps.programaFiltro.value || "";
        form.nome_produto = produto?.nome_produto || "";
        form.descricao = produto?.descricao || "";
        form.is_ativo = produto?.is_ativo !== false;
    }

    onMounted(carregarFormulario);

    const canSave = computed(
        () => Boolean(form.id_programa) && form.nome_produto.trim().length > 0,
    );

    async function handleSave() {
        errorMessage.value = "";

        if (!form.id_programa) {
            errorMessage.value = "Selecione um programa.";
            return;
        }
        if (!form.nome_produto.trim()) {
            errorMessage.value = "Informe o nome do produto.";
            return;
        }

        saving.value = true;
        const ok = await deps.onSave({
            id: form.id,
            id_programa: form.id_programa,
            nome_produto: form.nome_produto.trim(),
            descricao: form.descricao || null,
            is_ativo: form.is_ativo,
        });
        saving.value = false;

        if (!ok) errorMessage.value = "Erro ao salvar. Verifique os dados.";
    }

    return {
        form,
        saving,
        errorMessage,
        programasOptions,
        canSave,
        handleSave,
    };
}
