import { defineEventHandler, readBody } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const requestedId = typeof body?.id_entidade === 'string' ? body.id_entidade : null
  const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId)
  const { id, data, nome, recorrente_anual } = body

  // Log para depuração caso precise
  // console.log('Feriado Payload:', body)

  if (!data || !nome) {
    return { success: false, message: 'Data e nome são obrigatórios' }
  }

  const { data: result, error } = await client.rpc('aca_upsert_feriado_calendario', {
    p_id_entidade: idEntidade,
    p_data: data,
    p_nome: nome,
    p_recorrente_anual: !!recorrente_anual,
    p_id: id || null,
  } as any)

  if (error) return { success: false, message: error.message }
  return result as { success: boolean; item?: any; message?: string }
})
