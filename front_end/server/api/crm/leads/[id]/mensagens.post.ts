import { requireAuthenticatedEntity } from "../../../../utils/authenticatedEntity";
import { assertCrmUuid, throwCrmRpcError } from "../../../../utils/crm";

const TIPOS = new Set(["mensagem", "nota", "interacao"]);
const CANAIS = new Set(["formulario", "email", "whatsapp", "telefone", "manual", "outro"]);

export default defineEventHandler(async (event) => {
    const id = assertCrmUuid(getRouterParam(event, "id"), "id do lead");
    const body = (await readBody(event)) as Record<string, unknown> | null;
    const mensagem = typeof body?.mensagem === "string" ? body.mensagem.trim() : "";
    const tipo = typeof body?.tipo === "string" ? body.tipo : "nota";
    const canal = typeof body?.canal === "string" ? body.canal : "manual";

    if (!mensagem) {
        throw createError({ statusCode: 400, message: "A mensagem é obrigatória." });
    }
    if (!TIPOS.has(tipo)) {
        throw createError({ statusCode: 400, message: "Tipo de mensagem inválido." });
    }
    if (!CANAIS.has(canal)) {
        throw createError({ statusCode: 400, message: "Canal de mensagem inválido." });
    }

    const { client, idEntidade } = await requireAuthenticatedEntity(event);
    const { data, error } = await (client.rpc as any)("crm_registrar_lead_mensagem", {
        p_id_lead: id,
        p_id_entidade: idEntidade,
        p_mensagem: mensagem,
        p_tipo: tipo,
        p_canal: canal,
    });

    if (error) throwCrmRpcError(error);

    const result = (data || {}) as any;
    if (result.success === false) {
        throw createError({ statusCode: 404, message: "Lead não encontrado." });
    }

    return result;
});

