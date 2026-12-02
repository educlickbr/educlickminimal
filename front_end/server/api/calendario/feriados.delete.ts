import { defineEventHandler, readBody } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(event)
  const { id } = body

  if (!id) {
    return { success: false, message: 'ID é obrigatório' }
  }

  const { error } = await client
    .from('aca_feriado')
    .delete()
    .eq('id', id)
    .eq('id_entidade', idEntidade)

  if (error) return { success: false, message: error.message }
  return { success: true, message: 'Feriado excluído com sucesso' }
})
