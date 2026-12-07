import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const { id_programa, id_entidade } = getQuery(event)
  const requestedId = typeof id_entidade === 'string' ? id_entidade : undefined
  const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId)

  if (!id_programa) {
    throw createError({ statusCode: 400, message: 'id_programa é obrigatório' })
  }

  // Reusa a mesma RPC de estrutura do Currículo (não expõe dados sensíveis)
  const { data, error } = await (client.rpc as any)('lms_get_curriculo_estrutura', {
    p_id_programa: id_programa,
    p_id_entidade: idEntidade,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
