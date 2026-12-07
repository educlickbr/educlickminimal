import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/calendario-salas/dashboard?start=YYYY-MM-DD&end=YYYY-MM-DD
 *
 * Retorna ocupação das salas, horários ativos, distribuição por turno
 * e agenda de reservas no período para sidebar e exportação PDF.
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const dataInicio =
        typeof query.start === "string" && /^\d{4}-\d{2}-\d{2}$/.test(query.start)
            ? query.start
            : null;
    const dataFim =
        typeof query.end === "string" && /^\d{4}-\d{2}-\d{2}$/.test(query.end)
            ? query.end
            : null;

    const { data, error } = await (client as any).rpc(
        "acd_get_salas_dashboard",
        {
            p_id_entidade: idEntidade,
            p_data_inicio: dataInicio,
            p_data_fim: dataFim,
        },
    );

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
