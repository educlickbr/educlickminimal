import { requireProgramacaoMutation } from '../../utils/programacaoAtividadesAuth'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const { client, idEntidade, userExpandidoId } = await requireProgramacaoMutation(event, body?.id_entidade)

  const { data, error } = await (client.rpc as any)('lms_upsert_bloco', {
    p_id: body.id || null,
    p_id_entidade: idEntidade,
    p_titulo: body.titulo,
    p_descricao: body.descricao || null,
    p_cor_ident: body.cor_ident || null,
    p_usuario_id: userExpandidoId,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
