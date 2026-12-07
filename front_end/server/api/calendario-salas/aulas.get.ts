import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
	const query = getQuery(event)

	const requestedId = typeof query.id_entidade === 'string' ? query.id_entidade : null
	const start = query.start as string
	const end = query.end as string
	const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId)
	if (!start || !end) {
		throw createError({ statusCode: 400, statusMessage: 'start e end são obrigatórios' })
	}

	const { data, error } = await client.rpc('acd_get_aulas_sem_reserva', {
		p_id_entidade: idEntidade,
		p_data_inicio: start,
		p_data_fim: end,
	} as any)

	if (error) {
		throw createError({ statusCode: 500, statusMessage: error.message })
	}

	return data || []
})
