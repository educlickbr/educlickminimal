import { requireProgramacaoMutation } from '../../utils/programacaoAtividadesAuth'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const { client, idEntidade, userExpandidoId } = await requireProgramacaoMutation(event, body?.id_entidade)

  const { data, error } = await (client.rpc as any)('lms_upsert_conteudo', {
    p_id: body.id || null,
    p_id_entidade: idEntidade,
    p_tipo: body.tipo,
    p_titulo: body.titulo,
    p_descricao: body.descricao || null,
    p_id_arquivo: body.id_arquivo || null,
    p_url: body.url || null,
    p_usuario_id: userExpandidoId,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
