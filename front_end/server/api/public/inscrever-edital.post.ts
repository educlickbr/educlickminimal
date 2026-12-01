import { serverSupabaseClient, serverSupabaseUser } from "#supabase/server";

/**
 * POST /api/public/inscrever-edital
 * Body: { id_edital, id_entidade, respostas }
 *
 * Cria inscrição em edital para docente.
 * A validação de CPF duplicado é feita dentro da RPC.
 */
export default defineEventHandler(async (event) => {
    const client = await serverSupabaseClient(event);
    const user = await serverSupabaseUser(event);
    const body = await readBody(event);

    if (!body.id_edital || !body.id_entidade) {
        throw createError({ statusCode: 400, message: "Dados incompletos." });
    }

    let criadoPor: string | null = null;

    if (user?.id) {
        const { data: atores, error: atorError } = await (client as any)
            .from("user_expandido")
            .select("id")
            .eq("id_user", user.id)
            .limit(2);

        if (atorError) {
            throw createError({
                statusCode: 500,
                message: "Não foi possível resolver a identidade da sessão.",
            });
        }

        if (!atores || atores.length === 0) {
            throw createError({
                statusCode: 409,
                message: "A sessão autenticada não está vinculada a um usuário expandido.",
            });
        }

        if (atores.length > 1) {
            throw createError({
                statusCode: 409,
                message: "A sessão autenticada está vinculada a mais de um usuário expandido.",
            });
        }

        // Este UUID é user_expandido.id. Nunca usamos auth.users.id como
        // criado_por, pois a coluna de auditoria referencia user_expandido.
        criadoPor = atores[0].id;
    }

    // Verifica se o edital existe e está aberto
    // Usa RPC pública (SECURITY DEFINER) para não ser bloqueado por RLS
    const { data: edital } = await (client as any).rpc("aca_get_editais_publicos", {
        p_id_entidade: body.id_entidade,
    });

    const editalResult = edital as any;
    const editalData = (editalResult?.itens || []).find(
        (e: any) => e.id === body.id_edital,
    );

    if (!editalData) {
        throw createError({ statusCode: 404, message: "Edital não encontrado ou período de inscrição encerrado." });
    }

    // Extrai nome e email das respostas (sys-nome, sys-email)
    const respostas = body.respostas || {};
    const nome = respostas["sys-nome"] || "";
    const email = respostas["sys-email"] || "";

    if (!nome || !email) {
        throw createError({ statusCode: 400, message: "Nome e email são obrigatórios." });
    }

    // Chama RPC que valida identidade, edital, período, perguntas e CPF.
    // Para anon, criadoPor permanece null; para sessão autenticada, ele foi
    // resolvido no servidor pela relação user_expandido.id_user = auth.uid().
    const { data, error } = await (client as any).rpc("aca_inscrever_edital_publico", {
        p_id_edital: body.id_edital,
        p_id_entidade: body.id_entidade,
        p_nome: nome,
        p_email: email,
        p_respostas: respostas,
        p_criado_por: criadoPor,
    });

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
