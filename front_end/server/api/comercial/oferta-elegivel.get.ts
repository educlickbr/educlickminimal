import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)

  const requestedId = typeof query.id_entidade === 'string' ? query.id_entidade : undefined
  const id_oferta = typeof query.id_oferta === 'string' ? query.id_oferta : undefined

  if (!id_oferta) {
    throw createError({ statusCode: 400, message: 'id_oferta é obrigatório' })
  }

  const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId)

  const { data, error } = await client.rpc('com_get_elegiveis', {
    p_id_oferta: id_oferta,
    p_id_entidade: idEntidade,
  } as any)

  if (error) throw createError({ statusCode: 500, message: error.message })
  return data
})
