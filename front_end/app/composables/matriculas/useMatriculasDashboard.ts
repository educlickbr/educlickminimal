import { ref } from "vue";
import type { useMatriculasCore } from "./useMatriculasCore";

export interface MatriculasDashboardResumo {
    total_matriculas: number;
    total_ativas: number;
    total_inativas: number;
    total_canceladas: number;
    percentual_ativas: number;
    ultimos_30_dias: number;
    total_turmas: number;
}

export interface MatriculasDashboardArea {
    id_area: string | null;
    nome_area: string;
    total_matriculas: number;
    total_ativas: number;
    total_turmas: number;
}

export function useMatriculasDashboard(
    core: ReturnType<typeof useMatriculasCore>,
) {
    const loading = ref(false);
    const erro = ref<string | null>(null);
    const semestreReferencia = ref<string | null>(null);
    const resumo = ref<MatriculasDashboardResumo>({
        total_matriculas: 0,
        total_ativas: 0,
        total_inativas: 0,
        total_canceladas: 0,
        percentual_ativas: 0,
        ultimos_30_dias: 0,
        total_turmas: 0,
    });
    const porArea = ref<MatriculasDashboardArea[]>([]);

    async function fetchDashboard(paramsInput?: {
        anoSemestre?: string;
        idPrograma?: string;
        idTurma?: string;
    }) {
        loading.value = true;
        erro.value = null;
        try {
            await core.garantirEntidade();
            const params: Record<string, string> = {};
            if (paramsInput?.anoSemestre) {
                params.ano_semestre = paramsInput.anoSemestre;
            }
            if (paramsInput?.idPrograma) {
                params.id_programa = paramsInput.idPrograma;
            }
            if (paramsInput?.idTurma) {
                params.id_turma = paramsInput.idTurma;
            }

            const res = (await $fetch("/api/matriculas/dashboard", {
                params,
            })) as any;

            if (res?.success && res?.resumo) {
                semestreReferencia.value = res.semestre_referencia || null;
                resumo.value = {
                    total_matriculas: Number(res.resumo.total_matriculas || 0),
                    total_ativas: Number(res.resumo.total_ativas || 0),
                    total_inativas: Number(res.resumo.total_inativas || 0),
                    total_canceladas: Number(res.resumo.total_canceladas || 0),
                    percentual_ativas: Number(res.resumo.percentual_ativas || 0),
                    ultimos_30_dias: Number(res.resumo.ultimos_30_dias || 0),
                    total_turmas: Number(res.resumo.total_turmas || 0),
                };
                porArea.value = Array.isArray(res.por_area) ? res.por_area : [];
            }
        } catch (e: any) {
            console.error("Erro ao carregar dashboard de matrículas:", e);
            erro.value = e?.data?.message || e?.message || "Erro ao carregar indicadores";
        } finally {
            loading.value = false;
        }
    }

    return {
        loading,
        erro,
        semestreReferencia,
        resumo,
        porArea,
        fetchDashboard,
    };
}

export type MatriculasDashboardContext = ReturnType<
    typeof useMatriculasDashboard
>;
