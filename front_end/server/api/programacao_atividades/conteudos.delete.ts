import { requireProgramacaoEntity } from '../../utils/programacaoAtividadesAuth'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const { id, id_entidade } = body

  if (!id || !id_entidade) {
    return { success: false, message: 'ID do conteúdo e ID da entidade são obrigatórios' }
  }

  const { client, idEntidade } = await requireProgramacaoEntity(event, id_entidade)
  const { data, error } = await (client.rpc as any)('lms_delete_conteudo', {
    p_id: id,
    p_id_entidade: idEntidade,
  })

  if (error) return { success: false, message: error.message }
  return data
})
