import { requireAuthenticatedEntity, requireAuthenticatedUserExpandidoId } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const { id_submissao, tipo, id_entidade } = getQuery(event)

  if (!id_submissao || !tipo) {
    throw createError({ statusCode: 400, message: 'id_submissao e tipo são obrigatórios' })
  }
  if (tipo !== 'atividade' && tipo !== 'avaliacao') {
    throw createError({ statusCode: 400, message: 'tipo de submissão inválido' })
  }

  const requestedId = typeof id_entidade === 'string' ? id_entidade : undefined
  const { client, user, idEntidade } = await requireAuthenticatedEntity(event, requestedId)
  const userExpandidoId = await requireAuthenticatedUserExpandidoId(client, user)

  const { data, error } = await (client.rpc as any)('lms_get_entrega_detalhe', {
    p_id_submissao: id_submissao,
    p_tipo: tipo,
    p_id_entidade: idEntidade,
    p_id_usuario: userExpandidoId,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
