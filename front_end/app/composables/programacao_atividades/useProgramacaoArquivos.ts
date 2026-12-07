type ArquivoUploadOptions = {
  escopo?: string;
  userExpandidoId?: string | null;
  idEntidade?: string | null;
};

/** Operações de arquivo usadas pelos componentes do fluxo LMS. */
export function useProgramacaoArquivos(apiBase = "/api/programacao_atividades/arquivos") {
  async function consultarArquivo(id: string) {
    return (await $fetch(`${apiBase}/sign`, { params: { id } })) as {
      signedUrl?: string;
      nomeOriginal?: string;
    };
  }

  async function obterUrlArquivo(id: string): Promise<string | null> {
    const res = await consultarArquivo(id);
    return res?.signedUrl || null;
  }

  async function obterNomeArquivo(id: string): Promise<string> {
    try {
      const res = await consultarArquivo(id);
      return res?.nomeOriginal || "Arquivo";
    } catch {
      return "Arquivo";
    }
  }

  async function enviarArquivo(file: File, options: ArquivoUploadOptions) {
    // Os metadados antigos continuam aceitos pela interface dos componentes,
    // mas nunca são enviados: o BFF resolve entidade/usuário no servidor.
    void options;
    const formData = new FormData();
    formData.append("file", file);

    return (await $fetch(`${apiBase}/upload`, {
      method: "POST",
      body: formData,
    })) as any;
  }

  async function removerArquivo(id: string, userExpandidoId?: string | null) {
    void userExpandidoId;
    return await $fetch(`${apiBase}/delete`, {
      method: "POST",
      body: { fileId: id },
    });
  }

  return { consultarArquivo, obterUrlArquivo, obterNomeArquivo, enviarArquivo, removerArquivo };
}
