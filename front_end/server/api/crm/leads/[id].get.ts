import { requireAuthenticatedEntity } from "../../../utils/authenticatedEntity";
import { assertCrmUuid, throwCrmRpcError } from "../../../utils/crm";

export default defineEventHandler(async (event) => {
    const id = assertCrmUuid(getRouterParam(event, "id"), "id do lead");
    const { client, idEntidade } = await requireAuthenticatedEntity(event);

    const { data, error } = await (client.rpc as any)("crm_obter_lead", {
        p_id_lead: id,
        p_id_entidade: idEntidade,
    });

    if (error) throwCrmRpcError(error);

    const result = (data || {}) as any;
    if (result.success === false) {
        throw createError({ statusCode: 404, message: "Lead não encontrado." });
    }

    return { lead: result.lead || null };
});

