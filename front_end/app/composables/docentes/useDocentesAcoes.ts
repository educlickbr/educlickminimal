import { ref } from "vue";
import type { UseDocentesListaReturn } from "./useDocentesLista";

/**
 * Ações administrativas da aba de docentes.
 * A aba visual apenas apresenta estado e dispara estas ações.
 */
export function useDocentesAcoes(
    idEntidade: () => string,
    lista: UseDocentesListaReturn,
) {
    const showCodigoModal = ref(false);
    const codigoGerado = ref("");
    const codigoExpira = ref("");
    const codigoDocenteNome = ref("");
    const generatingCodigo = ref(false);
    const codigoError = ref("");

    async function gerarCodigo(docente: any) {
        generatingCodigo.value = true;
        codigoError.value = "";
        codigoDocenteNome.value = docente.nome_completo;
        try {
            const res = (await $fetch("/api/docentes/gerar-codigo", {
                method: "POST",
                body: { id_user_expandido: docente.id_user_expandido },
            })) as any;
            if (res?.success) {
                codigoGerado.value = res.codigo;
                codigoExpira.value = res.expira_em || "30 min";
                showCodigoModal.value = true;
            } else {
                codigoError.value = res?.message || "Erro ao gerar código.";
            }
        } catch (error: any) {
            codigoError.value = error?.message || "Erro ao gerar código.";
        } finally {
            generatingCodigo.value = false;
        }
    }

    const showLinkModal = ref(false);
    const generatedLink = ref("");
    const generatingLink = ref(false);
    const linkError = ref("");
    const linkCopied = ref(false);
    const linkConviteId = ref("");
    const linkEmail = ref("");
    const linkNome = ref("");
    const showLinkForm = ref(false);
    const inviteSent = ref(false);

    const convidando = ref<string | null>(null);

    async function convidarDocente(docente: any) {
        convidando.value = docente.id;
        try {
            await $fetch("/api/docentes/enviar-convite-login", {
                method: "POST",
                body: {
                    id_docente: docente.id,
                    email: docente.email,
                    nome: docente.nome_completo,
                },
            });
        } finally {
            convidando.value = null;
        }
    }

    function gerarLink() {
        linkEmail.value = "";
        linkNome.value = "";
        showLinkForm.value = true;
    }

    async function confirmarGerarLink() {
        generatingLink.value = true;
        linkError.value = "";
        linkCopied.value = false;
        inviteSent.value = false;
        try {
            const res = (await $fetch("/api/docentes/gerar-convite", {
                method: "POST",
                body: {
                    id_entidade: idEntidade(),
                    email: linkEmail.value.trim() || null,
                },
            })) as any;
            if (!res?.success) {
                linkError.value = res?.message || "Erro ao gerar link.";
                return;
            }

            generatedLink.value = `${window.location.origin}/cadastro-docente/${res.token}`;
            linkConviteId.value = res.id;

            if (linkEmail.value.trim()) {
                try {
                    await $fetch("/api/docentes/enviar-convite", {
                        method: "POST",
                        body: {
                            email: linkEmail.value,
                            nome: linkNome.value || "",
                            link: generatedLink.value,
                            token: res.token,
                        },
                    });
                    inviteSent.value = true;
                } catch {
                    // O link continua válido mesmo se o webhook de email falhar.
                }
            }

            showLinkForm.value = false;
            showLinkModal.value = true;
        } catch (error: any) {
            linkError.value = error?.message || "Erro ao gerar link.";
        } finally {
            generatingLink.value = false;
        }
    }

    function copiarLink() {
        if (!generatedLink.value) return;
        void navigator.clipboard.writeText(generatedLink.value);
        linkCopied.value = true;
        setTimeout(() => (linkCopied.value = false), 2000);
    }

    const editandoValor = ref<string | null>(null);
    const editValorInput = ref("");

    function formatarValor(centavos: number | null) {
        if (centavos === null || centavos === undefined) return "—";
        return (centavos / 100).toLocaleString("pt-BR", {
            style: "currency",
            currency: "BRL",
        });
    }

    function iniciarEdicaoValor(docente: any) {
        editandoValor.value = docente.id;
        editValorInput.value = docente.valor_hora_aula
            ? (docente.valor_hora_aula / 100).toFixed(2).replace(".", ",")
            : "";
    }

    async function salvarValor(docenteId: string) {
        const valorStr = editValorInput.value
            .replace(/[^\d,]/g, "")
            .replace(",", ".");
        const valorCentavos = Math.round(parseFloat(valorStr || "0") * 100);
        editandoValor.value = null;

        const res = (await $fetch("/api/docentes/valor-hora-aula", {
            method: "POST",
            body: { id: docenteId, valor: valorCentavos },
        })) as any;
        if (res?.success) {
            const item = lista.docentes.value.find((d: any) => d.id === docenteId);
            if (item) item.valor_hora_aula = valorCentavos;
        }
    }

    return {
        showCodigoModal,
        codigoGerado,
        codigoExpira,
        codigoDocenteNome,
        generatingCodigo,
        codigoError,
        gerarCodigo,
        showLinkModal,
        generatedLink,
        generatingLink,
        linkError,
        linkCopied,
        linkConviteId,
        linkEmail,
        linkNome,
        showLinkForm,
        inviteSent,
        convidando,
        convidarDocente,
        gerarLink,
        confirmarGerarLink,
        copiarLink,
        editandoValor,
        editValorInput,
        formatarValor,
        iniciarEdicaoValor,
        salvarValor,
    };
}

export type UseDocentesAcoesReturn = ReturnType<typeof useDocentesAcoes>;
