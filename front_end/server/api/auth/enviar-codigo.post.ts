import { serverSupabaseClient } from "#supabase/server";

/**
 * POST /api/auth/enviar-codigo
 * Body: { id_user_expandido, email, nome }
 *
 * Gera código de verificação e dispara webhook
 * Power Automate para enviar o código por email.
 */
export default defineEventHandler(async (event) => {
    const client = await serverSupabaseClient(event);
    const body = await readBody(event);
    const config = useRuntimeConfig();

    if (!body.id_user_expandido || !body.email) {
        throw createError({ statusCode: 400, message: "Dados incompletos." });
    }

    const requestedEmail = String(body.email).trim().toLowerCase();
    const requestedUserId = String(body.id_user_expandido).trim().toLowerCase();

    // O endpoint é público durante o onboarding. Confirma a relação
    // e-mail -> user_expandido antes de gerar/entregar um código.
    const { data: onboarding, error: onboardingError } = await (client as any).rpc(
        "auth_verificar_email",
        { p_email: requestedEmail },
    );

    if (
        onboardingError ||
        !onboarding?.pode_criar_conta ||
        String(onboarding.id_user_expandido || "").toLowerCase() !== requestedUserId
    ) {
        throw createError({
            statusCode: 403,
            message: "O e-mail não corresponde a um pré-cadastro disponível.",
        });
    }

    // Gera código
    const { data, error } = await (client as any).rpc("aca_gerar_codigo_verificacao", {
        p_id_user_expandido: body.id_user_expandido,
    });

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    const rpcResult = data as any;

    if (!rpcResult?.codigo) {
        throw createError({
            statusCode: 500,
            message: "Não foi possível gerar o código de verificação.",
        });
    }

    // Dispara o webhook e aguarda a entrega antes de responder.
    const webhookUrl = config.powerAutomateTokenCadastro;
    if (!webhookUrl) {
        throw createError({
            statusCode: 500,
            message: "Serviço de envio de código não configurado.",
        });
    }

    try {
        await $fetch(webhookUrl, {
            method: "POST",
            body: {
                email: body.email,
                nome: body.nome || "",
                codigo: rpcResult.codigo,
            },
        });
    } catch (err: any) {
        console.error("[Power Automate] Falha webhook token:", err);
        throw createError({
            statusCode: 502,
            message: "Não foi possível enviar o código de verificação.",
            cause: err,
        });
    }

    return { success: true, message: "Código enviado para o email." };
});
