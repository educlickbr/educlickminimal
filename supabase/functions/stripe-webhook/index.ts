import Stripe from "npm:stripe@^17.0.0";
import postgres from "npm:postgres@3.4.5";

const jsonHeaders = { "Content-Type": "application/json" };

const SUPPORTED_EVENTS = new Set([
  "checkout.session.completed",
  "checkout.session.async_payment_succeeded",
]);

const UUID_PATTERN =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

type DatabaseClient = ReturnType<typeof postgres>;

let databaseClient: DatabaseClient | null = null;

function getDatabaseClient(): DatabaseClient {
  if (databaseClient) return databaseClient;

  const databaseUrl = Deno.env.get("STRIPE_DATABASE_URL");
  if (!databaseUrl) {
    throw new Error("STRIPE_DATABASE_URL não configurada");
  }

  databaseClient = postgres(databaseUrl, {
    max: 1,
    prepare: false,
    ssl: "require",
  });

  return databaseClient;
}

function jsonResponse(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: jsonHeaders });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") {
    return jsonResponse({ error: "method not allowed" }, 405);
  }

  try {
    const signature = req.headers.get("stripe-signature");
    if (!signature) {
      return jsonResponse({ error: "stripe-signature ausente" }, 400);
    }

    const rawBody = await req.text();
    const webhookSecret = Deno.env.get("STRIPE_WEBHOOK_SECRET");
    const stripeSecret = Deno.env.get("STRIPE_SECRET_KEY");

    if (!webhookSecret || !stripeSecret) {
      console.error("Stripe webhook sem os segredos obrigatórios configurados");
      return jsonResponse({ error: "webhook não configurado" }, 503);
    }

    const stripe = new Stripe(stripeSecret);
    let event: Stripe.Event;
    try {
      event = await stripe.webhooks.constructEventAsync(
        rawBody,
        signature,
        webhookSecret,
      );
    } catch (err) {
      console.error("Assinatura Stripe inválida", {
        message: err instanceof Error ? err.message : String(err),
      });
      return jsonResponse({ error: "assinatura ou evento inválido" }, 400);
    }

    if (!SUPPORTED_EVENTS.has(event.type)) {
      return jsonResponse({ received: true, ignored: true });
    }

    const session = event.data.object as Stripe.Checkout.Session;
    const pedidoId = session.metadata?.pedido_id;
    const stripeAccountId =
      (event as Stripe.Event & { account?: string }).account ?? null;
    const paymentIntentId = typeof session.payment_intent === "string"
      ? session.payment_intent
      : session.payment_intent?.id ?? null;

    if (!pedidoId || !UUID_PATTERN.test(pedidoId) || !stripeAccountId) {
      console.error("Evento Stripe sem contexto comercial obrigatório", {
        event_id: event.id,
        event_type: event.type,
        has_pedido_id: Boolean(pedidoId),
        has_account: Boolean(stripeAccountId),
      });
      return jsonResponse(
        { error: "evento Stripe fora do contrato comercial" },
        400,
      );
    }

    const sql = getDatabaseClient();
    const [row] = await sql`
            SELECT public.com_stripe_webhook_confirmar_checkout(
                ${event.id}::text,
                ${event.type}::text,
                ${stripeAccountId}::text,
                ${session.id}::text,
                ${paymentIntentId}::text,
                ${pedidoId}::uuid,
                ${session.payment_status ?? null}::text
            ) AS result
        `;

    const result = row?.result as Record<string, unknown> | undefined;
    if (!result?.success) {
      console.error("Falha no processamento comercial do webhook Stripe", {
        event_id: event.id,
        result,
      });
      return jsonResponse({ error: "falha ao processar evento Stripe" }, 500);
    }

    return jsonResponse({ received: true, ...result });
  } catch (err) {
    console.error("Erro ao validar webhook Stripe", {
      message: err instanceof Error ? err.message : String(err),
    });

    return jsonResponse({ error: "webhook indisponível" }, 503);
  }
});
