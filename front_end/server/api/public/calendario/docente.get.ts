import { defineEventHandler, getQuery } from 'h3'
import { serverSupabaseClient } from '#supabase/server'

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i

export default defineEventHandler(async (event) => {
  const client = await serverSupabaseClient(event)
  const query = getQuery(event)

  const id_docente = query.id_docente as string
  if (!id_docente || !UUID_PATTERN.test(id_docente)) {
    return { success: false, message: 'id_docente é obrigatório' }
  }

  try {
    const { data, error } = await client.rpc('aca_get_calendario_docente_publico', {
      p_id_docente: id_docente
    } as any)

    if (error) throw error
    return data as { success: boolean; docente?: any; aulas?: any[]; message?: string }
  } catch {
    return { success: false, message: 'Não foi possível carregar o calendário público.' }
  }
})
