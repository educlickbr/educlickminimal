import { serverSupabaseClient, serverSupabaseUser } from '#supabase/server'

export default defineEventHandler(async (event) => {
  const user = await serverSupabaseUser(event)
  if (!user) {
    throw createError({ statusCode: 401, message: 'Usuário não autenticado' })
  }

  const client = await serverSupabaseClient(event)
  const { id_entidade, id_usuario } = getQuery(event)

  if (!id_entidade || !id_usuario) {
    throw createError({ statusCode: 400, message: 'id_entidade e id_usuario são obrigatórios' })
  }

  const { data, error } = await (client.rpc as any)('lms_list_conteudos_entregas_docente', {
    p_id_entidade: id_entidade,
    p_id_usuario: id_usuario,
  })

  if (error) throw createError({ statusCode: 500, message: error.message })

  return data
})
