import { ref } from "vue";

export interface MatriculaAcaoData {
    nome_completo?: string;
    programa_descricao?: string;
}

export function useMatriculasAcoes(deps: {
    onInativada: (idMatricula: string) => void;
}) {
    const modelValue = ref(false);
    const idMatricula = ref("");
    const matriculaData = ref<MatriculaAcaoData>({});
    const loading = ref(false);
    const erro = ref("");

    function abrir(id: string, dados: MatriculaAcaoData) {
        idMatricula.value = id;
        matriculaData.value = dados;
        erro.value = "";
        modelValue.value = true;
    }

    function fechar() {
        if (!loading.value) modelValue.value = false;
    }

    async function confirmarInativacao() {
        loading.value = true;
        erro.value = "";
        try {
            const res = (await $fetch("/api/matriculas/inativar", {
                method: "POST",
                body: { id: idMatricula.value, status: "inativa" },
            })) as any;

            if (!res?.success) {
                erro.value = res?.message || "Erro ao inativar matrícula";
                return;
            }

            deps.onInativada(idMatricula.value);
            modelValue.value = false;
        } catch (error: any) {
            erro.value = error?.message || "Erro ao inativar matrícula";
        } finally {
            loading.value = false;
        }
    }

    return {
        modelValue,
        idMatricula,
        matriculaData,
        loading,
        erro,
        abrir,
        fechar,
        confirmarInativacao,
    };
}

export type MatriculasAcoesContext = ReturnType<typeof useMatriculasAcoes>;
