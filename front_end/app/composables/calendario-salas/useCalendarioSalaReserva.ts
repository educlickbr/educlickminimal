import { computed, ref, watch } from 'vue'
import { format } from 'date-fns'
import { ptBR } from 'date-fns/locale'
import { formatInTimeZone } from 'date-fns-tz'
import { useToast } from '~/composables/useToast'
import { useCalendarioSalas } from '~/composables/calendario-salas/useCalendarioSalas'

export type CalendarioSalaReservaProps = {
	modelValue: boolean
	slotData: any
	day: Date
	existingReserva?: any
	allHorarios: any[]
	allReservas: any[]
	idEntidade: string
}

export type CalendarioSalaReservaEmit = {
	(event: 'update:modelValue', value: boolean): void
	(event: 'refresh'): void
}

export function useCalendarioSalaReserva(
	props: CalendarioSalaReservaProps,
	emit: CalendarioSalaReservaEmit,
) {
	const {
		fetchEventos: fetchEventosApi,
		fetchAulas: fetchAulasApi,
		createEvento,
		saveReservas,
		deleteReserva,
	} = useCalendarioSalas()

	const isLoading = ref(false)
	const isSaving = ref(false)
	const mode = ref<'create' | 'edit'>('create')
	const tipo = ref<'aula' | 'evento'>('evento')

	const eventoModo = ref<'existente' | 'rapido'>('existente')
	const selectedEventoId = ref<string | null>(null)
	const eventoNome = ref('')
	const eventosDisponiveis = ref<any[]>([])

	const selectedAulaId = ref<string | null>(null)
	const aulasDisponiveis = ref<any[]>([])
	const isLoadingAulas = ref(false)

	const observacoes = ref('')
	const scope = ref<'horario' | 'periodo' | 'dia'>('horario')

	watch(() => props.modelValue, (value) => {
		if (value) void initModal()
	})

	const initModal = async () => {
		scope.value = 'horario'
		if (props.existingReserva) {
			mode.value = 'edit'
			tipo.value = props.existingReserva.tipo === 'aula' ? 'aula' : 'evento'
			observacoes.value = props.existingReserva.observacoes || ''
			if (tipo.value === 'evento') {
				selectedEventoId.value = props.existingReserva.id_evento || null
				eventoNome.value = props.existingReserva.evento_nome || ''
				eventoModo.value = selectedEventoId.value ? 'existente' : 'rapido'
			} else {
				selectedAulaId.value = props.existingReserva.id_aula
			}
		} else {
			mode.value = 'create'
			tipo.value = 'evento'
			eventoModo.value = 'existente'
			selectedEventoId.value = null
			eventoNome.value = ''
			observacoes.value = ''
			selectedAulaId.value = null
		}
		await loadOptions()
	}

	const loadOptions = async () => {
		if (tipo.value === 'evento') await loadEventos()
		else await loadAulas()
	}
	watch(tipo, async () => {
		if (props.modelValue) await loadOptions()
	})

	const loadEventos = async () => {
		const day = formatInTimeZone(props.day, 'America/Sao_Paulo', 'yyyy-MM-dd')
		isLoading.value = true
		try {
			eventosDisponiveis.value = (await fetchEventosApi(props.idEntidade, day, day)) || []
		} finally {
			isLoading.value = false
		}
	}

	const loadAulas = async () => {
		const day = formatInTimeZone(props.day, 'America/Sao_Paulo', 'yyyy-MM-dd')
		isLoadingAulas.value = true
		try {
			aulasDisponiveis.value = (await fetchAulasApi(props.idEntidade, day, day)) || []
		} finally {
			isLoadingAulas.value = false
		}
	}

	const compatAula = (aula: any): 'ok' | 'partial' | 'mismatch' => {
		if (!props.slotData) return 'mismatch'
		const slotIni = props.slotData.hora_ini || ''
		const slotFim = props.slotData.hora_fim || ''
		const aulaIni = aula.hora_ini?.substring(0, 5) || ''
		const aulaFim = aula.hora_fim?.substring(0, 5) || ''
		if (aulaIni === slotIni) return 'ok'
		if (aulaIni <= slotIni && aulaFim >= slotFim) return 'partial'
		return 'mismatch'
	}

	const compatLabel = (value: string) =>
		value === 'ok' ? '✅ Encaixa' : value === 'partial' ? '⚠️ Janela maior' : '❌ Horário diferente'
	const compatBadge = (value: string) =>
		value === 'ok'
			? 'bg-emerald-500/10 border-emerald-500/20 text-emerald-500'
			: value === 'partial'
				? 'bg-amber-500/10 border-amber-500/20 text-amber-500'
				: 'bg-red-500/10 border-red-500/20 text-red-500'

	const targetSlots = computed(() => {
		if (!props.slotData) return []
		const salaId = props.slotData.sala_id
		if (scope.value === 'horario') return [props.slotData]
		if (scope.value === 'periodo') {
			return props.allHorarios.filter((h: any) =>
				h.sala_id === salaId && h.turno_nome === props.slotData.turno_nome && !h.is_intervalo,
			)
		}
		return props.allHorarios.filter((h: any) => h.sala_id === salaId && !h.is_intervalo)
	})

	const checkConflict = (selectedScope: 'horario' | 'periodo' | 'dia'): boolean => {
		const salaId = props.slotData?.sala_id
		let slots: any[] = []
		if (selectedScope === 'horario') slots = [props.slotData]
		else if (selectedScope === 'periodo') {
			slots = props.allHorarios.filter((h: any) =>
				h.sala_id === salaId && h.turno_nome === props.slotData?.turno_nome && !h.is_intervalo,
			)
		} else {
			slots = props.allHorarios.filter((h: any) => h.sala_id === salaId && !h.is_intervalo)
		}
		const day = formatInTimeZone(props.day, 'America/Sao_Paulo', 'yyyy-MM-dd')
		const existing = props.allReservas.filter((reserva: any) => reserva.data === day)
		return slots.some((slot: any) => {
			const conflict = existing.find((reserva: any) =>
				reserva.id_sala === slot.sala_id && reserva.id_horario === slot.horario_id,
			)
			return Boolean(conflict && (!props.existingReserva || conflict.id !== props.existingReserva.id))
		})
	}

	const isPeriodoDisabled = computed(() => checkConflict('periodo'))
	const isDiaDisabled = computed(() => checkConflict('dia'))

	const save = async () => {
		if (tipo.value === 'evento') {
			if (eventoModo.value === 'existente' && !selectedEventoId.value) {
				useToast().showToast('Selecione um evento', { type: 'error' })
				return
			}
			if (eventoModo.value === 'rapido' && !eventoNome.value.trim()) {
				useToast().showToast('Informe o nome do evento', { type: 'error' })
				return
			}
		}
		if (tipo.value === 'aula' && !selectedAulaId.value) {
			useToast().showToast('Selecione uma aula', { type: 'error' })
			return
		}

		isSaving.value = true
		try {
			let eventoId = selectedEventoId.value
			if (tipo.value === 'evento' && eventoModo.value === 'rapido') {
				const day = formatInTimeZone(props.day, 'America/Sao_Paulo', 'yyyy-MM-dd')
				const created = await createEvento({
					id_entidade: props.idEntidade,
					nome_evento: eventoNome.value.trim(),
					data: day,
				})
				if (!created.success || !created.id) {
					throw new Error(created.message || 'Não foi possível criar o evento')
				}
				eventoId = created.id || null
			}

			const day = formatInTimeZone(props.day, 'America/Sao_Paulo', 'yyyy-MM-dd')
			const payload = (targetSlots.value || []).map((slot: any) => ({
				id_entidade: props.idEntidade,
				id_sala: slot.sala_id,
				id_horario: slot.horario_id,
				data: day,
				status: 'reservado',
				tipo: tipo.value,
				id_evento: tipo.value === 'evento' ? eventoId : null,
				id_aula: tipo.value === 'aula' ? selectedAulaId.value : null,
				observacoes: observacoes.value,
				reserva_escopo: scope.value,
			}))
			await saveReservas(payload)
			useToast().showToast('Reserva salva com sucesso', { type: 'success' })
			emit('refresh')
			emit('update:modelValue', false)
		} catch (error: any) {
			useToast().showToast('Erro ao salvar: ' + error.message, { type: 'error' })
		} finally {
			isSaving.value = false
		}
	}

	const showConfirmDelete = ref(false)
	const deleteScope = ref<'horario' | 'periodo' | 'dia'>('horario')

	const handleDeleteClick = () => {
		showConfirmDelete.value = true
		deleteScope.value = 'horario'
	}

	const handleDeleteScopeClick = (selectedScope: 'horario' | 'periodo' | 'dia', enabled: boolean) => {
		if (enabled) deleteScope.value = selectedScope
	}

	const getDeleteTargetIds = (): string[] => {
		const reserva = props.existingReserva
		if (!reserva) return []
		if (deleteScope.value === 'horario') return [reserva.id]

		const grupoId = reserva.reserva_grupo_id
		if (!grupoId) return [reserva.id]
		const day = formatInTimeZone(props.day, 'America/Sao_Paulo', 'yyyy-MM-dd')
		return props.allReservas
			.filter((item: any) => {
				if (item.reserva_grupo_id !== grupoId || item.data !== day) return false
				if (deleteScope.value === 'periodo') {
					const slotHorario = props.allHorarios.find((h: any) => h.horario_id === item.id_horario)
					const currentHorario = props.allHorarios.find((h: any) => h.horario_id === reserva.id_horario)
					return slotHorario?.turno_nome === currentHorario?.turno_nome
				}
				return true
			})
			.map((item: any) => item.id)
	}

	const grupoSlotsCount = computed(() => {
		const reserva = props.existingReserva
		if (!reserva?.reserva_grupo_id) return 1
		const day = formatInTimeZone(props.day, 'America/Sao_Paulo', 'yyyy-MM-dd')
		return props.allReservas.filter((item: any) =>
			item.reserva_grupo_id === reserva.reserva_grupo_id && item.data === day,
		).length
	})

	const horariosPorTurno = computed(() => {
		const map: Record<string, number> = {}
		for (const horario of props.allHorarios) {
			if (!horario.is_intervalo) map[horario.turno_nome] = (map[horario.turno_nome] || 0) + 1
		}
		return map
	})

	const horariosTotalDia = computed(() =>
		Object.values(horariosPorTurno.value).reduce((total, amount) => total + amount, 0),
	)

	const canPeriodo = computed(() => {
		const reserva = props.existingReserva
		if (!reserva?.reserva_grupo_id) return false
		const day = formatInTimeZone(props.day, 'America/Sao_Paulo', 'yyyy-MM-dd')
		const grupo = props.allReservas.filter((item: any) =>
			item.reserva_grupo_id === reserva.reserva_grupo_id && item.data === day,
		)
		const turnos = new Set(grupo.map((item: any) =>
			props.allHorarios.find((h: any) => h.horario_id === item.id_horario)?.turno_nome,
		))
		if (turnos.size !== 1) return false
		const turno = [...turnos][0]
		const total = horariosPorTurno.value[turno] || 0
		return grupo.length >= total && total > 1
	})

	const canDia = computed(() => {
		const reserva = props.existingReserva
		if (!reserva?.reserva_grupo_id) return false
		const day = formatInTimeZone(props.day, 'America/Sao_Paulo', 'yyyy-MM-dd')
		const grupoCount = props.allReservas.filter((item: any) =>
			item.reserva_grupo_id === reserva.reserva_grupo_id && item.data === day,
		).length
		return grupoCount >= horariosTotalDia.value && horariosTotalDia.value > 1
	})

	const confirmRemove = async () => {
		const targetIds = getDeleteTargetIds()
		if (!targetIds.length) return
		isSaving.value = true
		try {
			for (const id of targetIds) await deleteReserva(id)
			useToast().showToast(`${targetIds.length} reserva(s) excluída(s)`, { type: 'info' })
			emit('refresh')
			emit('update:modelValue', false)
		} catch (error: any) {
			useToast().showToast('Erro ao excluir: ' + error.message, { type: 'error' })
		} finally {
			isSaving.value = false
			showConfirmDelete.value = false
		}
	}

	const close = () => emit('update:modelValue', false)
	const dayFormatted = computed(() =>
		props.day ? format(props.day, "dd 'de' MMMM 'de' yyyy", { locale: ptBR }) : '',
	)

	return {
		isLoading,
		isSaving,
		mode,
		tipo,
		eventoModo,
		selectedEventoId,
		eventoNome,
		eventosDisponiveis,
		selectedAulaId,
		aulasDisponiveis,
		isLoadingAulas,
		observacoes,
		scope,
		compatAula,
		compatLabel,
		compatBadge,
		isPeriodoDisabled,
		isDiaDisabled,
		save,
		showConfirmDelete,
		deleteScope,
		handleDeleteClick,
		handleDeleteScopeClick,
		grupoSlotsCount,
		canPeriodo,
		canDia,
		confirmRemove,
		close,
		dayFormatted,
	}
}
