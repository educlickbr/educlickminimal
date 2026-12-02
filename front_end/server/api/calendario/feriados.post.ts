import { defineEventHandler, readBody } from 'h3'
import {
  requireAuthenticatedEntity,
  requireAuthenticatedUserExpandidoId,
} from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const requestedId = typeof body?.id_entidade === 'string' ? body.id_entidade : null
  const { client, user, idEntidade } = await requireAuthenticatedEntity(event, requestedId)
  const { id, data, nome, recorrente_anual } = body

  // Log para depuração caso precise
  // console.log('Feriado Payload:', body)

  if (!data || !nome) {
    return { success: false, message: 'Data e nome são obrigatórios' }
  }

  const userExpandidoId = await requireAuthenticatedUserExpandidoId(client, user)

  // Preparamos o payload padrão (sem ID para não conflitar no update)
  const payload: any = {
    id_entidade: idEntidade,
    data,
    nome,
    recorrente_anual: !!recorrente_anual,
    is_global: false, // UI created holidays are never global
    modificado_por: userExpandidoId,
    modificado_em: new Date().toISOString()
  }

  if (id) {
    // Modo Edição - Forçamos 'as any' para evitar erro de tipo se a tabela for nova
    const { data: updated, error } = await (client as any)
      .from('aca_feriado')
      .update(payload) 
      .eq('id', id)
      .eq('id_entidade', idEntidade)
      .select()
      .single()

    if (error) return { success: false, message: error.message }
    return { success: true, item: updated }
  } else {
    // Modo Inserção
    payload.criado_por = userExpandidoId
    const { data: inserted, error } = await (client as any)
      .from('aca_feriado')
      .insert(payload)
      .select()
      .single()

    if (error) return { success: false, message: error.message }
    return { success: true, item: inserted }
  }
})
