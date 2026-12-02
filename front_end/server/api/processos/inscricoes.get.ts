import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity";

export default defineEventHandler(async (event) => {
  const query = getQuery(event);
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === "string" ? query.id_entidade : null,
  );
  const id_area = (query.id_area as string) || null;
  const ano_semestre = (query.ano_semestre as string) || null;
  const busca = (query.busca as string) || null;
  const pagina = parseInt(query.pagina as string) || 1;
  const limite = parseInt(query.limite as string) || 20;

  const { data, error } = await (client.rpc as any)("aca_get_inscricoes_processos_admin", {
    p_id_entidade: idEntidade,
    p_id_area: id_area,
    p_ano_semestre: ano_semestre,
    p_busca: busca || null,
    p_pagina: pagina,
    p_limite: limite,
  } as any);

  if (error) {
    throw createError({ statusCode: 500, message: error.message });
  }

  return data;
});
