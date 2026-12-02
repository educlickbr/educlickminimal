import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/matriculas/detalhes?id_matricula=UUID
 *
 * O detalhe usa uma única RPC autenticada. O BFF não acessa tabelas de
 * negócio diretamente e a identidade do aluno continua sendo
 * user_expandido.id.
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const idMatricula =
        typeof query.id_matricula === "string" ? query.id_matricula : null;

    if (!idMatricula) {
        throw createError({
            statusCode: 400,
            message: "id_matricula é obrigatório",
        });
    }

    const { client } = await requireAuthenticatedEntity(event);
    const { data, error } = await (client.rpc as any)(
        "aca_get_matricula_detalhes_admin",
        { p_id_matricula: idMatricula },
    );

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    if (!data?.success) {
        throw createError({
            statusCode: 404,
            message: data?.message || "Matrícula não encontrada",
        });
    }

    return data;
});
