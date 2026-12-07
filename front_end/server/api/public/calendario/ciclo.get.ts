import { defineEventHandler, getQuery } from 'h3'
import { serverSupabaseClient } from '#supabase/server'

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i

export default defineEventHandler(async (event) => {
  const client = await serverSupabaseClient(event)
  const query = getQuery(event)

  const id_ciclo = query.id_ciclo as string
  if (!id_ciclo || !UUID_PATTERN.test(id_ciclo)) {
    return { success: false, message: 'id_ciclo é obrigatório' }
  }

  try {
    const { data, error } = await client.rpc('aca_get_calendario_ciclo_publico', {
      p_id_ciclo: id_ciclo
    } as any)

    if (error) throw error
    return data as { success: boolean; ciclo?: any; aulas?: any[]; message?: string }
  } catch {
    return { success: false, message: 'Não foi possível carregar o calendário público.' }
  }
})
