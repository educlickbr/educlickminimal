import { defineEventHandler, getQuery } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

/**
 * GET /api/atribuicao/programa
 * Retorna módulos, componentes e atribuições atuais de um programa.
 */
export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const id_programa = query.id_programa as string
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )

  if (!id_programa) {
    throw createError({ statusCode: 400, message: 'id_programa é obrigatório.' })
  }

  try {
    const { data, error } = await client
      .rpc('aca_get_modulos_componentes_por_programa', {
        p_id_programa: id_programa,
        p_id_entidade: idEntidade,
      } as any)

    if (error) throw createError({ statusCode: 500, message: error.message })

    const result = data as any
    if (result?.success === false) {
      throw createError({
        statusCode: 500,
        message: result.message || 'RPC do programa retornou falha.',
      })
    }

    const { data: vinData, error: errVin } = await client.rpc(
      'aca_get_vinculos_atribuicao',
      { p_id_entidade: idEntidade },
    )
    if (errVin) throw createError({ statusCode: 500, message: errVin.message })
    const vinculosResult = vinData as any
    if (vinculosResult?.success === false) {
      throw createError({
        statusCode: 500,
        message: vinculosResult.message || 'RPC de vínculos retornou falha.',
      })
    }
    const vinculos = vinculosResult?.itens || []

    return {
      success: true,
      itens: result?.itens || [],
      vinculos,
    }
  } catch (error: any) {
    if (error?.statusCode) throw error
    throw createError({ statusCode: 500, message: error?.message || 'Erro interno.' })
  }
})
