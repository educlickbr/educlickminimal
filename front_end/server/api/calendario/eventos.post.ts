import { defineEventHandler, readBody } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const requestedId = typeof body?.id_entidade === 'string' ? body.id_entidade : null
  const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId)
  const { id, data_inicio, data_fim, nome_evento, descricao, sobrescrever_calendario } = body

  if (!data_inicio || !nome_evento) {
    return { success: false, message: 'Data de início e nome do evento são obrigatórios' }
  }

  const { data: result, error } = await client.rpc('aca_upsert_evento_calendario', {
    p_id_entidade: idEntidade,
    p_data_inicio: data_inicio,
    p_data_fim: data_fim || null,
    p_nome_evento: nome_evento,
    p_descricao: descricao || null,
    p_sobrescrever_calendario: !!sobrescrever_calendario,
    p_id: id || null,
  } as any)

  if (error) return { success: false, message: error.message }
  return result as { success: boolean; item?: any; message?: string }
})
