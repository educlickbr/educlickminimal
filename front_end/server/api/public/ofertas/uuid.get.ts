import { serverSupabaseClient } from "#supabase/server";
import { resolvePublicCatalogEntity } from "../../../utils/publicCatalogEntity";

export default defineEventHandler(async (event) => {
  const client = await serverSupabaseClient(event);
  const query = getQuery(event);
  const id_oferta = query.id_oferta as string;

  if (!id_oferta) {
    throw createError({ statusCode: 400, message: "id_oferta é obrigatório" });
  }

  const id_entidade = await resolvePublicCatalogEntity(event);

  const { data, error } = await (client.rpc as any)("com_get_oferta_publica_por_id", {
    p_id_oferta: id_oferta,
    p_id_entidade: id_entidade,
  } as any);

  if (error) throw createError({ statusCode: 500, message: error.message });
  return data;
});
