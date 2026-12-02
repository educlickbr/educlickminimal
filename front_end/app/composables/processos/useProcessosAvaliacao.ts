import { ref } from "vue";

export interface InscricaoAvaliacao {
  nome_completo?: string;
  nome_display?: string;
  status_dados?: string;
  status_documentacao?: string;
  status_candidatura?: string;
}

export function useProcessosAvaliacao(deps: {
  onAvaliado: (dados: {
    idInscricao: string;
    campo: string;
    valor: string;
  }) => void;
}) {
  const modelValue = ref(false);
  const idInscricao = ref("");
  const inscricaoData = ref<InscricaoAvaliacao>({});
  const loading = ref(false);
  const statusDados = ref("pendente");
  const statusDocumentacao = ref("pendente");
  const statusCandidatura = ref("pendente");

  function abrir(id: string, dados: InscricaoAvaliacao) {
    idInscricao.value = id;
    inscricaoData.value = dados;
    statusDados.value = dados.status_dados || "pendente";
    statusDocumentacao.value = dados.status_documentacao || "pendente";
    statusCandidatura.value = dados.status_candidatura || "pendente";
    modelValue.value = true;
  }

  function fechar() {
    modelValue.value = false;
  }

  async function avaliar(campo: string, valor: string) {
    loading.value = true;
    try {
      const res = (await $fetch("/api/processos/avaliar", {
        method: "POST",
        body: { id_inscricao: idInscricao.value, campo, valor },
      })) as any;

      if (!res?.success) return;

      if (campo === "status_dados") statusDados.value = valor;
      if (campo === "status_documentacao") statusDocumentacao.value = valor;
      if (campo === "status_candidatura") statusCandidatura.value = valor;
      deps.onAvaliado({
        idInscricao: idInscricao.value,
        campo,
        valor,
      });
    } catch (error) {
      console.error("Erro ao avaliar inscrição:", error);
    } finally {
      loading.value = false;
    }
  }

  function toggleStatus(campo: string, atual: string) {
    const proximo = atual === "aprovado" ? "pendente" : "aprovado";
    void avaliar(campo, proximo);
  }

  return {
    modelValue,
    idInscricao,
    inscricaoData,
    loading,
    statusDados,
    statusDocumentacao,
    statusCandidatura,
    abrir,
    fechar,
    avaliar,
    toggleStatus,
  };
}

export type ProcessosAvaliacaoContext = ReturnType<typeof useProcessosAvaliacao>;
