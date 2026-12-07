import { defineEventHandler, getQuery } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )
  const anoRaw = typeof query.ano === 'string' ? Number(query.ano) : null
  const ano = Number.isInteger(anoRaw) ? anoRaw : null

  const { data, error } = await client.rpc('aca_get_feriados_calendario', {
    p_id_entidade: idEntidade,
    p_ano: ano,
  } as any)

  if (error) return { success: false, message: error.message }
  return data as { success: boolean; itens?: any[]; message?: string }
})
