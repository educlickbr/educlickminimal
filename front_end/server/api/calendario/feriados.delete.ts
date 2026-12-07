import { defineEventHandler, readBody } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(event)
  const { id } = body

  if (!id) {
    return { success: false, message: 'ID é obrigatório' }
  }

  const { data, error } = await client.rpc('aca_delete_feriado_calendario', {
    p_id_entidade: idEntidade,
    p_id: id,
  } as any)

  if (error) return { success: false, message: error.message }
  return data as { success: boolean; message?: string }
})
