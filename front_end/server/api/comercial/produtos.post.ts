import {
  requireAuthenticatedEntity,
  requireAuthenticatedUserExpandidoId,
} from "../../utils/authenticatedEntity";

export default defineEventHandler(async (event) => {
  const body = await readBody(event);

  const {
    id,
    id_entidade,
    id_programa,
    nome_produto,
    descricao,
    is_ativo,
  } = body;

  if (!id_programa) {
    throw createError({
      statusCode: 400,
      message: "id_programa é obrigatório",
    });
  }

  const { client, idEntidade, user } = await requireAuthenticatedEntity(
    event,
    typeof id_entidade === "string" ? id_entidade : null,
  );
  const userExpandidoId = await requireAuthenticatedUserExpandidoId(client, user);

  const { data, error } = await client.rpc("com_upsert_produto", {
    p_id: id || null,
    p_id_entidade: idEntidade,
    p_id_programa: id_programa,
    p_nome_produto: nome_produto || null,
    p_descricao: descricao || null,
    p_is_ativo: is_ativo !== undefined ? is_ativo : true,
    p_usuario_id: userExpandidoId,
  } as any);

  if (error) throw createError({ statusCode: 500, message: error.message });
  return data;
});
