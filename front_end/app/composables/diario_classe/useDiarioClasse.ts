import { format } from "date-fns";
import { computed, ref } from "vue";
import { useOfertaCore } from "~/composables/academico_oferta/useOfertaCore";

type DiarioStatus = "P" | "F" | "J" | "A";

type DiarioPeriodo = {
    periodo: number;
    id?: string | null;
    id_calendario?: string | null;
    status?: DiarioStatus | null;
    observacao?: string | null;
    criado_por?: string | null;
    criado_em?: string | null;
    modificado_por?: string | null;
    modificado_em?: string | null;
};

type DiarioItem = {
    id_matricula: string;
    id_estudante: string;
    nome_estudante: string;
    email_estudante?: string | null;
    id_programa?: string | null;
    programa?: string | null;
    status_matricula?: string | null;
    periodos: DiarioPeriodo[];
};

const statusOptions = [
    { value: "P", label: "PRESENTE" },
    { value: "F", label: "FALTOU" },
    { value: "J", label: "JUSTIFICADO" },
    { value: "A", label: "ABONADO" },
];

function asArray(value: unknown): any[] {
    return Array.isArray(value) ? value : [];
}

function cycleLabel(ciclo: any): string {
    const modulo = ciclo?.aca_modulo?.nome_modulo || ciclo?.nome_modulo;
    const descricao = ciclo?.descricao || ciclo?.titulo || "Ciclo sem descrição";
    const periodos = Number(ciclo?.quantidade_periodos || 1);
    return `${descricao}${modulo ? ` · ${modulo}` : ""} · ${periodos} período${periodos === 1 ? "" : "s"}`;
}

function programLabel(programa: any): string {
    return programa?.descricao || programa?.nome || programa?.titulo || "Programa sem descrição";
}

function formatDataBr(isoDate: string | null | undefined): string {
    if (!isoDate) return "—";
    const match = String(isoDate).trim().match(/^(\d{4})-(\d{2})-(\d{2})/);
    if (!match) return String(isoDate);
    return `${match[3]}/${match[2]}/${match[1]}`;
}

