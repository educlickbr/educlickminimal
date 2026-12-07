import { requireProgramacaoEntity } from '../../utils/programacaoAtividadesAuth'

export default defineEventHandler(async (event) => {
  const { id_entidade, page, limit, busca, tipo, criado_por } = getQuery(event)

  if (!id_entidade) {
    throw createError({ statusCode: 400, message: 'id_entidade é obrigatório' })
  }

  const { client, idEntidade } = await requireProgramacaoEntity(event, String(id_entidade))
  const { data, error } = await (client.rpc as any)('lms_list_conteudos', {
    p_id_entidade: idEntidade,
    p_pagina: Number(page) || 1,
    p_limite: Number(limit) || 20,
    p_busca: busca || null,
    p_tipo: tipo || null,
    p_criado_por: criado_por || null,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
