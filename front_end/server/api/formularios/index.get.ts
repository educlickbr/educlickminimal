import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )

  const { data, error } = await client
    .rpc('frm_get_formularios_salvos', { p_id_entidade: idEntidade } as any)

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
