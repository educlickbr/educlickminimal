import { requireAuthenticatedEntity, requireAuthenticatedUserExpandidoId } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
	const body = await readBody(event)
	const { id, id_entidade: requestedId, nome, cor, capacidade, ativo } = body
	const { client, user, idEntidade } = await requireAuthenticatedEntity(event, requestedId || null)
	const userExpandidoId = await requireAuthenticatedUserExpandidoId(client, user)

	if (!nome) {
		throw createError({ statusCode: 400, statusMessage: 'nome é obrigatório' })
	}

	const { data, error } = await client.rpc('acd_upsert_sala', {
		p_id: id || null,
		p_id_entidade: idEntidade,
		p_nome: nome,
		p_cor: cor || '#8b5cf6',
		p_capacidade: capacidade || null,
		p_ativo: ativo !== undefined ? ativo : true,
		p_usuario_id: userExpandidoId,
	} as any)

	if (error) {
		throw createError({ statusCode: 500, statusMessage: error.message })
	}

	return data || { success: true }
})
