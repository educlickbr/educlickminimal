import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
	const body = await readBody(event)

	const { id_entidade: requestedId, nome_evento, data } = body
	const { client, idEntidade } = await requireAuthenticatedEntity(event, requestedId || null)

	if (!nome_evento || !data) {
		throw createError({ statusCode: 400, statusMessage: 'nome_evento e data são obrigatórios' })
	}

	const { data: result, error } = await client.rpc('aca_upsert_evento_calendario', {
		p_id_entidade: idEntidade,
		p_data_inicio: data,
		p_data_fim: data,
		p_nome_evento: nome_evento,
		p_descricao: '',
		p_sobrescrever_calendario: false,
		p_id: null,
	} as any)

	if (error) {
		throw createError({ statusCode: 500, statusMessage: error.message })
	}

	return {
		success: Boolean((result as any)?.success),
		id: (result as any)?.item?.id,
		item: (result as any)?.item,
		message: (result as any)?.message,
	}
})
