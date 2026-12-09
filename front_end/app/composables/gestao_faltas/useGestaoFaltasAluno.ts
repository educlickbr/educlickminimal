import { addDays, format, parseISO } from "date-fns"
import { computed, ref } from "vue"
import { fromInputToIso, formatDate, formatDateTime } from "~/utils/date"

export type GestaoFaltasTab = "diario" | "justificativas" | "atestados"

export interface GestaoFaltasAlunoContexto {
  id_ciclo: string
  descricao: string | null
  ano_semestre: string | null
  data_inicio: string | null
  data_fim: string | null
  quantidade_periodos: number
  quantidade_matriculas: number
}

export interface GestaoFaltasPeriodo {
  periodo: number
  id_diario: string | null
  status: "P" | "F" | "J" | "A" | "AGUARDANDO"
  observacao?: string | null
  carga_horaria_minutos: number
  solicitacao?: {
    id: string
    tipo: "justificativa" | "atestado"
    status: string
    motivo?: string | null
    observacao_admin?: string | null
    decisao?: string | null
  } | null
}

export interface GestaoFaltasRegistro {
  data_aula: string
  carga_horaria_dia_minutos: number
  minutos_faltados: number
  periodos: GestaoFaltasPeriodo[]
}

export interface GestaoFaltasMatricula {
  id_matricula: string
  id_programa: string | null
  programa: string
  status_matricula: string | null
  resumo: {
    carga_total_minutos: number
    minutos_faltados: number
    horas_faltadas: number
    percentual_faltas: number
    percentual_presenca: number
    presencas: number
    faltas: number
    justificadas: number
    abonadas: number
    aguardando: number
  }
  registros: GestaoFaltasRegistro[]
}

export interface GestaoFaltasSolicitacao {
  id: string
  tipo: "justificativa" | "atestado"
  modalidade_atestado: "dias" | "horas"
  inicio_em: string
  fim_em: string
  motivo: string
  status: string
  observacao_admin?: string | null
  criado_em: string
  analisado_em?: string | null
  total_diario: number
  arquivos: Array<{
    id: string
    id_arquivo: string
    tipo_arquivo: string
    nome_original?: string | null
    mimetype?: string | null
  }>
}

function asArray(value: unknown): any[] {
  return Array.isArray(value) ? value : []
}

