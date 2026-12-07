import { defineEventHandler, getQuery } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)

  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )
  const id_ciclo = query.id_ciclo as string

  try {
    const { data, error } = await client.rpc('aca_get_opcoes_aula', {
      p_id_entidade: idEntidade,
      p_id_ciclo: id_ciclo || null,
    } as any)

    if (error) throw error
    return data as {
      success: boolean
      componentes?: any[]
      docentes?: any[]
      atribuicoes?: any[]
      message?: string
    }
  } catch (error: any) {
    return { success: false, message: error.message }
  }
})
