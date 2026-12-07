import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

export default defineEventHandler(async (event) => {
  const body = await readBody(event);
  const requestedId = typeof body?.id_entidade === "string" ? body.id_entidade : null;
  const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId);

  const { data, error } = await (client.rpc as any)(
    "com_upsert_config_gateway_admin",
    {
      p_id_entidade: idEntidade,
      p_is_sandbox: body?.is_sandbox ?? true,
      p_stripe_account_id: body?.stripe_account_id || null,
    },
  );

  if (error) throw createError({ statusCode: 500, message: error.message });
  return data || { success: false, message: "Configuração não retornada" };
});
