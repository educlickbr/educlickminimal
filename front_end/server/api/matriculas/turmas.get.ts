import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/matriculas/turmas?id_entidade=UUID
 *
 * Retorna turmas (ciclos) disponíveis para o filtro da página de matrículas.
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const { data, error } = await client.rpc(
        "aca_get_turmas_para_matriculas",
        {
            p_id_entidade: idEntidade,
        } as any,
    );

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
