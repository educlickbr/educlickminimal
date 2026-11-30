import { serverSupabaseClient, serverSupabaseUser } from "#supabase/server";
import { getRequestHost, getRequestURL } from "h3";

/**
 * BFF público: resolve a entidade pelo domínio (host) da requisição ou ID via query.
 *
 * Usado por páginas públicas para aplicar o tema e o branding da entidade
 * (ex.: ensi abre claro + laranja). A mesma rota pode receber cookie de
 * sessão: nesse caso usa os resolvers INVOKER autenticados.
 *
 * Suporta parâmetro de query (?id=, ?id_entidade= ou ?id_empresa=) para páginas
 * que recebem a entidade diretamente na URL (ex: oferta, cadastro).
 *
 * Segurança: sem sessão, usa os resolvers SECURITY DEFINER concedidos
 * somente a anon. Com sessão, usa os resolvers SECURITY INVOKER concedidos
 * somente a authenticated. A resposta HTTP continua pública e mínima.
 */
export default defineEventHandler(async (event) => {
    // 0. Query params — página pode já saber a entidade (ex.: oferta?id_entidade=..., cadastro?id_empresa=...)
    const query = getQuery(event);
    const p_id = (query.id as string) || (query.id_entidade as string) || (query.id_empresa as string) || "".trim();

    // 1. Resolve o host (remove a porta)
    const url = getRequestURL(event);
    const host = (getRequestHost(event) || url.hostname || "").replace(
        /:\d+$/,
        "",
    );

    const client = await serverSupabaseClient(event);
    const user = await serverSupabaseUser(event);
    const resolverPorId = user
        ? "app_resolver_entidade_por_id_auth"
        : "app_resolver_entidade_por_id";
    const resolverPorDominio = user
        ? "app_resolver_entidade_por_dominio_auth"
        : "app_resolver_entidade_por_dominio";

    // 2. Em dev (localhost), permite forçar uma entidade via env p/ teste.
    //    Fora isso, resolve pelo domínio (white label).
    const config = useRuntimeConfig();
    const isLocalhost =
        !host ||
        host === "localhost" ||
        host.startsWith("localhost:") ||
        host.startsWith("127.0.0.1");
    const fallbackId = (config.fallbackEntidadeId || "").trim();

    let entidade: any = null;
    let error: any = null;

    // prioridade: query id > fallback de dev > domínio
    if (p_id) {
        const rpc = await (client.rpc as any)(resolverPorId, {
            p_id,
        });
        entidade = (rpc.data as any) || null;
        error = rpc.error;
    } else if (isLocalhost && fallbackId) {
        // dev: força a entidade do .env (ex.: ensi) p/ visualizar deslogado
        const rpc = await (client.rpc as any)(resolverPorId, {
            p_id: fallbackId,
        });
        entidade = (rpc.data as any) || null;
        error = rpc.error;
    } else if (host) {
        const rpc = await (client.rpc as any)(
            resolverPorDominio,
            { p_dominio: host },
        );
        entidade = (rpc.data as any) || null;
        error = rpc.error;
    }

    if (error || !entidade?.id) {
        return {
            success: false,
            message: "Entidade não encontrada para o domínio",
        };
    }

    // 3. Expor apenas o necessário para a página pública
    return {
        success: true,
        id: entidade.id,
        nome: entidade.nome || entidade.nome_entidade,
        url: entidade.url,
        tema: entidade.tema || "dark",
        branding: entidade.branding || {},
    };
});
