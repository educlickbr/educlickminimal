import { serverSupabaseClient, serverSupabaseUser } from "#supabase/server";

/**
 * GET /api/public/verificar-inscricoes
 *
 * Retorna os IDs dos editais onde o email já está inscrito.
 */
export default defineEventHandler(async (event) => {
    const client = await serverSupabaseClient(event);
    const user = await serverSupabaseUser(event);
    if (!user) throw createError({ statusCode: 401, message: "Autenticação necessária." });

    const { data, error } = await (client as any).rpc("aca_get_minhas_inscricoes_publicas");
    if (error) throw createError({ statusCode: 500, message: "Não foi possível verificar suas inscrições." });
    return data || { success: true, ids: [], inscricoes: {} };
});
