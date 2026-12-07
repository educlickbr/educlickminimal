import { computed, ref, watch, type Ref } from "vue";

export interface CatalogArea {
    id: string;
    nome_area: string;
}

export interface CatalogPrograma {
    id: string;
    id_area: string | null;
    nome_area: string | null;
    nome_display: string;
    nome_processo: string | null;
    descricao: string | null;
    exige_processo_seletivo: boolean;
    gratuito: boolean | null;
    processo_seletivo_fim: string | null;
    data_inicio_aula: string | null;
    matricula_inicio: string | null;
    carga_horaria_total_horas: number | null;
    id_processo_seletivo?: string;
}

export interface CatalogOferta {
    id: string;
    slug: string;
    nome_curto: string | null;
    valor_centavos: number;
    tipo_pagamento: string | null;
    parcelamento_maximo: number | null;
    recorrencia_periodo: string | null;
    recorrencia_intervalo: number | null;
    disponivel_ate: string | null;
    produto_id: string;
    nome_produto: string | null;
    programa_id: string;
    programa_descricao: string | null;
    gratuito: boolean | null;
    exige_processo_seletivo: boolean;
    nome_curso: string | null;
    area_id: string | null;
    nome_area: string | null;
    processo_seletivo: {
        id: string;
        nome_processo: string | null;
        data_inicio: string | null;
        data_fim: string | null;
    } | null;
}

export interface CatalogCta {
    key: string;
    label: string;
    href: string;
}

export interface CatalogPartialError {
    resource: "programas" | "áreas" | "ofertas" | "inscrições";
    message: string;
}

type CatalogUser = unknown;

function userId(value: unknown): string | undefined {
    if (!value || typeof value !== "object") return undefined;
    const candidate = value as { id?: unknown; sub?: unknown };
    const id = candidate.id ?? candidate.sub;
    return typeof id === "string" && id.length > 0 ? id : undefined;
}

interface CatalogEnvelope<T> {
    success?: boolean;
    itens?: T[];
    message?: string;
}

function asItems<T>(payload: unknown): T[] | null {
    if (Array.isArray(payload)) return payload as T[];
    if (!payload || typeof payload !== "object") return null;
    const envelope = payload as CatalogEnvelope<T>;
    return envelope.success === true && Array.isArray(envelope.itens)
        ? envelope.itens
        : null;
}

function payloadMessage(payload: unknown, fallback: string): string {
    if (payload && typeof payload === "object" && "message" in payload) {
        const message = (payload as { message?: unknown }).message;
        if (typeof message === "string" && message.trim()) return message;
    }
    return fallback;
}

function internalLoginUrl(target: string): string {
    const safeTarget = target.startsWith("/") && !target.startsWith("//")
        ? target
        : "/oferta";
    return `/auth/login?redirectTo=${encodeURIComponent(safeTarget)}`;
}

