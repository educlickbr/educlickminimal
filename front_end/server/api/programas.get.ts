import { defineEventHandler, getQuery } from 'h3'
import { requireAuthenticatedEntity } from '../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)

  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )
  const page = parseInt(query.page as string) || 1
  const limit = parseInt(query.limit as string) || 20
  const search = typeof query.search === 'string' ? query.search : undefined

  const { data, error } = await client.rpc('aca_get_programas_paginado', {
    p_id_entidade: idEntidade,
    p_pagina:      page,
    p_limite:      limit,
    p_busca:       search
  } as any) as any

  if (error) return { success: false, message: error.message }
  return data
})
