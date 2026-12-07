import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/calendario/dashboard?ano=2026&id_programa=UUID
 *
 * Retorna indicadores do calendário acadêmico (aulas no ano, próximos 7d,
 * feriados, eventos, distribuição por programa e listas para PDF).
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const parsedAno = query.ano ? Number(query.ano) : null;
    const ano =
        parsedAno && Number.isInteger(parsedAno) && parsedAno > 2000
            ? parsedAno
            : null;
    const idPrograma =
        typeof query.id_programa === "string" && query.id_programa.trim()
            ? query.id_programa.trim()
            : null;

    const { data, error } = await (client as any).rpc(
        "aca_get_calendario_dashboard",
        {
            p_id_entidade: idEntidade,
            p_ano: ano,
            p_id_programa: idPrograma,
        },
    );

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
