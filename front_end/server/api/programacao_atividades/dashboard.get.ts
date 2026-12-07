import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/programacao_atividades/dashboard?id_programa=UUID
 *
 * Retorna panorama agregado de Programação de Atividades
 * (conteúdos por tipo, blocos, distribuições blueprint, regras operacionais
 * e catálogo de conteúdos para PDF).
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const idPrograma =
        typeof query.id_programa === "string" && query.id_programa.trim()
            ? query.id_programa.trim()
            : null;

    const { data, error } = await (client as any).rpc(
        "aca_get_programacao_dashboard",
        {
            p_id_entidade: idEntidade,
            p_id_programa: idPrograma,
        },
    );

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
