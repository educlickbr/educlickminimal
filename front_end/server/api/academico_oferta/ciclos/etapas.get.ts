import { getQuery } from 'h3'
import { requireAuthenticatedEntity } from '../../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const idCiclo = typeof query.id_ciclo === 'string' ? query.id_ciclo : ''
  if (!idCiclo) throw createError({ statusCode: 400, message: 'Ciclo obrigatório' })
  const { client, idEntidade } = await requireAuthenticatedEntity(event, typeof query.id_entidade === 'string' ? query.id_entidade : undefined)
  const { data, error } = await (client.rpc as any)('aca_listar_ciclo_etapas', { p_id_entidade: idEntidade, p_id_ciclo: idCiclo })
  if (error) throw createError({ statusCode: 400, message: error.message })
  return { success: true, itens: data }
})
