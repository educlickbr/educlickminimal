import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * POST /api/docentes/gerar-convite
 * Body: { id_entidade, email? }
 *
 * Gera um link único de autocadastro para docente.
 * O webhook é disparado separadamente pelo componente
 * via POST /api/docentes/enviar-convite.
 */
export default defineEventHandler(async (event) => {
    const body = await readBody(event);
    const auth = event.context.user;
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof body.id_entidade === "string" ? body.id_entidade : null,
    );

    const { data, error } = await client.rpc("aca_gerar_convite_docente", {
        p_id_entidade: idEntidade,
        p_email: body.email || null,
        p_criado_por: auth?.id || null,
    } as any);

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
