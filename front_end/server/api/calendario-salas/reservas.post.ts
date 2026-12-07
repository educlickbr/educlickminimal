import { requireAuthenticatedEntity, requireAuthenticatedUserExpandidoId } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
	const body = await readBody(event)

	const { reservas } = body

	if (!reservas || !Array.isArray(reservas) || reservas.length === 0) {
		throw createError({ statusCode: 400, statusMessage: 'reservas é obrigatório' })
	}
	const requestedId = reservas.find((reserva: any) => typeof reserva?.id_entidade === 'string')?.id_entidade || null
	const { client, user, idEntidade } = await requireAuthenticatedEntity(event, requestedId)
	const userExpandidoId = await requireAuthenticatedUserExpandidoId(client, user)
	const reservasDaSessao = reservas.map((reserva: any) => ({ ...reserva, id_entidade: idEntidade }))

	const { data, error } = await client.rpc('acd_upsert_reserva_batch', {
		p_reservas: reservasDaSessao,
		p_usuario_id: userExpandidoId,
	} as any)

	if (error) {
		throw createError({ statusCode: 500, statusMessage: error.message })
	}

	return data || { success: true }
})
