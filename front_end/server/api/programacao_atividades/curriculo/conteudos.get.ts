import { requireProgramacaoEntity } from '../../../utils/programacaoAtividadesAuth'

export default defineEventHandler(async (event) => {
  const { id_programa, id_entidade, escopo_tipo, escopo_id, incluir_catalogo } = getQuery(event)

  if (!id_programa || !id_entidade || !escopo_tipo || !escopo_id) {
    throw createError({ statusCode: 400, message: 'id_programa, id_entidade, escopo_tipo e escopo_id são obrigatórios' })
  }

  const { client, idEntidade } = await requireProgramacaoEntity(event, String(id_entidade))
  const { data, error } = await (client.rpc as any)('lms_get_curriculo_conteudos', {
    p_id_programa: id_programa,
    p_id_entidade: idEntidade,
    p_escopo_tipo: escopo_tipo,
    p_escopo_id: escopo_id,
    p_incluir_catalogo: incluir_catalogo === 'true' || incluir_catalogo === true,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
