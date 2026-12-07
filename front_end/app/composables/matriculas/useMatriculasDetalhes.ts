import { ref } from "vue";

export function useMatriculasDetalhes() {
    const modelValue = ref(false);
    const idMatricula = ref("");
    const loading = ref(false);
    const erro = ref("");
    const dados = ref<any>(null);
    const fileLinks = ref<Record<string, string>>({});
    const fileNames = ref<Record<string, string>>({});
    const activeTab = ref(0);

    function fechar() {
        modelValue.value = false;
    }

    function setActiveTab(index: number) {
        activeTab.value = index;
    }

    async function fetchFileUrls(res: any) {
        const idsParaBuscar: { key: string; id_arquivo: string }[] = [];
        for (const pergunta of res.perguntas || []) {
            const pid = pergunta.pergunta_id;
            const entry = res.respostas?.[pid];
            const idArquivo =
                (entry && typeof entry === "object"
                    ? entry.id_arquivo
                    : null) || res.respostas?.[pid + "_id_arquivo"];

            if (idArquivo) {
                idsParaBuscar.push({
                    key: pid,
                    id_arquivo: idArquivo,
                });
            }
        }

        await Promise.all(
            idsParaBuscar.map(async ({ key, id_arquivo }) => {
                try {
                    const signRes = (await $fetch("/api/r2/sign", {
                        params: { id: id_arquivo },
                    })) as any;
                    if (signRes.signedUrl) {
                        fileLinks.value[key] = signRes.signedUrl;
                        fileNames.value[key] = signRes.nomeOriginal || "Arquivo";
                    }
                } catch {
                    // Arquivo indisponível não impede a leitura dos detalhes.
                }
            }),
        );
    }

    async function abrir(id: string) {
        idMatricula.value = id;
        modelValue.value = true;
        loading.value = true;
        erro.value = "";
        dados.value = null;
        fileLinks.value = {};
        fileNames.value = {};
        activeTab.value = 0;

        try {
            const res = (await $fetch("/api/matriculas/detalhes", {
                params: { id_matricula: id },
            })) as any;

            if (!res?.success) {
                erro.value = res?.message || "Erro ao carregar detalhes";
                return;
            }

            dados.value = res;
            await fetchFileUrls(res);
        } catch (error: any) {
            erro.value = error?.message || "Erro ao carregar detalhes";
        } finally {
            loading.value = false;
        }
    }

    function isFileOrFoto(tipo: string) {
        return tipo === "file" || tipo === "foto";
    }

    function formatarResposta(valor: any) {
        if (valor === null || valor === undefined || valor === "") return "—";
        const raw =
            typeof valor === "object" && !Array.isArray(valor)
                ? valor.resposta
                : valor;
        if (raw === null || raw === undefined || raw === "") return "—";
        if (Array.isArray(raw)) {
            return raw.length ? raw.join(", ") : "—";
        }
        return String(raw);
    }

    return {
        modelValue,
        idMatricula,
        loading,
        erro,
        dados,
        fileLinks,
        fileNames,
        activeTab,
        abrir,
        fechar,
        setActiveTab,
        isFileOrFoto,
        formatarResposta,
    };
}

export type MatriculasDetalhesContext = ReturnType<typeof useMatriculasDetalhes>;
