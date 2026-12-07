import { ref, computed } from 'vue'
import { formatInTimeZone } from 'date-fns-tz'

export function useCalendarioSalas() {
	const horarios = ref<any[]>([])
	const reservas = ref<any[]>([])
	const isLoadingHorarios = ref(false)
	const isLoadingReservas = ref(false)

	const availableSalas = computed(() => {
		const unique = new Set(horarios.value.map((h: any) => h.sala_nome))
		return Array.from(unique)
	})

	const fetchHorarios = async (idEntidade: string) => {
		isLoadingHorarios.value = true
		try {
			const data = await $fetch('/api/calendario-salas/horarios', {
				params: { id_entidade: idEntidade },
			})
			horarios.value = (data as any[]) || []
		} finally {
			isLoadingHorarios.value = false
		}
	}

	const fetchSalas = async (idEntidade: string) => {
		return await $fetch('/api/calendario-salas/salas', {
			params: { id_entidade: idEntidade },
		}) as any[]
	}

	const saveSala = async (payload: Record<string, unknown>) => {
		return await $fetch('/api/calendario-salas/salas', {
			method: 'POST',
			body: payload,
		})
	}

	const deleteSala = async (id: string) => {
		return await $fetch('/api/calendario-salas/salas', {
			method: 'DELETE',
			params: { id },
		})
	}

	const fetchHorariosLista = async (idEntidade: string) => {
		return await $fetch('/api/calendario-salas/horarios-lista', {
			params: { id_entidade: idEntidade },
		}) as any[]
	}

	const saveHorario = async (payload: Record<string, unknown>) => {
		return await $fetch('/api/calendario-salas/horarios', {
			method: 'POST',
			body: payload,
		})
	}

	const deleteHorario = async (id: string) => {
		return await $fetch('/api/calendario-salas/horarios', {
			method: 'DELETE',
			params: { id },
		})
	}

	const fetchEventos = async (idEntidade: string, start: string, end: string) => {
		return await $fetch('/api/calendario-salas/eventos', {
			params: { id_entidade: idEntidade, start, end },
		}) as any[]
	}

	const fetchAulas = async (idEntidade: string, start: string, end: string) => {
		return await $fetch('/api/calendario-salas/aulas', {
			params: { id_entidade: idEntidade, start, end },
		}) as any[]
	}

	const createEvento = async (payload: Record<string, unknown>) => {
		return await $fetch('/api/calendario-salas/eventos', {
			method: 'POST',
			body: payload,
		}) as { success: boolean; id?: string; item?: any; message?: string }
	}

	const saveReservas = async (reservasPayload: any[]) => {
		return await $fetch('/api/calendario-salas/reservas', {
			method: 'POST',
			body: { reservas: reservasPayload },
		})
	}

	const deleteReserva = async (id: string) => {
		return await $fetch('/api/calendario-salas/reservas', {
			method: 'DELETE',
			params: { id },
		})
	}

	const fetchReservas = async (idEntidade: string, start: string, end: string) => {
		isLoadingReservas.value = true
		try {
			const data = await $fetch('/api/calendario-salas/reservas', {
				params: { id_entidade: idEntidade, start, end },
			})
			reservas.value = (data as any[]) || []
		} finally {
			isLoadingReservas.value = false
		}
	}

	/**
	 * Busca reserva pelo slot_key (salaId_horarioId) + data
	 */
	const getReservaForSlot = (slotKey: string, day: Date) => {
		const targetDate = formatInTimeZone(day, 'America/Sao_Paulo', 'yyyy-MM-dd')
		return reservas.value.find(
			(r: any) => r.slot_key === slotKey && r.data === targetDate,
		)
	}

	return {
		horarios,
		reservas,
		isLoadingHorarios,
		isLoadingReservas,
		availableSalas,
		fetchHorarios,
		fetchReservas,
		fetchSalas,
		saveSala,
		deleteSala,
		fetchHorariosLista,
		saveHorario,
		deleteHorario,
		fetchEventos,
		fetchAulas,
		createEvento,
		saveReservas,
		deleteReserva,
		getReservaForSlot,
	}
}
