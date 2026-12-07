import { createHash, randomBytes } from "node:crypto"
import { requireAuthenticatedEntity } from '../../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const requestedId = typeof query.id_entidade === 'string' ? query.id_entidade : null
  const { client, idEntidade: id_entidade } = await requireAuthenticatedEntity(event, requestedId)

  const clientId = process.env.STRIPE_CLIENT_ID
  if (!clientId) {
    throw createError({ statusCode: 500, message: 'STRIPE_CLIENT_ID não configurado' })
  }

  const state = randomBytes(32).toString("hex")
  const stateHash = createHash("sha256").update(state).digest("hex")
  const expiresAt = new Date(Date.now() + 10 * 60 * 1000).toISOString()
  const { error: stateError } = await (client.rpc as any)(
    "com_stripe_connect_state_issue",
    {
      p_id_entidade: id_entidade,
      p_state_hash: stateHash,
      p_expires_at: expiresAt,
    },
  )

  if (stateError) {
    throw createError({ statusCode: 500, message: stateError.message })
  }

  const proto = getRequestProtocol(event)
  const host = getRequestHost(event)
  const callbackUrl = `${proto}://${host}/api/comercial/stripe-connect/callback`

  const url = new URL('https://connect.stripe.com/oauth/authorize')
  url.searchParams.set('response_type', 'code')
  url.searchParams.set('client_id', clientId)
  url.searchParams.set('scope', 'read_write')
  url.searchParams.set('redirect_uri', callbackUrl)
  url.searchParams.set('state', state)

  return { success: true, url: url.toString() }
})
