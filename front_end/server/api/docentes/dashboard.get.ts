import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/docentes/dashboard
 *
 * Retorna indicadores do corpo docente, distribuição por componente
 * e lista completa de docentes para geração de PDF de contatos.
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const { data, error } = await (client as any).rpc("aca_get_docentes_dashboard", {
        p_id_entidade: idEntidade,
    });

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
