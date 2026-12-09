import { serverSupabaseClient, serverSupabaseUser } from "#supabase/server";

/**
 * POST /api/auth/vincular-conta
 * Body: { id_user_expandido?, id_user?, email, nome? }
 *
 * Após o signUp, vincula o auth user ao user_expandido
 * e atribui papel automaticamente (docente, estudante ou candidato).
 * Pré-condição: o signUp precisa devolver uma sessão authenticated;
 * com confirmação de email ativa, o fluxo deve aguardar essa confirmação.
 *
 * O auth_id é sempre derivado da sessão no servidor. O id_user do
 * corpo, quando enviado, existe apenas como confirmação do contrato.
 */
export default defineEventHandler(async (event) => {
    const client = await serverSupabaseClient(event);
    const user = await serverSupabaseUser(event);
    const body = (await readBody(event)) as {
        id_user_expandido?: string;
        id_user?: string;
        email?: string;
        nome?: string;
    } | null;
    const config = useRuntimeConfig();

    if (!user) {
        throw createError({ statusCode: 401, message: "Sessão autenticada obrigatória." });
    }

    const sessionEmail = user.email?.trim().toLowerCase();
    const requestedEmail = typeof body?.email === "string"
        ? body.email.trim().toLowerCase()
        : undefined;
    const requestedAuthId = body?.id_user == null
        ? undefined
        : String(body.id_user).trim().toLowerCase();

    if (!body || !requestedEmail || !sessionEmail) {
        throw createError({ statusCode: 400, message: "Dados incompletos." });
    }

    if (requestedAuthId && requestedAuthId !== user.id.toLowerCase()) {
        throw createError({
            statusCode: 403,
            message: "O usuário informado não corresponde à sessão autenticada.",
        });
    }

    if (requestedEmail !== sessionEmail) {
        throw createError({
            statusCode: 403,
            message: "O email informado não corresponde à sessão autenticada.",
        });
    }

    const idUser = user.id;
    let idUserExpandido = body.id_user_expandido ? String(body.id_user_expandido) : undefined;

    // Se não veio id_user_expandido, busca ou cria pelo email da sessão
    // via RPC SECURITY DEFINER (bypassa RLS apenas para localizar a pessoa).
    if (!idUserExpandido) {
        const { data: ueId, error: ueError } = await (client as any).rpc(
            "aca_find_or_create_user_expandido",
            { p_email: sessionEmail, p_nome: body.nome || "" }
        );

        if (ueError || !ueId) {
            throw createError({ statusCode: 500, message: "Erro ao localizar usuário." });
        }
        idUserExpandido = String(ueId);
    }

    // 1. Vincula id_user ao user_expandido
    const { data: linkData, error: linkError } = await (client as any).rpc("aca_vincular_auth_user", {
        p_id_user_expandido: idUserExpandido,
        p_id_user: idUser,
    });

    if (linkError || !linkData?.success) {
        throw createError({ statusCode: 500, message: "Erro ao vincular conta." });
    }

    // 2. Determina e atribui papel
    const papelNome = await determinarPapel(client, idUserExpandido);
    if (papelNome) {
        const { data: papelData } = await (client as any)
            .from("user_papeis")
            .select("id")
            .eq("nome", papelNome)
            .single();

        if (papelData?.id) {
            const { data: papelRpcData, error: papelRpcError } = await (client as any).rpc("aca_atribuir_papel_auth", {
                p_id_user: idUser,
                p_id_papel: papelData.id,
            });

            if (papelRpcError || !papelRpcData?.success) {
                throw createError({ statusCode: 500, message: "Erro ao atribuir papel." });
            }
        }
    }

    // 3. Webhook convite
    const conviteWebhook = config.powerAutomateConvite;
    if (conviteWebhook) {
        const { data: ue } = await (client as any)
            .from("user_expandido")
            .select("nome_completo")
            .eq("id", idUserExpandido)
            .single();

        const origin = getRequestProtocol(event) + "://" + getRequestHost(event);

        try {
            await $fetch(conviteWebhook, {
                method: "POST",
                body: {
                    email: sessionEmail,
                    nome: ue?.nome_completo || "",
                    link: `${origin}/auth/login`,
                },
            });
        } catch (err) {
            // A conta já foi vinculada; não desfazemos a operação por falha
            // da notificação, mas aguardamos o webhook para evitar cancelamento
            // prematuro da função serverless.
            console.warn("[Power Automate] Falha webhook convite:", err);
        }
    }

    return {
        success: true,
        message: "Conta vinculada com sucesso!",
        papel: papelNome,
        id_user_expandido: idUserExpandido,
    };
});

async function buscarEntidadeDoUsuario(client: any, idUserExpandido: string): Promise<string | null> {
    const { data: doc } = await (client as any)
        .from("aca_docente")
        .select("id_entidade")
        .eq("id_user_expandido", idUserExpandido)
        .maybeSingle();
    if (doc?.id_entidade) return doc.id_entidade;

    const { data: mat } = await (client as any)
        .from("aca_matricula")
        .select("id_entidade")
        .eq("id_usuario", idUserExpandido)
        .maybeSingle();
    if (mat?.id_entidade) return mat.id_entidade;

    return null;
}

async function determinarPapel(client: any, idUserExpandido: string): Promise<string> {
    const { data: docente } = await (client as any)
        .from("aca_docente")
        .select("id")
        .eq("id_user_expandido", idUserExpandido)
        .maybeSingle();
    if (docente) return "aca_docente";

    const { data: estudante } = await (client as any)
        .from("aca_matricula")
        .select("id")
        .eq("id_usuario", idUserExpandido)
        .maybeSingle();
    if (estudante) return "aca_estudante";

    return "aca_candidato";
}
