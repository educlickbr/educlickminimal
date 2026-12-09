import { defineEventHandler, getQuery } from "h3"
import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity"

export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === "string" ? query.id_entidade : null,
  )

  const anoSemestre = typeof query.ano_semestre === "string"
    ? query.ano_semestre.trim() || null
    : null
  const idCiclo = typeof query.id_ciclo === "string"
    ? query.id_ciclo.trim() || null
    : null

  const { data, error } = await (client.rpc as any)("aca_get_gestao_faltas_aluno", {
    p_id_entidade: idEntidade,
    p_ano_semestre: anoSemestre,
    p_id_ciclo: idCiclo,
  })

  if (error) {
    return { success: false, message: error.message }
  }

  return data
})
