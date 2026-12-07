import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/comercial/produtos-dashboard
 *
 * Retorna indicadores agregados de produtos e ofertas comerciais,
 * distribuição por programa e catálogo para exportação PDF.
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const { data, error } = await (client as any).rpc(
        "com_get_produtos_dashboard",
        {
            p_id_entidade: idEntidade,
        },
    );

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
