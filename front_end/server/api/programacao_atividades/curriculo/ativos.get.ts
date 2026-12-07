import { requireProgramacaoEntity } from '../../../utils/programacaoAtividadesAuth'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const id_programa = query.id_programa as string
  const id_entidade = query.id_entidade as string

  if (!id_programa || !id_entidade) {
    throw createError({ statusCode: 400, message: 'id_programa e id_entidade são obrigatórios' })
  }

  const { client, idEntidade } = await requireProgramacaoEntity(event, id_entidade)
  const { data, error } = await (client.rpc as any)('lms_list_curriculo_ativos', {
    p_id_programa: id_programa,
    p_id_entidade: idEntidade,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data || { itens: [] }
})
