import { defineEventHandler, readBody } from "h3"
import { requireAuthenticatedEntity } from "../../utils/authenticatedEntity"

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof body?.id_entidade === "string" ? body.id_entidade : null,
  )

  const tipo = typeof body?.tipo === "string" ? body.tipo.trim() : ""
  const modalidade = typeof body?.modalidade_atestado === "string"
    ? body.modalidade_atestado.trim()
    : "dias"
  const motivo = typeof body?.motivo === "string" ? body.motivo.trim() : ""
  const inicio = typeof body?.inicio_em === "string" ? body.inicio_em : ""
  const fim = typeof body?.fim_em === "string" ? body.fim_em : ""
  const idempotencyKey = typeof body?.idempotency_key === "string"
    ? body.idempotency_key.trim() || null
    : null
  const arquivos = Array.isArray(body?.id_arquivos) ? body.id_arquivos : []

  if (!tipo || !inicio || !fim || !motivo) {
    return {
      success: false,
      message: "Tipo, intervalo e motivo são obrigatórios.",
    }
  }

  const { data, error } = await (client.rpc as any)("aca_criar_justificativa_atestado_aluno", {
    p_id_entidade: idEntidade,
    p_tipo: tipo,
    p_modalidade_atestado: modalidade,
    p_inicio_em: inicio,
    p_fim_em: fim,
    p_motivo: motivo,
    p_idempotency_key: idempotencyKey,
    p_id_arquivos: arquivos,
  })

  if (error) {
    return { success: false, message: error.message }
  }

  return data
})
