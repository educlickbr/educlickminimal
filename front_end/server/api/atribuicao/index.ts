import { defineEventHandler, getQuery, readBody } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const method = event.method
  const query = getQuery(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === 'string' ? query.id_entidade : null,
  )

  try {
    // ── GET /api/atribuicao ─────────────────────────────────
    if (method === 'GET') {
      const ano_semestre = query.ano_semestre as string | undefined

      // Programas com ciclos (filtrados por ano_semestre opcional)
      const { data: progData, error: errProg } = await client
        .rpc('aca_get_programas_com_ciclos', {
          p_id_entidade: idEntidade,
          p_ano_semestre: ano_semestre || null,
        } as any)

      if (errProg) throw createError({ statusCode: 500, message: errProg.message })

      const progResult = progData as any
      if (progResult?.success === false) {
        throw createError({
          statusCode: 500,
          message: progResult.message || 'RPC de programas retornou falha.',
        })
      }

      // Docentes ativos via RPC leve (id, nome, email apenas)
      let docentesData: any[] = []
      const { data: docentes, error: errDoc } = await client
        .rpc('aca_get_docentes_por_entidade', {
          p_id_entidade: idEntidade,
          p_busca: null,
        } as any)

      if (!errDoc) {
        const parsed = docentes as any
        if (parsed?.success === false) {
          throw createError({
            statusCode: 500,
            message: parsed.message || 'RPC de docentes retornou falha.',
          })
        }
        docentesData = parsed?.itens || []
      } else {
        throw createError({ statusCode: 500, message: errDoc.message })
      }

      return {
        success: true,
        programas: progResult?.programas || [],
        ano_semestres: progResult?.ano_semestres || [],
        docentes: docentesData,
      }
    }

    // ── POST /api/atribuicao ───────────────────────────────
    if (method === 'POST') {
      const body = await readBody(event)
      const { id_ciclo, id_modulo_componente, id_docente, tipo } = body

      if (!id_ciclo || !id_modulo_componente || !id_docente) {
        throw createError({
          statusCode: 400,
          message: 'id_ciclo, id_modulo_componente e id_docente são obrigatórios.',
        })
      }

      const { data, error } = await client
        .rpc('aca_atribuir_docente_ciclo', {
          p_id_ciclo: id_ciclo,
          p_id_modulo_componente: id_modulo_componente,
          p_id_docente: id_docente,
          p_tipo: tipo || 'titular',
        } as any)

      if (error) throw createError({ statusCode: 500, message: error.message })
      const result = data as { success: boolean; id?: string; message?: string }
      if (result?.success === false) {
        throw createError({ statusCode: 500, message: result.message || 'RPC de atribuição retornou falha.' })
      }
      return result
    }

    // ── DELETE /api/atribuicao ─────────────────────────────
    if (method === 'DELETE') {
      const id = query.id as string

      if (!id) {
        throw createError({ statusCode: 400, message: 'id da atribuição é obrigatório.' })
      }

      const { data, error } = await client
        .rpc('aca_remover_atribuicao_docente', {
          p_id: id,
        } as any)

      if (error) throw createError({ statusCode: 500, message: error.message })
      const result = data as { success: boolean; message?: string }
      if (result?.success === false) {
        throw createError({ statusCode: 500, message: result.message || 'RPC de remoção retornou falha.' })
      }
      return result
    }

    // ── Method not allowed ──────────────────────────────────
    throw createError({ statusCode: 405, message: `Método ${method} não suportado.` })
  } catch (error: any) {
    if (error?.statusCode) throw error
    throw createError({ statusCode: 500, message: error?.message || 'Erro interno.' })
  }
})
