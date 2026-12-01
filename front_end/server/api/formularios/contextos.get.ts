import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

/** Context lists used by the authenticated form builder. */
export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )

  const [{ data: areas, error: areasError }, { data: programas, error: programasError }] =
    await Promise.all([
      client.rpc('aca_get_areas_para_processos', {
        p_id_entidade: idEntidade,
      } as any),
      client.rpc('aca_get_programas_paginado', {
        p_id_entidade: idEntidade,
        p_pagina: 1,
        p_limite: 100,
        p_busca: null,
      } as any),
    ])

  if (areasError) throw createError({ statusCode: 500, message: areasError.message })
  if (programasError) {
    throw createError({ statusCode: 500, message: programasError.message })
  }

  return {
    success: true,
    areas: (areas as any)?.itens || [],
    programas: (programas as any)?.itens || [],
  }
})
