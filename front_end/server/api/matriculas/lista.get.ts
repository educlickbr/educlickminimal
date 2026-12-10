import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

/**
 * GET /api/matriculas/lista?id_entidade=X&pagina=1&limite=20&id_area=Y&ano_semestre=26Is&id_programa=P&id_turma=Z&status=ativa&busca=termo
 *
 * Retorna matrículas paginadas com dados do aluno, programa, área, turma e foto.
 */
export default defineEventHandler(async (event) => {
    const query = getQuery(event);
    const { client, idEntidade } = await requireAuthenticatedEntity(
        event,
        typeof query.id_entidade === "string" ? query.id_entidade : null,
    );
    const id_area = (query.id_area as string) || null;
    const ano_semestre = (query.ano_semestre as string) || null;
    const id_programa = (query.id_programa as string) || null;
    const id_turma = (query.id_turma as string) || null;
    const busca = (query.busca as string) || null;
    const status = (query.status as string) || null;
    const pagina = parseInt(query.pagina as string) || 1;
    const limite = parseInt(query.limite as string) || 20;

    const { data, error } = await client.rpc("aca_get_matriculas_filtradas", {
        p_id_entidade: idEntidade,
        p_id_area: id_area,
        p_ano_semestre: ano_semestre,
        p_id_programa: id_programa,
        p_id_turma: id_turma,
        p_busca: busca || null,
        p_status: status || null,
        p_pagina: pagina,
        p_limite: limite,
    } as any);

    if (error) {
        throw createError({ statusCode: 500, message: error.message });
    }

    return data;
});
