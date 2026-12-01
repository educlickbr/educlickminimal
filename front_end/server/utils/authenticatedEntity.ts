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
