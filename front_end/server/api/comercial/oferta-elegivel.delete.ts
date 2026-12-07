import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)

  const { id, id_entidade } = body

  if (!id) {
    throw createError({ statusCode: 400, message: 'id é obrigatório' })
  }

  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof id_entidade === 'string' ? id_entidade : null,
  )

  const { data, error } = await client.rpc('com_delete_elegivel', {
    p_id: id,
    p_id_entidade: idEntidade,
  } as any)

  if (error) throw createError({ statusCode: 500, message: error.message })
  return data
})