export function useCatalogoPublico(
    idEntidade: Ref<string | undefined>,
    user: Ref<CatalogUser>,
) {
    const loading = ref(true);
    const error = ref<string | null>(null);
    const programas = ref<CatalogPrograma[]>([]);
    const areas = ref<CatalogArea[]>([]);
    const ofertas = ref<CatalogOferta[]>([]);
    const inscritos = ref<Record<string, boolean>>({});
    const partialErrors = ref<CatalogPartialError[]>([]);
    const activeArea = ref<string | null>(null);
    const loadedEntityId = ref<string | undefined>();
    let loadingRequest = 0;

    const filteredProgramas = computed<CatalogPrograma[]>(() => {
        if (!activeArea.value) return programas.value;
        return programas.value.filter(
            (programa) => programa.id_area === activeArea.value,
        );
    });

    function selectArea(areaId: string | null): void {
        activeArea.value = areaId;
    }

    function clearInscricoes() {
        inscritos.value = {};
    }

    async function verificarInscricoes(): Promise<void> {
        if (!userId(user.value)) {
            clearInscricoes();
            return;
        }

        const ids = programas.value
            .map((programa) => programa.id_processo_seletivo)
            .filter((id): id is string => Boolean(id));

        if (ids.length === 0) {
            clearInscricoes();
            return;
        }

        try {
            const res = await $fetch<{
                success?: boolean;
                inscritos?: Record<string, boolean>;
                message?: string;
            }>("/api/form/inscricoes-lote", {
                method: "POST",
                body: { ids_processos: ids },
            });

            if (res?.success && res.inscritos) {
                inscritos.value = res.inscritos;
                partialErrors.value = partialErrors.value.filter(
                    (item) => item.resource !== "inscrições",
                );
                return;
            }

            partialErrors.value = [
                ...partialErrors.value.filter(
                    (item) => item.resource !== "inscrições",
                ),
                {
                    resource: "inscrições",
                    message: payloadMessage(
                        res,
                        "Não foi possível verificar suas inscrições.",
                    ),
                },
            ];
        } catch {
            partialErrors.value = [
                ...partialErrors.value.filter(
                    (item) => item.resource !== "inscrições",
                ),
                {
                    resource: "inscrições",
                    message: "Não foi possível verificar suas inscrições.",
                },
            ];
        }
    }

    async function fetchData(): Promise<void> {
        const entityId = idEntidade.value;
        const requestId = ++loadingRequest;
        loading.value = true;
        error.value = null;
        partialErrors.value = [];
        clearInscricoes();

        if (!entityId) {
            programas.value = [];
            areas.value = [];
            ofertas.value = [];
            error.value = "Não foi possível resolver a entidade deste domínio.";
            loading.value = false;
            return;
        }

        const results = await Promise.allSettled([
            $fetch<CatalogEnvelope<CatalogPrograma>>("/api/public/programas", {
                params: { id_entidade: entityId },
            }),
            $fetch<CatalogEnvelope<CatalogArea>>("/api/public/areas", {
                params: { id_entidade: entityId },
            }),
            $fetch<CatalogEnvelope<CatalogOferta>>("/api/public/ofertas", {
                params: { id_entidade: entityId },
            }),
        ]);

        if (requestId !== loadingRequest) return;

        const nextPartialErrors: CatalogPartialError[] = [];
        const [programasResult, areasResult, ofertasResult] = results;

        if (programasResult.status === "fulfilled") {
            const items = asItems<CatalogPrograma>(programasResult.value);
            programas.value = items || [];
            if (!items) {
                nextPartialErrors.push({
                    resource: "programas",
                    message: payloadMessage(
                        programasResult.value,
                        "Não foi possível carregar os programas.",
                    ),
                });
            }
        } else {
            programas.value = [];
            nextPartialErrors.push({
                resource: "programas",
                message: "Não foi possível carregar os programas.",
            });
        }

        if (areasResult.status === "fulfilled") {
            const items = asItems<CatalogArea>(areasResult.value);
            areas.value = items || [];
            if (!items) {
                nextPartialErrors.push({
                    resource: "áreas",
                    message: payloadMessage(
                        areasResult.value,
                        "Não foi possível carregar as áreas.",
                    ),
                });
            }
        } else {
            areas.value = [];
            nextPartialErrors.push({
                resource: "áreas",
                message: "Não foi possível carregar as áreas.",
            });
        }

        if (ofertasResult.status === "fulfilled") {
            const items = asItems<CatalogOferta>(ofertasResult.value);
            ofertas.value = items || [];
            if (!items) {
                nextPartialErrors.push({
                    resource: "ofertas",
                    message: payloadMessage(
                        ofertasResult.value,
                        "Não foi possível carregar as ofertas.",
                    ),
                });
            }
        } else {
            ofertas.value = [];
            nextPartialErrors.push({
                resource: "ofertas",
                message: "Não foi possível carregar as ofertas.",
            });
        }

        partialErrors.value = nextPartialErrors;
        loadedEntityId.value = entityId;
        error.value = nextPartialErrors.length === 3
            ? "Não foi possível carregar o catálogo desta entidade."
            : null;
        loading.value = false;

        if (userId(user.value) && programas.value.length > 0) {
            await verificarInscricoes();
        }
    }

    const ofertasPorPrograma = computed<Record<string, CatalogOferta[]>>(() => {
        const map: Record<string, CatalogOferta[]> = {};
        for (const oferta of ofertas.value) {
            if (!oferta.programa_id) continue;
            (map[oferta.programa_id] ||= []).push(oferta);
        }
        return map;
    });

    function getOfertasDoPrograma(programaId: string): CatalogOferta[] {
        return ofertasPorPrograma.value[programaId] || [];
    }

    function getProgramCtas(programa: CatalogPrograma): CatalogCta[] {
        if (programa.exige_processo_seletivo) {
            const query = programa.id_processo_seletivo
                ? `?id_processo_seletivo=${encodeURIComponent(programa.id_processo_seletivo)}`
                : "";
            const target = `/form/seletivo/estudante/${encodeURIComponent(programa.id_area || "0")}/${encodeURIComponent(programa.id)}${query}`;
            return [{
                key: `processo:${programa.id}`,
                label: "Acessar",
                href: userId(user.value) ? target : internalLoginUrl(target),
            }];
        }

        const programOffers = getOfertasDoPrograma(programa.id);
        if (programOffers.length > 0) {
            return programOffers.map((oferta) => {
                const target = `/checkout/${encodeURIComponent(oferta.slug)}`;
                return {
                    key: `oferta:${oferta.id}`,
                    label: oferta.valor_centavos > 0 ? "Comprar" : "Matricular",
                    href: userId(user.value) ? target : internalLoginUrl(target),
                };
            });
        }

        const target = `/form/seletivo/estudante/${encodeURIComponent(programa.id_area || "0")}/${encodeURIComponent(programa.id)}`;
        return [{
            key: `matricula:${programa.id}`,
            label: "Matricular",
            href: userId(user.value) ? target : internalLoginUrl(target),
        }];
    }

    watch(
        idEntidade,
        (entityId) => {
            if (entityId && entityId !== loadedEntityId.value) void fetchData();
        },
        { immediate: true },
    );

    watch(user, (nextUser) => {
        if (!userId(nextUser)) {
            clearInscricoes();
            return;
        }
        if (idEntidade.value && loadedEntityId.value === idEntidade.value) {
            void verificarInscricoes();
        }
    });

    return {
        loading,
        error,
        partialErrors,
        programas,
        areas,
        ofertas,
        inscritos,
        activeArea,
        filteredProgramas,
        ofertasPorPrograma,
        getOfertasDoPrograma,
        getProgramCtas,
        selectArea,
        fetchData,
        verificarInscricoes,
    };
}
