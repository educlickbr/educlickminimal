import { requireAuthenticatedEntity, requireAuthenticatedUserExpandidoId } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)

  const requestedId = typeof query.id_entidade === 'string' ? query.id_entidade : undefined
  const status = typeof query.status === 'string' ? query.status : undefined
  const page = parseInt(query.page as string) || 1
  const limit = parseInt(query.limit as string) || 20

  const { client, user, idEntidade } = await requireAuthenticatedEntity(event, requestedId)
  const id_usuario = await requireAuthenticatedUserExpandidoId(client, user)

  const { data, error } = await client.rpc('com_get_pedidos', {
    p_id_entidade: idEntidade,
    p_id_usuario: id_usuario,
    p_status: status || null,
    p_pagina: page,
    p_limite: limit,
  } as any)

  if (error) throw createError({ statusCode: 500, message: error.message })
  return data
})
