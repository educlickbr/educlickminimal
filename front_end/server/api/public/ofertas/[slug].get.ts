import { serverSupabaseClient } from "#supabase/server";
import { resolvePublicCatalogEntity } from "../../../utils/publicCatalogEntity";

export default defineEventHandler(async (event) => {
  const client = await serverSupabaseClient(event);
  const slug = getRouterParam(event, "slug");

  if (!slug) {
    throw createError({ statusCode: 400, message: "slug é obrigatório" });
  }

  // A entidade não vem da query: a fonte de verdade é o domínio resolvido
  // no servidor. Callers antigos podem manter a query, mas ela é ignorada.
  const id_entidade = await resolvePublicCatalogEntity(event);

  const { data, error } = await client.rpc("com_get_oferta_por_slug", {
    p_slug: slug,
    p_id_entidade: id_entidade || null,
  } as any);

  if (error) throw createError({ statusCode: 500, message: error.message });
  return data;
});
