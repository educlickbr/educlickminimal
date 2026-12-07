import { createHash } from "node:crypto";
import { requireAuthenticatedEntity } from "../../../utils/authenticatedEntity";

export default defineEventHandler(async (event) => {
  const query = getQuery(event);

  const code = typeof query.code === "string" ? query.code : undefined;
  const state = typeof query.state === "string" ? query.state : undefined;

  if (!code || !state) {
    throw createError({
      statusCode: 400,
      message: "code e state são obrigatórios",
    });
  }

  const { client, idEntidade } = await requireAuthenticatedEntity(event);
  const stateHash = createHash("sha256").update(state).digest("hex");
  const { data: consumedState, error: stateError } = await (client.rpc as any)(
    "com_stripe_connect_state_consume",
    { p_state_hash: stateHash },
  );

  if (stateError || !(consumedState as any)?.success) {
    throw createError({ statusCode: 400, message: "state inválido, expirado ou já utilizado" });
  }

  if ((consumedState as any).id_entidade !== idEntidade) {
    throw createError({ statusCode: 403, message: "state não corresponde à entidade ativa" });
  }

  const secretKey = process.env.STRIPE_SECRET_KEY;
  const clientId = process.env.STRIPE_CLIENT_ID;

  if (!secretKey || !clientId) {
    throw createError({ statusCode: 503, message: "Integração Stripe não configurada" });
  }

  const response = await fetch("https://connect.stripe.com/oauth/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "authorization_code",
      client_id: clientId,
      client_secret: secretKey,
      code,
    }),
  });

  const token = await response.json();
  if (!response.ok || typeof token?.stripe_user_id !== "string") {
    throw createError({
      statusCode: 502,
      message: token?.error_description || "Erro ao conectar conta Stripe",
    });
  }

  const { error: configError } = await (client.rpc as any)(
    "com_upsert_config_gateway_admin",
    {
      p_id_entidade: idEntidade,
      p_is_sandbox: secretKey.startsWith("sk_test_"),
      p_stripe_account_id: token.stripe_user_id,
    },
  );

  if (configError) {
    throw createError({ statusCode: 500, message: configError.message });
  }

  const proto = getRequestProtocol(event);
  const host = getRequestHost(event);
  return sendRedirect(
    event,
    `${proto}://${host}/configuracoes/pagamento?stripe=connected`,
  );
});
