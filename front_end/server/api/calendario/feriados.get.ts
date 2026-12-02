import { defineEventHandler, getQuery } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )
  const ano = typeof query.ano === 'string' ? query.ano : undefined

  // Buca feriados que pertencem à entidade ou são globais (id_entidade IS NULL)
  // Ordena por data
  let dbQuery = client
    .from('aca_feriado')
    .select('*')
    .or(`id_entidade.eq.${idEntidade},id_entidade.is.null,is_global.eq.true`)

  if (ano) {
    dbQuery = dbQuery.or(`and(data.gte.${ano}-01-01,data.lte.${ano}-12-31),recorrente_anual.eq.true`)
  }

  const { data, error } = await dbQuery.order('data', { ascending: true })

  if (error) return { success: false, message: error.message }
  return { success: true, itens: data || [] }
})
