import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";
import { throwCrmRpcError } from "../../utils/crm";

function optionalQueryString(value: unknown) {
    const normalized = String(value || "").trim();
    return normalized || null;
}

function queryInteger(value: unknown, fallback: number) {
    const parsed = Number.parseInt(String(value || ""), 10);
    return Number.isFinite(parsed) ? parsed : fallback;
}

export default defineEventHandler(async (event) => {
    const { client, idEntidade } = await requireAuthenticatedEntity(event);
    const query = getQuery(event);

    const { data, error } = await (client.rpc as any)("crm_listar_leads", {
        p_id_entidade: idEntidade,
        p_status: optionalQueryString(query.status),
        p_origem_tipo: optionalQueryString(query.origem_tipo),
        p_busca: optionalQueryString(query.busca),
        p_pagina: queryInteger(query.pagina, 1),
        p_limite: queryInteger(query.limite, 50),
    });

    if (error) throwCrmRpcError(error);

    const result = (data || {}) as any;
    return {
        items: Array.isArray(result.items) ? result.items : [],
        total: Number(result.total || 0),
        pagina: Number(result.pagina || 1),
        limite: Number(result.limite || 50),
        total_paginas: Number(result.total_paginas || 0),
    };
});

