import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/processos/detalhes?id_inscricao=UUID
 *
 * The vertical is served by one authenticated RPC. The BFF does not query
 * business tables directly and the RPC keeps user identity on user_expandido.
 */
export default defineEventHandler(async (event) => {
  const query = getQuery(event);
  const idInscricao =
    typeof query.id_inscricao === "string" ? query.id_inscricao : null;

  if (!idInscricao) {
    throw createError({
      statusCode: 400,
      message: "id_inscricao é obrigatório",
    });
  }

  const { client } = await requireAuthenticatedEntity(event);
  const { data, error } = await (client.rpc as any)(
    "aca_get_inscricao_detalhes_admin",
    { p_id_inscricao: idInscricao },
  );

  if (error) {
    throw createError({ statusCode: 500, message: error.message });
  }

  if (!data?.success) {
    throw createError({
      statusCode: 404,
      message: data?.message || "Inscrição não encontrada",
    });
  }

  return data;
});
