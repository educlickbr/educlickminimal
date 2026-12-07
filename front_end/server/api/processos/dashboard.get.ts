import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/processos/dashboard?ano_semestre=2026.2
 *
 * Retorna funil de avaliação, inscritos por área/programa
 * e processos seletivos abertos para o dashboard lateral e PDF.
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const ano_semestre = (query.ano_semestre as string) || null;

    const { data, error } = await (client as any).rpc("aca_get_processos_dashboard", {
        p_id_entidade: idEntidade,
        p_ano_semestre: ano_semestre,
    });

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
