import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/matriculas?id_entidade=UUID
 *
 * Retorna áreas com programas que possuem matrículas.
 * Reusa a mesma RPC de processos (aca_get_areas_para_processos).
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const { data, error } = await client.rpc("aca_get_areas_para_processos", {
        p_id_entidade: idEntidade,
    } as any);

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
