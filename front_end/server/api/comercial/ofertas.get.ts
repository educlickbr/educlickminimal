import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)

  const requestedId = typeof query.id_entidade === 'string' ? query.id_entidade : undefined
  const id_produto = typeof query.id_produto === 'string' ? query.id_produto : undefined
  const page = parseInt(query.page as string) || 1
  const limit = parseInt(query.limit as string) || 50

  const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId)

  const { data, error } = await client.rpc('com_get_ofertas', {
    p_id_entidade: idEntidade,
    p_id_produto: id_produto || null,
    p_pagina: page,
    p_limite: limit,
  } as any)

  if (error) throw createError({ statusCode: 500, message: error.message })
  return data
})
