import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
	const query = getQuery(event)

	const requestedId = typeof query.id_entidade === 'string' ? query.id_entidade : null
	const dataInicio = query.start as string
	const dataFim = query.end as string
	const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId)

	if (!dataInicio || !dataFim) {
		throw createError({ statusCode: 400, statusMessage: 'start e end são obrigatórios' })
	}

	const { data, error } = await client.rpc('acd_get_reservas_range', {
		p_id_entidade: idEntidade,
		p_data_inicio: dataInicio,
		p_data_fim: dataFim,
	} as any)

	if (error) {
		throw createError({ statusCode: 500, statusMessage: error.message })
	}

	return data || []
})
