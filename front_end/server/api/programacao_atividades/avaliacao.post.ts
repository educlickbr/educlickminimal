import { requireProgramacaoMutation } from '../../utils/programacaoAtividadesAuth'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const { client, idEntidade, userExpandidoId } = await requireProgramacaoMutation(event, body?.id_entidade)

  const { data, error } = await (client.rpc as any)('lms_upsert_avaliacao_completa', {
    p_id_conteudo: body.id_conteudo,
    p_id_entidade: idEntidade,
    p_nome: body.nome || null,
    p_descricao: body.descricao || null,
    p_ordem_perguntas: body.ordem_perguntas || 'fixa',
    p_ambiente_seguro: !!body.ambiente_seguro,
    p_autoavaliacao: !!body.autoavaliacao,
    p_perguntas: body.perguntas || [],
    p_usuario_id: userExpandidoId,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
