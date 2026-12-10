import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/matriculas/dashboard?ano_semestre=26Is&id_programa=P&id_turma=Z
 *
 * Retorna indicadores agregados (KPIs) das matrículas da entidade autenticada.
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const ano_semestre = (query.ano_semestre as string) || null;
    const id_programa = (query.id_programa as string) || null;
    const id_turma = (query.id_turma as string) || null;

    const { data, error } = await (client as any).rpc("aca_get_matriculas_dashboard", {
        p_id_entidade: idEntidade,
        p_ano_semestre: ano_semestre,
        p_id_programa: id_programa,
        p_id_turma: id_turma,
    });

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
