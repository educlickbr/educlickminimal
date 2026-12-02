/**
 * Contrato HTTP do cadastro/edição de docentes.
 * O modal mantém somente estado efêmero de formulário; chamadas externas
 * ficam concentradas neste composable.
 */
export function useDocentesCadastroApi() {
    async function buscarCep(cep: string) {
        return await $fetch(`https://viacep.com.br/ws/${cep}/json/`);
    }

    async function atualizarDados(body: Record<string, unknown>) {
        return await $fetch("/api/docentes/atualizar-dados", {
            method: "POST",
            body,
        });
    }

    async function cadastrarCompleto(body: Record<string, unknown>) {
        return await $fetch("/api/docentes/cadastro-completo", {
            method: "POST",
            body,
        });
    }

    async function buscarDetalhes(id: string) {
        return await $fetch("/api/docentes/docente-detalhes", {
            params: { id },
        });
    }

    return {
        buscarCep,
        atualizarDados,
        cadastrarCompleto,
        buscarDetalhes,
    };
}
