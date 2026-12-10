import { serverSupabaseClient } from "#supabase/server";

/**
 * POST /api/auth/vincular-conta
 * Body: { id_user_expandido?, id_user?, email, nome? }
 *
 * Após o signUp, vincula o auth user ao user_expandido e atribui o papel
 * automaticamente. O onboarding pode chegar como anon: a RPC pública
 * valida o auth.users, o email e a confirmação do código no banco.
 */
export default defineEventHandler(async (event) => {
    const client = await serverSupabaseClient(event);
    const body = (await readBody(event)) as {
        id_user_expandido?: string;
        id_user?: string;
        email?: string;
        nome?: string;
    } | null;
    const config = useRuntimeConfig();

    const requestedEmail = typeof body?.email === "string"
        ? body.email.trim().toLowerCase()
        : undefined;
    const requestedAuthId = body?.id_user == null
        ? undefined
        : String(body.id_user).trim().toLowerCase();

    if (!body || !requestedAuthId || !requestedEmail) {
        throw createError({ statusCode: 400, message: "Dados incompletos." });
    }

    const { data: linkData, error: linkError } = await (client as any).rpc(
        "aca_vincular_auth_user_public",
        {
            p_id_user_expandido: body.id_user_expandido
                ? String(body.id_user_expandido)
                : null,
            p_id_user: requestedAuthId,
            p_email: requestedEmail,
            p_nome: body.nome || null,
        },
    );

    if (linkError || !linkData?.success) {
        throw createError({
            statusCode: 422,
            message: linkError?.message || linkData?.message || "Erro ao vincular conta.",
        });
    }

    // A notificação continua sendo opcional; o vínculo já foi concluído
    // atomicamente pela RPC antes de disparar o email complementar.
    const conviteWebhook = config.powerAutomateConvite;
    if (conviteWebhook) {
        try {
            await $fetch(conviteWebhook, {
                method: "POST",
                body: {
                    email: requestedEmail,
                    nome: body.nome || "",
                    link: `${getRequestProtocol(event)}://${getRequestHost(event)}/auth/login`,
                },
            });
        } catch (err) {
            console.warn("[Power Automate] Falha webhook convite:", err);
        }
    }

    return {
        success: true,
        message: "Conta vinculada com sucesso!",
        papel: linkData.papel,
        id_user_expandido: linkData.id_user_expandido,
    };
});
