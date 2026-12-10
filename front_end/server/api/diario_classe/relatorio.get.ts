import { defineEventHandler, getQuery } from "h3"
import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity"

export default defineEventHandler(async (event) => {
  const query = getQuery(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof query.id_entidade === "string" ? query.id_entidade : null,
  )

  const idCiclo = typeof query.id_ciclo === "string" ? query.id_ciclo.trim() : ""
  const idMatricula = typeof query.id_matricula === "string" ? query.id_matricula.trim() : ""

  if (!idCiclo || !idMatricula) {
    return {
      success: false,
      message: "id_ciclo e id_matricula são obrigatórios",
    }
  }

  const { data, error } = await (client.rpc as any)("aca_get_diario_aluno_relatorio", {
    p_id_entidade: idEntidade,
    p_id_ciclo: idCiclo,
    p_id_matricula: idMatricula,
  })

  if (error) {
    return { success: false, message: error.message }
  }

  return data
})
