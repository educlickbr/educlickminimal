import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/academico_oferta/dashboard
 *
 * Retorna panorama agregado da Oferta Acadêmica:
 * contadores estruturais, distribuição por área/programa e processos abertos.
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const { data, error } = await (client as any).rpc("aca_get_oferta_dashboard", {
        p_id_entidade: idEntidade,
    });

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