export function useGestaoFaltasAluno() {
  const activeTab = ref<GestaoFaltasTab>("diario")
  const anoSemestre = ref("")
  const cicloId = ref("")
  const data = ref<any | null>(null)
  const loading = ref(false)
  const submitting = ref(false)
  const error = ref("")
  const modalOpen = ref(false)
  const modalTipo = ref<"justificativa" | "atestado">("justificativa")

  const contextos = computed<GestaoFaltasAlunoContexto[]>(() => asArray(data.value?.contextos))
  const matriculas = computed<GestaoFaltasMatricula[]>(() => asArray(data.value?.matriculas))
  const solicitacoes = computed<GestaoFaltasSolicitacao[]>(() => asArray(data.value?.solicitacoes))
  const justificativas = computed(() => solicitacoes.value.filter((item) => item.tipo === "justificativa"))
  const atestados = computed(() => solicitacoes.value.filter((item) => item.tipo === "atestado"))

  const anoSemestreOptions = computed(() => {
    const values = [...new Set(contextos.value.map((item) => item.ano_semestre).filter(Boolean))] as string[]
    return values.map((value) => ({ value, label: value }))
  })

  const cicloOptions = computed(() => contextos.value
    .filter((item) => !anoSemestre.value || item.ano_semestre === anoSemestre.value)
    .map((item) => ({
      value: item.id_ciclo,
      label: item.descricao || "Ciclo sem descrição",
    })))

  const cicloSelecionado = computed(() => contextos.value.find((item) => item.id_ciclo === cicloId.value) || null)

  const resumoGeral = computed(() => {
    return matriculas.value.reduce(
      (acc, matricula) => {
        acc.carga_total_minutos += Number(matricula.resumo?.carga_total_minutos || 0)
        acc.minutos_faltados += Number(matricula.resumo?.minutos_faltados || 0)
        acc.presencas += Number(matricula.resumo?.presencas || 0)
        acc.faltas += Number(matricula.resumo?.faltas || 0)
        acc.justificadas += Number(matricula.resumo?.justificadas || 0)
        acc.abonadas += Number(matricula.resumo?.abonadas || 0)
        acc.aguardando += Number(matricula.resumo?.aguardando || 0)
        return acc
      },
      {
        carga_total_minutos: 0,
        minutos_faltados: 0,
        presencas: 0,
        faltas: 0,
        justificadas: 0,
        abonadas: 0,
        aguardando: 0,
      },
    )
  })

  const percentualFaltas = computed(() => {
    if (!resumoGeral.value.carga_total_minutos) return 0
    return Math.round(
      Math.min(resumoGeral.value.minutos_faltados / resumoGeral.value.carga_total_minutos, 1) * 10000,
    ) / 100
  })

  const percentualPresenca = computed(() => Math.round((100 - percentualFaltas.value) * 100) / 100)

  async function carregar(options: { ano?: string | null; ciclo?: string | null } = {}) {
    loading.value = true
    error.value = ""
    try {
      const response = await $fetch("/api/gestao_faltas", {
        params: {
          ano_semestre: (options.ano ?? anoSemestre.value) || undefined,
          id_ciclo: (options.ciclo ?? cicloId.value) || undefined,
        },
      }) as any

      if (!response?.success) {
        throw new Error(response?.message || "Não foi possível carregar sua frequência.")
      }

      data.value = response
      if (!anoSemestre.value && response?.id_ciclo_selecionado) {
        const selected = asArray(response.contextos).find((item: any) => item.id_ciclo === response.id_ciclo_selecionado)
        anoSemestre.value = selected?.ano_semestre || ""
      }
      if (!cicloId.value && response?.id_ciclo_selecionado) {
        cicloId.value = String(response.id_ciclo_selecionado)
      }
    } catch (cause: any) {
      data.value = null
      error.value = cause?.data?.message || cause?.message || "Não foi possível carregar sua frequência."
    } finally {
      loading.value = false
    }
  }

  async function selecionarAnoSemestre(value: string) {
    anoSemestre.value = value
    const first = contextos.value.find((item) => item.ano_semestre === value)
    cicloId.value = first?.id_ciclo || ""
    await carregar({ ano: value || null, ciclo: cicloId.value || null })
  }

  async function selecionarCiclo(value: string) {
    cicloId.value = value
    const context = contextos.value.find((item) => item.id_ciclo === value)
    if (context?.ano_semestre) anoSemestre.value = context.ano_semestre
    await carregar({ ano: anoSemestre.value || null, ciclo: value || null })
  }

  function abrirModal(tipo: "justificativa" | "atestado") {
    modalTipo.value = tipo
    modalOpen.value = true
  }

  function fecharModal() {
    modalOpen.value = false
  }

  async function criarSolicitacao(payload: {
    tipo: "justificativa" | "atestado"
    modalidade_atestado: "dias" | "horas"
    data_inicio: string
    data_fim?: string
    hora_inicio?: string
    hora_fim?: string
    motivo: string
  }) {
    const dataInicio = payload.data_inicio
    const dataFim = payload.data_fim || dataInicio
    const inicioLocal = payload.modalidade_atestado === "horas"
      ? `${dataInicio}T${payload.hora_inicio || "00:00"}`
      : `${dataInicio}T00:00`
    const fimLocal = payload.modalidade_atestado === "horas"
      ? `${dataInicio}T${payload.hora_fim || "00:00"}`
      : `${format(addDays(parseISO(dataFim), 1), "yyyy-MM-dd")}T00:00`
    const inicioEm = fromInputToIso(inicioLocal)
    const fimEm = fromInputToIso(fimLocal)

    if (!inicioEm || !fimEm) throw new Error("Informe um intervalo válido.")

    submitting.value = true
    try {
      const response = await $fetch("/api/gestao_faltas", {
        method: "POST",
        body: {
          tipo: payload.tipo,
          modalidade_atestado: payload.modalidade_atestado,
          inicio_em: inicioEm,
          fim_em: fimEm,
          motivo: payload.motivo.trim(),
          idempotency_key: crypto.randomUUID(),
        },
      }) as any

      if (!response?.success) throw new Error(response?.message || "Não foi possível enviar a solicitação.")
      modalOpen.value = false
      await carregar()
      return true
    } finally {
      submitting.value = false
    }
  }

  function statusLabel(status: string | null | undefined) {
    return {
      P: "PRESENTE",
      F: "FALTOU",
      J: "JUSTIFICADO",
      A: "ABONADO",
      AGUARDANDO: "AGUARDANDO",
    }[String(status || "").toUpperCase()] || "—"
  }

  function statusVariant(status: string | null | undefined): "success" | "warning" | "danger" | "neutral" {
    switch (String(status || "").toUpperCase()) {
      case "P": return "success"
      case "F": return "danger"
      case "J": return "warning"
      case "A": return "warning"
      default: return "neutral"
    }
  }

  function solicitacaoStatusLabel(status: string | null | undefined) {
    return {
      aguardando: "AGUARDANDO ANÁLISE",
      aprovada: "APROVADA",
      rejeitada: "REJEITADA",
      cancelada: "CANCELADA",
    }[String(status || "").toLowerCase()] || String(status || "—")
  }

  function solicitacaoStatusVariant(status: string | null | undefined): "success" | "warning" | "danger" | "neutral" {
    switch (String(status || "").toLowerCase()) {
      case "aprovada": return "success"
      case "rejeitada":
      case "cancelada": return "danger"
      case "aguardando": return "warning"
      default: return "neutral"
    }
  }

  return {
    activeTab,
    anoSemestre,
    cicloId,
    data,
    loading,
    submitting,
    error,
    modalOpen,
    modalTipo,
    contextos,
    matriculas,
    solicitacoes,
    justificativas,
    atestados,
    anoSemestreOptions,
    cicloOptions,
    cicloSelecionado,
    resumoGeral,
    percentualFaltas,
    percentualPresenca,
    carregar,
    selecionarAnoSemestre,
    selecionarCiclo,
    abrirModal,
    fecharModal,
    criarSolicitacao,
    statusLabel,
    statusVariant,
    solicitacaoStatusLabel,
    solicitacaoStatusVariant,
    formatDate,
    formatDateTime,
  }
}
