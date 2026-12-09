import { defineEventHandler, readBody } from 'h3'
import { requireAuthenticatedEntity } from '../../utils/authenticatedEntity'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const { client, idEntidade } = await requireAuthenticatedEntity(
    event,
    typeof body?.id_entidade === 'string' ? body.id_entidade : null,
  )

  const idCiclo = typeof body?.id_ciclo === 'string' ? body.id_ciclo.trim() : ''
  const idMatricula = typeof body?.id_matricula === 'string' ? body.id_matricula.trim() : ''
  const idCalendario = typeof body?.id_calendario === 'string' ? body.id_calendario.trim() : ''
  const dataAula = typeof body?.data_aula === 'string' ? body.data_aula.trim() : ''
  const periodo = Number(body?.periodo)
  const status = typeof body?.status === 'string' ? body.status.trim().toUpperCase() : ''
  const observacao = typeof body?.observacao === 'string' ? body.observacao : null

  if (
    !idCiclo ||
    !idMatricula ||
    !idCalendario ||
    !/^\d{4}-\d{2}-\d{2}$/.test(dataAula) ||
    !Number.isInteger(periodo) ||
    !status
  ) {
    return {
      success: false,
      message: 'ciclo, matrícula, calendário, data, período e status são obrigatórios',
    }
  }

  const { data, error } = await (client.rpc as any)('aca_registrar_diario', {
    p_id_entidade: idEntidade,
    p_id_ciclo: idCiclo,
    p_id_matricula: idMatricula,
    p_id_calendario: idCalendario,
    p_data_aula: dataAula,
    p_periodo: periodo,
    p_status: status,
    p_observacao: observacao,
  })

  if (error) {
    return { success: false, message: error.message }
  }

  return data
})

