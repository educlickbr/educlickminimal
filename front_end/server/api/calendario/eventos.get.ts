import { defineEventHandler, getQuery } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )
  const ano = typeof query.ano === 'string' ? query.ano : undefined

  let dbQuery = client
    .from('aca_evento')
    .select('*')
    .eq('id_entidade', idEntidade)
    
  if (ano) {
    // Garante que o evento se sobreponha (ou caia dentro) do ano escolhido
    dbQuery = dbQuery.lte('data_inicio', `${ano}-12-31`).gte('data_fim', `${ano}-01-01`)
  }

  const { data, error } = await dbQuery.order('data_inicio', { ascending: true })

  if (error) return { success: false, message: error.message }
  return { success: true, itens: data || [] }
})
