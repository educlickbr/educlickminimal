import { ref } from "vue";

export type CrmLeadStatus =
    | "novo"
    | "primeiro_contato"
    | "qualificado"
    | "demonstracao"
    | "proposta"
    | "ganho"
    | "perdido";

export type CrmLeadOrigem =
    | "landing"
    | "formulario"
    | "manual"
    | "importacao"
    | "integracao";

export interface CrmLead {
    id: string;
    created_at: string;
    updated_at: string;
    email: string | null;
    nome: string | null;
    empresa: string | null;
    id_entidade: string;
    status: CrmLeadStatus;
    origem_tipo: CrmLeadOrigem;
    origem_formulario: string | null;
    origem_url: string | null;
    criado_por_tipo: "publico" | "usuario" | "integracao" | "sistema";
    criado_por: string | null;
    responsavel_id: string | null;
    responsavel_nome?: string | null;
    proximo_contato_em: string | null;
    tags: string[];
    ultima_mensagem?: string | null;
    ultima_mensagem_em?: string | null;
    mensagens_total?: number;
    mensagens?: CrmLeadMensagem[];
}

export interface CrmLeadMensagem {
    id: string;
    created_at: string;
    mensagem: string | null;
    tipo: "mensagem" | "nota" | "interacao";
    canal: "formulario" | "email" | "whatsapp" | "telefone" | "manual" | "outro";
    criado_por_tipo: "publico" | "usuario" | "integracao" | "sistema";
    criado_por: string | null;
    criado_por_nome?: string | null;
}

export interface CrmLeadListParams {
    status?: CrmLeadStatus | null;
    origem_tipo?: CrmLeadOrigem | null;
    busca?: string | null;
    pagina?: number;
    limite?: number;
}

export interface CrmLeadUpdate {
    status?: CrmLeadStatus;
    responsavel_id?: string | null;
    proximo_contato_em?: string | null;
    tags?: string[];
}

export interface CrmLeadMensagemInput {
    mensagem: string;
    tipo?: CrmLeadMensagem["tipo"];
    canal?: CrmLeadMensagem["canal"];
}

export function useCrmLeads() {
    const leads = ref<CrmLead[]>([]);
    const lead = ref<CrmLead | null>(null);
    const loading = ref(false);
    const erro = ref<string | null>(null);
    const total = ref(0);
    const pagina = ref(1);
    const limite = ref(50);
    const totalPaginas = ref(0);

    async function listar(params: CrmLeadListParams = {}) {
        loading.value = true;
        erro.value = null;
        try {
            const response = await $fetch<{
                items: CrmLead[];
                total: number;
                pagina: number;
                limite: number;
                total_paginas: number;
            }>("/api/crm/leads", {
                params: {
                    status: params.status || undefined,
                    origem_tipo: params.origem_tipo || undefined,
                    busca: params.busca?.trim() || undefined,
                    pagina: params.pagina || 1,
                    limite: params.limite || limite.value,
                },
            });

            leads.value = response.items || [];
            total.value = Number(response.total || 0);
            pagina.value = Number(response.pagina || 1);
            limite.value = Number(response.limite || limite.value);
            totalPaginas.value = Number(response.total_paginas || 0);
            return response;
        } catch (error: any) {
            erro.value = error?.data?.message || error?.message || "Não foi possível carregar o CRM.";
            throw error;
        } finally {
            loading.value = false;
        }
    }

    async function obter(id: string) {
        loading.value = true;
        erro.value = null;
        try {
            const response = await $fetch<{ lead: CrmLead }>(`/api/crm/leads/${id}`);
            lead.value = response.lead || null;
            return lead.value;
        } catch (error: any) {
            erro.value = error?.data?.message || error?.message || "Não foi possível carregar o lead.";
            throw error;
        } finally {
            loading.value = false;
        }
    }

    async function atualizar(id: string, alteracoes: CrmLeadUpdate) {
        const response = await $fetch(`/api/crm/leads/${id}`, {
            method: "PATCH",
            body: alteracoes,
        });
        const index = leads.value.findIndex((item) => item.id === id);
        const current = index >= 0 ? leads.value[index] : undefined;
        if (current) {
            leads.value[index] = {
                ...current,
                ...alteracoes,
                updated_at: (response as any)?.updated_at || current.updated_at,
            };
        }
        if (lead.value?.id === id) {
            lead.value = { ...lead.value, ...alteracoes };
        }
        return response;
    }

    async function registrarMensagem(id: string, input: CrmLeadMensagemInput) {
        const response = await $fetch(`/api/crm/leads/${id}/mensagens`, {
            method: "POST",
            body: input,
        });
        if (lead.value?.id === id) {
            await obter(id);
        }
        return response;
    }

    return {
        leads,
        lead,
        loading,
        erro,
        total,
        pagina,
        limite,
        totalPaginas,
        listar,
        obter,
        atualizar,
        registrarMensagem,
    };
}

