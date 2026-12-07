import {
  requireAuthenticatedEntity,
  requireAuthenticatedUserExpandidoId,
} from "../../utils/authenticatedEntity";

export default defineEventHandler(async (event) => {
  const body = await readBody(event);

  const { id, id_entidade, id_oferta, cpf, email, expirado_em } =
    body;

  if (!id_oferta || !cpf) {
    throw createError({
      statusCode: 400,
      message: "id_oferta e cpf são obrigatórios",
    });
  }

  const { client, idEntidade, user } = await requireAuthenticatedEntity(
    event,
    typeof id_entidade === "string" ? id_entidade : null,
  );
  const userExpandidoId = await requireAuthenticatedUserExpandidoId(client, user);

  const { data, error } = await client.rpc("com_upsert_elegivel", {
    p_id: id || null,
    p_id_entidade: idEntidade,
    p_id_oferta: id_oferta,
    p_cpf: cpf,
    p_email: email || null,
    p_expirado_em: expirado_em || null,
    p_usuario_id: userExpandidoId,
  } as any);

  if (error) throw createError({ statusCode: 500, message: error.message });
  return data;
});
