import { serverSupabaseClient, serverSupabaseUser } from "#supabase/server"
import { resolvePublicCatalogEntity } from "../../../utils/publicCatalogEntity"

export default defineEventHandler(async (event) => {
  const client = await serverSupabaseClient(event)
  const body = await readBody(event)

  const { id_oferta } = body

  if (!id_oferta) {
    throw createError({ statusCode: 400, message: "id_oferta é obrigatório" })
  }

  const user = await serverSupabaseUser(event)
  if (!user) {
    throw createError({ statusCode: 401, message: "Usuário não autenticado" })
  }

  const id_entidade = await resolvePublicCatalogEntity(event)

  const { data: ofertaData, error: ofertaError } = await (client.rpc as any)(
    "com_get_oferta_publica_por_id",
    { p_id_oferta: id_oferta, p_id_entidade: id_entidade },
  )
  const ofertaRow = (ofertaData as any)?.oferta
  if (ofertaError || !(ofertaData as any)?.success || !ofertaRow) {
    throw createError({ statusCode: 404, message: "Oferta não encontrada" })
  }

  const { data: sessionData, error: sessionError } = await (client.rpc as any)(
    "nxt_get_user_session_v2",
    { p_auth_id: user.id },
  )
  const userExpandidoId = String((sessionData as any)?.usuario?.id || "").trim()
  const userExpandidoEmail = String((sessionData as any)?.usuario?.email || "").trim()
  if (sessionError || !userExpandidoId) {
    throw createError({ statusCode: 403, message: "Identidade user_expandido não encontrada para esta sessão" })
  }

  const { data: rpcData, error: rpcErr } = await (client.rpc as any)("com_checkout_criar_pedido", {
      p_id_entidade: id_entidade, p_id_oferta: id_oferta,
      p_id_usuario: userExpandidoId, p_id_inscricao: null,
  } as any)
  if (rpcErr || !(rpcData as any)?.success) {
    throw createError({ statusCode: 500, message: rpcErr?.message || (rpcData as any)?.message || "Erro ao criar pedido" })
  }

  if (ofertaRow.valor_centavos <= 0) {
    // Criar matrícula acadêmica (fluxo grátis)
    const id_programa = ofertaRow.programa_id
    if (id_programa) {
      const pedidoId = (rpcData as any)?.id
      const { error: matriculaErr } = await client.rpc("aca_criar_matricula", {
        p_id_entidade: id_entidade,
        p_id_programa: id_programa,
        p_id_usuario: userExpandidoId,
        p_id_pedido: pedidoId || null,
        p_usuario_id: userExpandidoId,
      } as any)
      if (matriculaErr) {
        throw createError({ statusCode: 500, message: matriculaErr.message })
      }
    }

    return { ...((rpcData as any) || {}), redirect: null }
  }

  const stripe = getStripe()
  const proto = getRequestProtocol(event)
  const host = getRequestHost(event)

  const { data: configData, error: configError } = await (client.rpc as any)(
    "com_checkout_obter_gateway",
    { p_id_entidade: id_entidade, p_id_oferta: id_oferta },
  )
  if (configError) {
    throw createError({ statusCode: 500, message: configError.message })
  }
  const stripeAccountId = (configData as any)?.stripe_account_id || null
  const pedidoRow = rpcData as any

  try {
    const stripeOpts: any = {}
    if (stripeAccountId) {
      stripeOpts.stripeAccount = stripeAccountId
    }

    const session = await stripe.checkout.sessions.create({
      mode: "payment",
      line_items: [{
        price_data: { currency: "brl", unit_amount: ofertaRow.valor_centavos, product_data: { name: ofertaRow.nome_curto || "Curso" } },
        quantity: 1,
      }],
      metadata: { pedido_id: pedidoRow.id, id_oferta, id_programa: ofertaRow.programa_id, id_entidade, id_usuario: userExpandidoId },
      success_url: `${proto}://${host}/checkout/sucesso`,
      cancel_url: `${proto}://${host}/checkout/${ofertaRow.slug}`,
      customer_email: userExpandidoEmail || user.email,
    }, stripeOpts)

    const { error: updateErr } = await (client.rpc as any)(
      "com_checkout_registrar_stripe_checkout",
      { p_id_pedido: pedidoRow.id, p_stripe_checkout_id: session.id },
    )

    if (updateErr) {
      throw createError({ statusCode: 500, message: `Erro ao salvar stripe_checkout_id: ${updateErr.message}` })
    }

    return { success: true, id: pedidoRow.id, status: "pendente", redirect: session.url }
  } catch (stripeError: any) {
    throw createError({ statusCode: 500, message: stripeError.message || "Erro ao criar sessão Stripe" })
  }
})
