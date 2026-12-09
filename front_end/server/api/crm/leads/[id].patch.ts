import { requireAuthenticatedEntity } from "../../../utils/authenticatedEntity";
import { assertCrmUuid, throwCrmRpcError } from "../../../utils/crm";

const STATUS = new Set([
    "novo",
    "primeiro_contato",
    "qualificado",
    "demonstracao",
    "proposta",
    "ganho",
    "perdido",
]);

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

function hasOwn(body: Record<string, unknown>, key: string) {
    return Object.prototype.hasOwnProperty.call(body, key);
}

export default defineEventHandler(async (event) => {
    const id = assertCrmUuid(getRouterParam(event, "id"), "id do lead");
    const body = (await readBody(event)) as Record<string, unknown> | null;

    if (!body || typeof body !== "object" || Array.isArray(body)) {
        throw createError({ statusCode: 400, message: "Alterações inválidas." });
    }

    const patch: Record<string, unknown> = {};

    if (hasOwn(body, "status")) {
        if (typeof body.status !== "string" || !STATUS.has(body.status)) {
            throw createError({ statusCode: 400, message: "Status de lead inválido." });
        }
        patch.status = body.status;
    }

    if (hasOwn(body, "responsavel_id")) {
        if (body.responsavel_id !== null &&
            (typeof body.responsavel_id !== "string" || !UUID_RE.test(body.responsavel_id))) {
            throw createError({ statusCode: 400, message: "Responsável inválido." });
        }
        patch.responsavel_id = body.responsavel_id;
    }

    if (hasOwn(body, "proximo_contato_em")) {
        if (body.proximo_contato_em !== null &&
            (typeof body.proximo_contato_em !== "string" ||
                Number.isNaN(Date.parse(body.proximo_contato_em)))) {
            throw createError({ statusCode: 400, message: "Data do próximo contato inválida." });
        }
        patch.proximo_contato_em = body.proximo_contato_em;
    }

    if (hasOwn(body, "tags")) {
        if (!Array.isArray(body.tags) || body.tags.length > 30 ||
            body.tags.some((tag) => typeof tag !== "string")) {
            throw createError({ statusCode: 400, message: "Tags inválidas." });
        }
        patch.tags = body.tags;
    }

    if (Object.keys(patch).length === 0) {
        throw createError({ statusCode: 400, message: "Nenhuma alteração foi informada." });
    }

    const { client, idEntidade } = await requireAuthenticatedEntity(event);
    const { data, error } = await (client.rpc as any)("crm_atualizar_lead", {
        p_id_lead: id,
        p_id_entidade: idEntidade,
        p_alteracoes: patch,
    });

    if (error) throwCrmRpcError(error);

    const result = (data || {}) as any;
    if (result.success === false) {
        throw createError({ statusCode: 404, message: "Lead não encontrado." });
    }

    return result;
});

