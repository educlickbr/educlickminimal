import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * POST /api/docentes/enviar-convite
 * Body: { email, nome, link, token }
 *
 * Dispara webhook do Power Automate para enviar o link
 * de autocadastro por email. Apenas envia — não marca
 * nada no banco (isso é para o Fluxo B futuro).
 *
 * O convite é marcado como usado quando o docente
 * completa o cadastro (RPC aca_completar_cadastro_docente).
 */
export default defineEventHandler(async (event) => {
    await requireAuthenticatedEntity(event);
    const body = await readBody(event);
    const config = useRuntimeConfig();

    if (!body.email) {
        throw createError({
            statusCode: 400,
            message: "email é obrigatório.",
        });
    }

    // Dispara o webhook e aguarda a entrega antes de responder.
    const webhookUrl = config.powerAutomateLinkWebhook;
    if (!webhookUrl) {
        throw createError({
            statusCode: 500,
            message: "Serviço de convites não configurado.",
        });
    }

    try {
        await $fetch(webhookUrl, {
            method: "POST",
            body: {
                email: body.email,
                nome: body.nome || "",
                link: body.link,
                token: body.token,
            },
        });
    } catch (err: any) {
        console.error("[Power Automate] Falha ao disparar webhook:", err);
        throw createError({
            statusCode: 502,
            message: "Não foi possível enviar o convite.",
            cause: err,
        });
    }

    return { success: true };
});
