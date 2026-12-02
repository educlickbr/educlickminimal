import { defineEventHandler, readBody } from 'h3'
import {
  requireAuthenticatedEntity,
  requireAuthenticatedUserExpandidoId,
} from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const requestedId = typeof body?.id_entidade === 'string' ? body.id_entidade : null
  const { client, user, idEntidade } = await requireAuthenticatedEntity(event, requestedId)
  const { id, data_inicio, data_fim, nome_evento, descricao, sobrescrever_calendario } = body

  if (!data_inicio || !nome_evento) {
    return { success: false, message: 'Data de início e nome do evento são obrigatórios' }
  }

  const userExpandidoId = await requireAuthenticatedUserExpandidoId(client, user)

  const payload: any = {
    id_entidade: idEntidade,
    data_inicio,
    data_fim,
    nome_evento,
    descricao,
    sobrescrever_calendario: !!sobrescrever_calendario,
    modificado_por: userExpandidoId,
    modificado_em: new Date().toISOString()
  }

  if (id) {
    const { data: updated, error } = await (client as any)
      .from('aca_evento')
      .update(payload)
      .eq('id', id)
      .eq('id_entidade', idEntidade)
      .select()
      .single()

    if (error) return { success: false, message: error.message }
    return { success: true, item: updated }
  } else {
    payload.criado_por = userExpandidoId
    const { data: inserted, error } = await (client as any)
      .from('aca_evento')
      .insert(payload)
      .select()
      .single()

    if (error) return { success: false, message: error.message }
    return { success: true, item: inserted }
  }
})
