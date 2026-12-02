import { getRequestHost, getRequestURL } from "h3"
import { serverSupabaseClient, serverSupabaseUser } from "#supabase/server"
import { normalizeRequestHost } from "./productGate"

/**
 * Resolves the authenticated tenant from the request context.
 *
 * A client-provided id is accepted only as a compatibility assertion: it must
 * match the entity resolved for the authenticated request. It never selects a
 * tenant by itself.
 */
export async function requireAuthenticatedEntity(
  event: Parameters<typeof serverSupabaseUser>[0],
  requestedId?: string | null,
){
  const user = await serverSupabaseUser(event)
  if (!user) {
    throw createError({ statusCode: 401, message: "Usuário não autenticado" })
  }

  const client = await serverSupabaseClient(event)
  const host = normalizeRequestHost(
    getRequestHost(event) || getRequestURL(event).hostname,
  )

  let idEntidade: string | null = null
  if (host) {
    const { data } = await (client.rpc as any)(
      "app_resolver_entidade_por_dominio_auth",
      { p_dominio: host },
    )
    idEntidade = (data as any)?.id || null
  }

  if (!idEntidade && (host === "localhost" || host === "127.0.0.1")) {
    const config = useRuntimeConfig()
    const fallbackId = String(config.fallbackEntidadeId || "").trim()
    if (fallbackId) {
      const { data } = await (client.rpc as any)(
        "app_resolver_entidade_por_id_auth",
        { p_id: fallbackId },
      )
      idEntidade = (data as any)?.id || null
    }
  }

  if (!idEntidade) {
    throw createError({
      statusCode: 403,
      message: "Entidade ativa não encontrada para esta sessão",
    })
  }

  if (requestedId && requestedId !== idEntidade) {
    throw createError({
      statusCode: 403,
      message: "A entidade solicitada não corresponde à sessão ativa",
    })
  }

  return { client, user, idEntidade }
}

/**
 * Resolve the business identity associated with the authenticated session.
 *
 * Audit columns in the application reference `user_expandido.id`; they must
 * not be populated from a client-provided auth id or an arbitrary request
 * body field.
 */
export async function requireAuthenticatedUserExpandidoId(
  client: any,
  user: any,
): Promise<string> {
  const authId = String(user?.id || user?.sub || "").trim()
  if (!authId) {
    throw createError({ statusCode: 401, message: "Usuário não autenticado" })
  }

  const { data, error } = await (client.rpc as any)(
    "nxt_get_user_session_v2",
    { p_auth_id: authId },
  )
  const userExpandidoId = String((data as any)?.usuario?.id || "").trim()

  if (error || !userExpandidoId) {
    throw createError({
      statusCode: 403,
      message: "Identidade user_expandido não encontrada para esta sessão",
    })
  }

  return userExpandidoId
}
