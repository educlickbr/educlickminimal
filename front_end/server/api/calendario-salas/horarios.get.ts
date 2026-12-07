import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
	const query = getQuery(event)
	const requestedId = typeof query.id_entidade === 'string' ? query.id_entidade : null
	const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId)

	const { data, error } = await client.rpc('acd_get_salas_horarios', {
		p_id_entidade: idEntidade,
	} as any)

	if (error) {
		throw createError({ statusCode: 500, statusMessage: error.message })
	}

	return data || []
})
