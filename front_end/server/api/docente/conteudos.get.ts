import { requireAuthenticatedEntity, requireAuthenticatedUserExpandidoId } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const { id_entidade } = getQuery(event)
  const requestedId = typeof id_entidade === 'string' ? id_entidade : undefined
  const { client, user, idEntidade } = await requireAuthenticatedEntity(event, requestedId)
  const userExpandidoId = await requireAuthenticatedUserExpandidoId(client, user)

  const { data, error } = await (client.rpc as any)('lms_list_conteudos_entregas_docente', {
    p_id_entidade: idEntidade,
    p_id_usuario: userExpandidoId,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