export function useDiarioClasse() {
    const core = useOfertaCore();
    const { showToast } = useToast();

    const ciclos = ref<any[]>([]);
    const programas = ref<any[]>([]);
    const pauta = ref<any | null>(null);
    const cicloId = ref("");
    const programaId = ref("");
    const busca = ref("");
    const dataAula = ref(format(new Date(), "yyyy-MM-dd"));
    const fotos = ref<Record<string, string>>({});
    const loadingCatalogos = ref(false);
    const loading = ref(false);
    const savingKey = ref<string | null>(null);
    const error = ref("");
    const initialized = ref(false);
    const relatorio = ref<any | null>(null);
    const relatorioLoading = ref(false);
    const relatorioError = ref("");

    const cicloOptions = computed(() =>
        ciclos.value.map((ciclo) => ({
            value: String(ciclo.id),
            label: cycleLabel(ciclo),
        })),
    );

    const programaOptions = computed(() => [
        { value: "", label: "TODOS OS PROGRAMAS" },
        ...programas.value.map((programa) => ({
            value: String(programa.id),
            label: programLabel(programa),
        })),
    ]);

    const itens = computed<DiarioItem[]>(() => asArray(pauta.value?.itens));
    const aulas = computed<any[]>(() => asArray(pauta.value?.aulas));
    const temAula = computed(() => pauta.value?.tem_aula === true);
    const quantidadePeriodos = computed(() =>
        Number(pauta.value?.ciclo?.quantidade_periodos || 0),
    );

    function getInitial(nome: string | null | undefined) {
        return (nome || "?").charAt(0).toUpperCase();
    }

    async function fetchFotos(items: DiarioItem[]) {
        if (!items.length) return;
        try {
            const fotoResponse = (await $fetch("/api/diario_classe/fotos", {
                params: {
                    id_ciclo: cicloId.value,
                    data_aula: dataAula.value,
                },
            })) as any;
            const fotosPorMatricula = new Map(
                asArray(fotoResponse?.itens)
                    .filter((item: any) => item?.id_matricula && item?.id_foto)
                    .map((item: any) => [String(item.id_matricula), String(item.id_foto)]),
            );
            const itemsWithPhoto = items.filter((item) => fotosPorMatricula.has(item.id_matricula));

            await Promise.all(
                itemsWithPhoto.map(async (item) => {
                    try {
                        const response = (await $fetch("/api/r2/sign", {
                            params: { id: fotosPorMatricula.get(item.id_matricula) },
                        })) as any;
                        if (response?.signedUrl) {
                            fotos.value[item.id_matricula] = response.signedUrl;
                        }
                    } catch {
                        // Um arquivo ausente não impede a pauta de carregar.
                    }
                }),
            );
        } catch {
            // A pauta continua utilizável com o avatar de inicial.
        }
    }

    async function loadCatalogos() {
        loadingCatalogos.value = true;
        error.value = "";
        try {
            const idEntidade = await core.garantirEntidade();
            const [ciclosResponse, programasResponse] = await Promise.all([
                $fetch("/api/academico_oferta/ciclos", {
                    params: { id_entidade: idEntidade },
                }),
                $fetch("/api/programas", {
                    params: { id_entidade: idEntidade, page: 1, limit: 100 },
                }),
            ]);

            ciclos.value = asArray((ciclosResponse as any)?.itens);
            const programasData = (programasResponse as any)?.itens;
            programas.value = asArray(programasData);

            if (!cicloId.value && ciclos.value[0]?.id) {
                cicloId.value = String(ciclos.value[0].id);
                const dataInicial = ciclos.value[0].data_ini;
                if (typeof dataInicial === "string" && /^\d{4}-\d{2}-\d{2}/.test(dataInicial)) {
                    dataAula.value = dataInicial.slice(0, 10);
                }
            }

            initialized.value = true;
        } catch (cause: any) {
            error.value = cause?.data?.message || cause?.message || "Não foi possível carregar os filtros.";
            showToast(error.value, { type: "error" });
        } finally {
            loadingCatalogos.value = false;
        }
    }

    async function carregarPauta() {
        if (!cicloId.value || !/^\d{4}-\d{2}-\d{2}$/.test(dataAula.value)) {
            pauta.value = null;
            error.value = "Selecione um ciclo e uma data válida para consultar o diário.";
            return;
        }

        loading.value = true;
        error.value = "";
        try {
            const response = (await $fetch("/api/diario_classe", {
                params: {
                    id_ciclo: cicloId.value,
                    data_aula: dataAula.value,
                    id_programa: programaId.value || undefined,
                    busca: busca.value.trim() || undefined,
                },
            })) as any;

            if (!response?.success) {
                throw new Error(response?.message || "Não foi possível consultar o Diário de Classe.");
            }
            pauta.value = response;
            fotos.value = {};
            await fetchFotos(asArray(response.itens));
        } catch (cause: any) {
            pauta.value = null;
            error.value = cause?.data?.message || cause?.message || "Não foi possível consultar o Diário de Classe.";
            showToast(error.value, { type: "error" });
        } finally {
            loading.value = false;
        }
    }

    async function salvarStatus(
        item: DiarioItem,
        periodo: DiarioPeriodo,
        status: string,
        observacao: string | null = null,
        options: { notify?: boolean } = {},
    ): Promise<boolean> {
        const idCalendario = periodo.id_calendario || aulas.value[0]?.id;
        if (!idCalendario) {
            showToast("Não há aula de calendário associada a esta data.", { type: "warning" });
            return false;
        }
        if (!["P", "F", "J", "A"].includes(status)) return false;

        const key = `${item.id_matricula}:${periodo.periodo}`;
        savingKey.value = key;
        try {
            const response = (await $fetch("/api/diario_classe", {
                method: "POST",
                body: {
                    id_ciclo: cicloId.value,
                    id_matricula: item.id_matricula,
                    id_calendario: idCalendario,
                    data_aula: dataAula.value,
                    periodo: periodo.periodo,
                    status,
                    observacao,
                },
            })) as any;

            if (!response?.success) {
                throw new Error(response?.message || "Não foi possível salvar a frequência.");
            }

            Object.assign(periodo, response.item || {}, {
                status,
                observacao: status === "P" || status === "F" ? null : observacao,
            });
            if (options.notify !== false) {
                showToast("Frequência salva.", { type: "success", duration: 1800 });
            }
            return true;
        } catch (cause: any) {
            error.value = cause?.data?.message || cause?.message || "Não foi possível salvar a frequência.";
            showToast(error.value, { type: "error" });
            return false;
        } finally {
            savingKey.value = null;
        }
    }

    async function carregarRelatorio(idMatricula: string) {
        relatorioLoading.value = true;
        relatorioError.value = "";
        relatorio.value = null;
        try {
            const response = (await $fetch("/api/diario_classe/relatorio", {
                params: {
                    id_ciclo: cicloId.value,
                    id_matricula: idMatricula,
                },
            })) as any;

            if (!response?.success) {
                throw new Error(response?.message || "Não foi possível carregar o relatório de frequência.");
            }
            relatorio.value = response;
            return response;
        } catch (cause: any) {
            relatorioError.value = cause?.data?.message || cause?.message || "Não foi possível carregar o relatório de frequência.";
            return null;
        } finally {
            relatorioLoading.value = false;
        }
    }

    async function init() {
        if (!initialized.value) await loadCatalogos();
        if (cicloId.value) await carregarPauta();
    }

    return {
        ciclos,
        programas,
        pauta,
        cicloId,
        programaId,
        busca,
        dataAula,
        fotos,
        loadingCatalogos,
        loading,
        savingKey,
        error,
        initialized,
        relatorio,
        relatorioLoading,
        relatorioError,
        cicloOptions,
        programaOptions,
        itens,
        aulas,
        temAula,
        quantidadePeriodos,
        statusOptions,
        loadCatalogos,
        carregarPauta,
        salvarStatus,
        carregarRelatorio,
        getInitial,
        formatDataBr,
        init,
    };
}
