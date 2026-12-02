import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * POST /api/docentes/docentes
 * Body: { id_entidade, id_user_expandido }
 *
 * Cria ou reativa um docente.
 */
export default defineEventHandler(async (event) => {
    const body = await readBody(event);
    const auth = event.context.user;
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof body.id_entidade === "string" ? body.id_entidade : null,
    );

    const { data, error } = await client.rpc("aca_upsert_docente", {
        p_id_entidade: idEntidade,
        p_id_user_expandido: body.id_user_expandido,
        p_criado_por: auth?.id || null,
    } as any);

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
