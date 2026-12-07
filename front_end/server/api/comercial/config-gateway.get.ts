import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const requestedId = typeof query.id_entidade === 'string' ? query.id_entidade : null
  const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId)

  const { data, error } = await (client.rpc as any)(
    'com_get_config_gateway_admin',
    { p_id_entidade: idEntidade },
  )

  if (error) {
    throw createError({ statusCode: 500, message: error.message })
  }

  return data || { success: true, data: null }
})
