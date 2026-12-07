import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/atribuicao/dashboard?ano_semestre=26Is&id_programa=UUID
 *
 * Retorna indicadores agregados de cobertura docente, papéis, carga por docente,
 * cobertura por programa e escala para exportação PDF.
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );

    const anoSemestre =
        typeof query.ano_semestre === "string" && query.ano_semestre.trim()
            ? query.ano_semestre.trim()
            : null;
    const idPrograma =
        typeof query.id_programa === "string" && query.id_programa.trim()
            ? query.id_programa.trim()
            : null;

    const { data, error } = await (client as any).rpc(
        "aca_get_atribuicao_dashboard",
        {
            p_id_entidade: idEntidade,
            p_ano_semestre: anoSemestre,
            p_id_programa: idPrograma,
        },
    );

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
