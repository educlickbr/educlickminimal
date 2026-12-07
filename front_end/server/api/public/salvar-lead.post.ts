import { createError, defineEventHandler, readBody } from "h3";
import { serverSupabaseClient } from "#supabase/server";
import { resolvePublicCatalogEntity } from "../../utils/publicCatalogEntity";

type LeadBody = {
    personName?: unknown;
    companyName?: unknown;
    email?: unknown;
    message?: unknown;
};

type SaveLeadResult = {
    success?: boolean;
};

function textValue(value: unknown): string {
    return typeof value === "string" ? value.trim() : "";
}

/**
 * POST /api/public/salvar-lead
 *
 * Registra o contato da landing no CRM próprio (leads + mensagens).
 * A entidade é resolvida pelo domínio/fallback público no servidor.
 */
export default defineEventHandler(async (event) => {
    const body = await readBody<LeadBody>(event);
    const personName = textValue(body?.personName);
    const companyName = textValue(body?.companyName);
    const email = textValue(body?.email);
    const message = textValue(body?.message);

    if (!personName || !companyName || !email || !message) {
        throw createError({
            statusCode: 400,
            message: "Preencha nome, empresa, e-mail e descrição.",
        });
    }

    const client = await serverSupabaseClient(event);
    const idEntidade = await resolvePublicCatalogEntity(event, {
        publicOnly: true,
    });

    const { data, error } = await (client as any).rpc(
        "salvar_lead_mensagem",
        {
            p_nome: personName,
            p_email: email,
            p_empresa: companyName,
            p_mensagem: message,
            p_id_entidade: idEntidade,
        },
    );

    if (error || !(data as SaveLeadResult | null)?.success) {
        console.error("[public/salvar-lead] falha ao registrar lead", {
            error: error?.message,
        });
        throw createError({
            statusCode: 500,
            message: "Não foi possível registrar o contato no CRM.",
        });
    }

    return { success: true };
});
