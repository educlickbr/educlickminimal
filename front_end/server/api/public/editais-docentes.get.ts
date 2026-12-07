import { serverSupabaseClient } from "#supabase/server";
import { resolvePublicCatalogEntity } from "../../utils/publicCatalogEntity";

/**
 * GET /api/public/editais-docentes
 *
 * Retorna editais ativos para a página pública (filtra só os ativos e com data_fim >= now).
 */
export default defineEventHandler(async (event) => {
    const client = await serverSupabaseClient(event);
    const id_entidade = await resolvePublicCatalogEntity(event, { publicOnly: true });

    const { data, error } = await client.rpc("aca_get_editais_publicos", {
        p_id_entidade: id_entidade,
    } as any);

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    const result = data as any;
    return { success: true, itens: result?.itens || [] };
});
