import { readBody } from 'h3'
import { requireAuthenticatedEntity } from '../../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  if (!body?.id_ciclo || !body?.nome || !body?.data_inicio || !body?.data_fim) {
    throw createError({ statusCode: 400, message: 'Ciclo, nome e datas são obrigatórios' })
  }
  const { client, idEntidade } = await requireAuthenticatedEntity(event, body.id_entidade)
  const { data, error } = await (client.rpc as any)('aca_salvar_ciclo_etapa', {
    p_id_entidade: idEntidade, p_id_ciclo: body.id_ciclo, p_nome: body.nome,
    p_data_inicio: body.data_inicio, p_data_fim: body.data_fim, p_id: body.id || null,
    p_descricao: body.descricao ?? null, p_ordem: body.ordem ?? 0, p_ativo: body.ativo ?? true,
  })
  if (error) throw createError({ statusCode: 400, message: error.message })
  return data
})
