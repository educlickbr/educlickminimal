import { requireAuthenticatedEntity, requireAuthenticatedUserExpandidoId } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  if (body?.tipo !== 'atividade' && body?.tipo !== 'avaliacao') {
    throw createError({ statusCode: 400, message: 'tipo de submissão inválido' })
  }
  if (!body?.id_submissao) {
    throw createError({ statusCode: 400, message: 'id_submissao é obrigatório' })
  }

  const requestedId = typeof body?.id_entidade === 'string' ? body.id_entidade : undefined
  const { client, user, idEntidade } = await requireAuthenticatedEntity(event, requestedId)
  const userExpandidoId = await requireAuthenticatedUserExpandidoId(client, user)

  const { data, error } = await (client.rpc as any)('lms_salvar_correcao', {
    p_tipo: body.tipo,
    p_id_submissao: body.id_submissao,
    p_nota: body.nota ?? null,
    p_comentario: body.comentario || null,
    p_id_entidade: idEntidade,
    p_id_usuario: userExpandidoId,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  if (data?.success === false) {
    throw createError({ statusCode: 400, statusMessage: data.message || 'Erro' })
  }

  return data
})
