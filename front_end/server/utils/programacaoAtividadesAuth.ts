import type { H3Event } from "h3"
import {
  requireAuthenticatedEntity,
  requireAuthenticatedUserExpandidoId,
} from "./authenticatedEntity"

/**
 * Contexto autenticado da página de Programação de Atividades.
 *
 * O id enviado pelo navegador é apenas uma asserção de compatibilidade. A
 * entidade efetiva vem do domínio/sessão e a identidade de auditoria vem do
 * vínculo auth.uid() -> user_expandido resolvido no servidor.
 */
export async function requireProgramacaoEntity(
  event: H3Event,
  requestedId?: string | null,
) {
  return requireAuthenticatedEntity(event, requestedId)
}

export async function requireProgramacaoMutation(
  event: H3Event,
  requestedId?: string | null,
) {
  const context = await requireAuthenticatedEntity(event, requestedId)
  const userExpandidoId = await requireAuthenticatedUserExpandidoId(
    context.client,
    context.user,
  )

  return { ...context, userExpandidoId }
}
