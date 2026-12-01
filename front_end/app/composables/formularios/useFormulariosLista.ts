/**
 * useFormulariosLista
 *
 * Composable para a lista de formulários salvos + context fetching.
 */

import { ref } from "vue";

export interface FormularioSalvo {
  area_id: string | null;
  programa_id: string | null;
  tipo_proc: string;
  tipo_cand: string;
  total_campos: number;
  escopo: "area" | "programa" | "global";
  contexto_tipo: "area" | "programa" | "global";
  contexto_nome: string;
}

export const labelTipoProc: Record<string, string> = {
  matricula: "Matrícula",
  seletivo: "Processo Seletivo",
};
export const labelTipoCand: Record<string, string> = {
  estudante: "Estudante",
  docente: "Docente",
  externo: "Externo",
};

export function useFormulariosLista(deps: {
  garantirEntidade: () => Promise<string>;
}) {
  const formulariosSalvos = ref<FormularioSalvo[]>([]);
  const loading = ref(false);

  // Contexts
  const areas = ref<any[]>([]);
  const programas = ref<any[]>([]);
  const loadingContexts = ref(false);

  async function fetchFormulariosSalvos() {
    loading.value = true;
    try {
      await deps.garantirEntidade();
      const res = (await $fetch("/api/formularios", {
      })) as any;
      formulariosSalvos.value = Array.isArray(res?.data) ? res.data : [];
    } catch {
      formulariosSalvos.value = [];
    } finally {
      loading.value = false;
    }
  }

  async function fetchContexts() {
    loadingContexts.value = true;
    try {
      await deps.garantirEntidade();
      const res = (await $fetch("/api/formularios/contextos")) as any;
      areas.value = res?.areas || [];
      programas.value = res?.programas || [];
    } catch {
      // silently fail
    } finally {
      loadingContexts.value = false;
    }
  }

  return {
    formulariosSalvos,
    loading,
    areas,
    programas,
    loadingContexts,
    fetchFormulariosSalvos,
    fetchContexts,
  };
}
