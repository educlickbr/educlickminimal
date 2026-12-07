import {
  createError,
  getQuery,
  getRequestHost,
  getRequestURL,
} from "h3";
import { serverSupabaseClient, serverSupabaseUser } from "#supabase/server";

const UUID_PATTERN =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

function normalizeHost(host: string): string {
  return host.trim().toLowerCase().replace(/^https?:\/\//, "").replace(/:\d+$/, "");
}

function isLocalHost(host: string): boolean {
  return !host || host === "localhost" || host === "127.0.0.1" || host === "::1";
}

function requestedEntityId(event: Parameters<typeof getQuery>[0]): string | undefined {
  const query = getQuery(event);
  const value = query.id_entidade;
  if (value === undefined) return undefined;
  if (typeof value !== "string" || !UUID_PATTERN.test(value)) {
    throw createError({
      statusCode: 400,
      message: "id_entidade inválido",
    });
  }
  return value;
}

/**
 * Resolve o tenant da vitrine pública.
 *
 * Em produção, o host é a fonte de verdade. A query só é aceita quando
 * coincide com o tenant resolvido pelo host; ela nunca consegue trocar o
 * tenant de educlick.com.br para outro UUID. Em localhost, a query/env são
 * overrides explícitos para testes locais.
 */
export async function resolvePublicCatalogEntity(
  event: Parameters<typeof getQuery>[0],
  options: { publicOnly?: boolean } = {},
): Promise<string> {
  const url = getRequestURL(event);
  const host = normalizeHost(getRequestHost(event) || url.hostname || "");
  const requestedId = requestedEntityId(event);
  const localHost = isLocalHost(host);
  const config = useRuntimeConfig();
  const fallbackId = String(config.fallbackEntidadeId || "").trim();
  const client = await serverSupabaseClient(event);
  const user = await serverSupabaseUser(event);
  const resolverByDomain = user && !options.publicOnly
    ? "app_resolver_entidade_por_dominio_auth"
    : "app_resolver_entidade_por_dominio";
  const resolverById = user && !options.publicOnly
    ? "app_resolver_entidade_por_id_auth"
    : "app_resolver_entidade_por_id";

  if (requestedId && localHost) {
    const { data, error } = await (client.rpc as any)(resolverById, {
      p_id: requestedId,
    });
    if (error || !(data as any)?.id) {
      throw createError({ statusCode: 404, message: "Entidade não encontrada" });
    }
    return String((data as any).id);
  }

  if (localHost && fallbackId) {
    if (!UUID_PATTERN.test(fallbackId)) {
      throw createError({ statusCode: 500, message: "EDUCLICK_FALLBACK_ENTIDADE_ID inválido" });
    }
    const { data, error } = await (client.rpc as any)(resolverById, {
      p_id: fallbackId,
    });
    if (error || !(data as any)?.id) {
      throw createError({ statusCode: 404, message: "Entidade local não encontrada" });
    }
    return String((data as any).id);
  }

  if (!host) {
    throw createError({ statusCode: 400, message: "Host da entidade não identificado" });
  }

  const { data, error } = await (client.rpc as any)(resolverByDomain, {
    p_dominio: host,
  });
  const resolvedId = String((data as any)?.id || "");
  if (error || !resolvedId) {
    throw createError({ statusCode: 404, message: "Entidade não encontrada para o domínio" });
  }

  if (requestedId && requestedId !== resolvedId) {
    throw createError({
      statusCode: 409,
      message: "id_entidade não corresponde ao domínio atual",
    });
  }

  return resolvedId;
}
