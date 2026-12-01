import { serverSupabaseClient } from '#supabase/server'
import { resolvePublicCatalogEntity } from '../../utils/publicCatalogEntity'

export default defineEventHandler(async (event) => {
  const client = await serverSupabaseClient(event)
  const query = getQuery(event)

  const id_entidade = await resolvePublicCatalogEntity(event)
  const id_area = typeof query.id_area === 'string' ? query.id_area : undefined

  const { data, error } = await client.rpc('com_get_ofertas_publicas', {
    p_id_entidade: id_entidade,
    p_id_area: id_area || null,
  } as any)

  if (error) throw createError({ statusCode: 500, message: error.message })
  return data
})
