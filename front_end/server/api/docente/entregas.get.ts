import { requireAuthenticatedEntity, requireAuthenticatedUserExpandidoId } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const { id_conteudo, id_entidade } = getQuery(event)

  if (!id_conteudo) {
    throw createError({ statusCode: 400, message: 'id_conteudo é obrigatório' })
  }

  const requestedId = typeof id_entidade === 'string' ? id_entidade : undefined
  const { client, user, idEntidade } = await requireAuthenticatedEntity(event, requestedId)
  const userExpandidoId = await requireAuthenticatedUserExpandidoId(client, user)

  const { data, error } = await (client.rpc as any)('lms_list_entregas_conteudo', {
    p_id_conteudo: id_conteudo,
    p_id_entidade: idEntidade,
    p_id_usuario: userExpandidoId,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
