import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * DELETE /api/docentes/editais?id=X&id_entidade=Y
 *
 * Exclui um edital.
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const { data, error } = await client.rpc("aca_delete_edital_docente", {
        p_id: query.id as string,
        p_id_entidade: idEntidade,
    } as any);

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
