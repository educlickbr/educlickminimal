import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)

  const requestedId = typeof query.id_entidade === 'string' ? query.id_entidade : undefined
  const page = parseInt(query.page as string) || 1
  const limit = parseInt(query.limit as string) || 50
  const id_programa = typeof query.id_programa === 'string' ? query.id_programa : undefined

  const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId)

  const { data, error } = await client.rpc('com_get_produtos', {
    p_id_entidade: idEntidade,
    p_pagina: page,
    p_limite: limit,
    p_id_programa: id_programa || null,
  } as any)

  if (error) throw createError({ statusCode: 500, message: error.message })
  return data
})
