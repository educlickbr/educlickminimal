import { requireAuthenticatedEntity } from '../../../utils/authenticatedEntity'

/**
 * Authenticated form-builder read path.
 *
 * The public /api/formularios/form_config route remains separate because it is
 * also used before login by inscription flows.
 */
export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )

  const { data, error } = await (client.rpc as any)('frm_get_form_config_admin', {
    p_id_entidade: idEntidade,
    p_area_id: typeof query.area_id === 'string' ? query.area_id : null,
    p_programa_id:
      typeof query.programa_id === 'string' ? query.programa_id : null,
    p_tipo_proc: query.tipo_proc || 'matricula',
    p_tipo_cand: query.tipo_cand || 'estudante',
  } as any)

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
