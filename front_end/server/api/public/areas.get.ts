import { defineEventHandler } from 'h3'
import { serverSupabaseClient } from '#supabase/server'
import { resolvePublicCatalogEntity } from '../../utils/publicCatalogEntity'

export default defineEventHandler(async (event) => {
  const client = await serverSupabaseClient(event)
  const id_entidade = await resolvePublicCatalogEntity(event)

  const { data, error } = await client.rpc('aca_get_areas_publicas', {
    p_id_entidade: id_entidade
  } as any)

  if (error) throw createError({ statusCode: 500, message: 'Erro ao carregar áreas públicas' })
  
  return { success: true, itens: data }
})
