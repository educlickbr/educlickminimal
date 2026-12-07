import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const { id_programa, id_entidade, id_matricula, escopo_tipo, escopo_id } = getQuery(event)
  const requestedId = typeof id_entidade === 'string' ? id_entidade : undefined
  const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId)

  if (!id_programa || !id_matricula || !escopo_tipo || !escopo_id) {
    throw createError({ statusCode: 400, message: 'id_programa, id_matricula, escopo_tipo e escopo_id são obrigatórios' })
  }

  const { data, error } = await (client.rpc as any)('lms_get_conteudos_do_aluno', {
    p_id_programa: id_programa,
    p_id_entidade: idEntidade,
    p_id_matricula: id_matricula,
    p_escopo_tipo: escopo_tipo,
    p_escopo_id: escopo_id,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
