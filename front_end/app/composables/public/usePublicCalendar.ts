import { ref } from "vue";

export interface PublicCalendarClass {
  id: string;
  data?: string;
  hora_ini?: string;
  hora_fim?: string;
  componente?: string | null;
  docente?: string | null;
  ciclo?: string | null;
  sub_turma?: string | null;
  status?: string | null;
}

export function usePublicCalendar(kind: "ciclo" | "docente", id: string) {
  const loading = ref(true);
  const error = ref<string | null>(null);
  const ciclo = ref<any>(null);
  const docente = ref<any>(null);
  const aulas = ref<PublicCalendarClass[]>([]);

  async function load() {
    if (!id) {
      error.value = "Identificador do calendário não informado.";
      loading.value = false;
      return;
    }

    try {
      const endpoint = kind === "ciclo"
        ? "/api/public/calendario/ciclo"
        : "/api/public/calendario/docente";
      const params = kind === "ciclo" ? { id_ciclo: id } : { id_docente: id };
      const response = await $fetch(endpoint, { params }) as any;

      if (!response?.success) {
        error.value = response?.message || "Erro ao carregar calendário público.";
        return;
      }

      ciclo.value = response.ciclo || null;
      docente.value = response.docente || null;
      aulas.value = response.aulas || [];
    } catch (cause: any) {
      error.value = cause?.data?.message || cause?.message || "Erro de conexão.";
    } finally {
      loading.value = false;
    }
  }

  function formatDate(dateStr?: string) {
    if (!dateStr) return "-";
    return dateStr.split("-").reverse().join("/");
  }

  return { loading, error, ciclo, docente, aulas, load, formatDate };
}
