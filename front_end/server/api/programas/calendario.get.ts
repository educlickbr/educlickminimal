import { defineEventHandler, getQuery } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)

  const id_programa = query.id_programa as string
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )

  if (!id_programa) {
    return { success: false, message: 'Faltam parâmetros requeridos (id_entidade, id_programa).' }
  }

  try {
    const { data, error } = await client.rpc('aca_get_calendario_programa_auth', {
      p_id_programa: id_programa,
      p_id_entidade: idEntidade
    }as any)

    if (error) throw error

    // A RPC já retorna { success, itens }
    return data as { success: boolean; itens?: any[]; message?: string }

  } catch (error: any) {
    return { success: false, message: error.message }
  }
})
