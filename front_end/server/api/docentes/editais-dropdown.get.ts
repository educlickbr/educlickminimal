import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/docentes/editais-dropdown?id_entidade=X
 *
 * Retorna editais para dropdown (na aba Seleção).
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const { data, error } = await client.rpc("aca_get_editais_para_dropdown", {
        p_id_entidade: idEntidade,
    } as any);

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
