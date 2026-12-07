import { computed, onMounted, reactive, ref, type Ref } from "vue";
import { fromInputToIso, toInputDateTimeLocal } from "~/utils/date";

type OfertaFormDeps = {
    produtoId: Ref<string>;
    oferta: Ref<any | null | undefined>;
    onSave: (data: any) => Promise<boolean>;
};

export function useOfertaForm(deps: OfertaFormDeps) {
    const saving = ref(false);
    const errorMessage = ref("");
    const valorReais = ref("");
    const elegiveis = ref<any[]>([]);
    const carregandoElegiveis = ref(false);
    const showAddElegivel = ref(false);
    const novoCpf = ref("");

    const form = reactive({
        id: null as string | null,
        slug: "",
        nome_curto: "",
        valor_centavos: 0,
        tipo_pagamento: "unico" as string,
        parcelamento_maximo: 1,
        recorrencia_periodo: "mensal",
        recorrencia_intervalo: 1,
        disponivel_a_partir_de: "" as string | null,
        disponivel_ate: "" as string | null,
        visibilidade: "publica",
        exige_elegibilidade: false,
        is_ativa: true,
    });

    function centavosParaReais(centavos: number): string {
        if (centavos === 0) return "0";
        return (centavos / 100).toFixed(2).replace(".", ",");
    }

    function reaisParaCentavos(valor: string): number {
        const normalizado = valor.trim().replace(",", ".");
        const parsed = parseFloat(normalizado);
        if (isNaN(parsed) || parsed < 0) return 0;
        return Math.round(parsed * 100);
    }

    function onValorInput() {
        form.valor_centavos = reaisParaCentavos(valorReais.value);
    }

    function autoSlug() {
        if (!form.slug && form.nome_curto) {
            form.slug = form.nome_curto
                .toLowerCase()
                .replace(/[^a-z0-9]+/g, "-")
                .replace(/^-|-$/g, "");
        }
    }

    function carregarFormulario() {
        const oferta = deps.oferta.value;

        form.id = oferta?.id || null;
        form.slug = oferta?.slug || "";
        form.nome_curto = oferta?.nome_curto || "";
        form.valor_centavos = oferta?.valor_centavos ?? 0;
        form.tipo_pagamento = oferta?.tipo_pagamento || "unico";
        form.parcelamento_maximo = oferta?.parcelamento_maximo ?? 1;
        form.recorrencia_periodo = oferta?.recorrencia_periodo || "mensal";
        form.recorrencia_intervalo = oferta?.recorrencia_intervalo ?? 1;
        form.disponivel_a_partir_de = toInputDateTimeLocal(
            oferta?.disponivel_a_partir_de,
        );
        form.disponivel_ate = toInputDateTimeLocal(oferta?.disponivel_ate);
        form.visibilidade = oferta?.visibilidade || "publica";
        form.exige_elegibilidade = oferta?.exige_elegibilidade ?? false;
        form.is_ativa = oferta?.is_ativa !== false;
        valorReais.value = centavosParaReais(oferta?.valor_centavos ?? 0);

        if (form.exige_elegibilidade) void carregarElegiveis();
    }

    onMounted(carregarFormulario);

    const canSave = computed(
        () => form.slug.trim().length > 0 && form.valor_centavos >= 0,
    );

    async function carregarElegiveis() {
        if (!form.exige_elegibilidade || !deps.oferta.value?.id) return;

        carregandoElegiveis.value = true;
        try {
            const res = (await $fetch("/api/comercial/oferta-elegivel", {
                params: { id_oferta: deps.oferta.value.id },
            })) as any;
            elegiveis.value = Array.isArray(res?.itens) ? res.itens : [];
        } catch {
            elegiveis.value = [];
        } finally {
            carregandoElegiveis.value = false;
        }
    }

    async function adicionarElegivel() {
        const cpf = novoCpf.value.trim();
        const idOferta = deps.oferta.value?.id;
        if (!idOferta || !cpf) return;

        try {
            const res = (await $fetch("/api/comercial/oferta-elegivel", {
                method: "POST",
                body: { id_oferta: idOferta, cpf },
            })) as any;

            if (res?.success) {
                await carregarElegiveis();
                novoCpf.value = "";
                showAddElegivel.value = false;
            }
        } catch {
            // O BFF devolve a mensagem de validação; o modal mantém o estado para nova tentativa.
        }
    }

    async function removerElegivel(id: string) {
        try {
            const res = (await $fetch("/api/comercial/oferta-elegivel", {
                method: "DELETE",
                body: { id },
            })) as any;

            if (res?.success) {
                elegiveis.value = elegiveis.value.filter((item) => item.id !== id);
            }
        } catch {
            // O modal não fecha nem perde a lista ao falhar uma remoção.
        }
    }

    async function handleSave() {
        errorMessage.value = "";
        if (!form.slug.trim()) {
            errorMessage.value = "Slug é obrigatório.";
            return;
        }

        saving.value = true;
        const ok = await deps.onSave({
            id: form.id,
            id_produto: deps.produtoId.value,
            slug: form.slug.trim(),
            nome_curto: form.nome_curto.trim() || null,
            valor_centavos: form.valor_centavos,
            tipo_pagamento: form.tipo_pagamento,
            parcelamento_maximo: form.parcelamento_maximo,
            recorrencia_periodo:
                form.tipo_pagamento === "recorrente"
                    ? form.recorrencia_periodo
                    : null,
            recorrencia_intervalo:
                form.tipo_pagamento === "recorrente"
                    ? form.recorrencia_intervalo
                    : 1,
            disponivel_a_partir_de: fromInputToIso(form.disponivel_a_partir_de),
            disponivel_ate: fromInputToIso(form.disponivel_ate),
            visibilidade: form.visibilidade,
            exige_elegibilidade: form.exige_elegibilidade,
            is_ativa: form.is_ativa,
        });
        saving.value = false;

        if (!ok) errorMessage.value = "Erro ao salvar. Verifique os dados.";
    }

    return {
        form,
        saving,
        errorMessage,
        valorReais,
        elegiveis,
        carregandoElegiveis,
        showAddElegivel,
        novoCpf,
        canSave,
        onValorInput,
        autoSlug,
        carregarElegiveis,
        adicionarElegivel,
        removerElegivel,
        handleSave,
    };
}
