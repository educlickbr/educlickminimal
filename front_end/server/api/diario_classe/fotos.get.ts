import { defineEventHandler, getQuery } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )

  const idCiclo = typeof query.id_ciclo === 'string' ? query.id_ciclo.trim() : ''
  const dataAula = typeof query.data_aula === 'string' ? query.data_aula.trim() : ''

  if (!idCiclo || !/^\d{4}-\d{2}-\d{2}$/.test(dataAula)) {
    return {
      success: false,
      message: 'id_ciclo e data_aula (AAAA-MM-DD) são obrigatórios',
    }
  }

  const { data, error } = await (client.rpc as any)('aca_get_diario_fotos', {
    p_id_entidade: idEntidade,
    p_id_ciclo: idCiclo,
    p_data_aula: dataAula,
  })

  if (error) return { success: false, message: error.message }
  return data
})
