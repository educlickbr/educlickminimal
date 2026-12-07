<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { useDocentesCadastroApi } from "~/composables/docentes/useDocentesCadastroApi";

const props = defineProps<{
    modelValue: boolean;
    idEntidade: string;
    editDocenteId?: string | null;
    onSave: (idUserExpandido: string) => Promise<boolean>;
}>();

const emit = defineEmits<{
    (e: "update:modelValue", v: boolean): void;
}>();

const editando = computed(() => !!props.editDocenteId);
const loadingDados = ref(false);

// IDs fixos das perguntas globais (extraídos do banco)
const PERGUNTAS = {
    cpf: "05c0186e-af01-4220-8031-383c8611c4fa",
    data_nascimento: "ebf7837b-545e-45a7-ac0d-55d7b235a2c2",
    cep: "a918d49a-8ac2-4796-a656-4181897a00d1",
    endereco: "745b61c2-161d-4cbb-af1c-e9065d3362f2",
    numero: "1eebb87e-ec33-4155-be21-cc50f85d7fc5",
    complemento: "23a6698e-8e01-4d58-965e-f927b2fb3d31",
    bairro: "b30fee6d-29b4-4bf9-8569-2a141150d10e",
    cidade: "9b638554-16c5-4a1a-aed8-755d85849c6c",
    estado: "44b8bfef-6ad1-4a18-8f5c-83949895f44f",
};

const form = ref({
    nome: "",
    email: "",
    valor_hora_aula: "",
    cpf: "",
    data_nascimento: "",
    cep: "",
    endereco: "",
    numero: "",
    complemento: "",
    bairro: "",
    cidade: "",
    estado: "",
    id_docente: "",
    id_user_expandido: "",
});

const saving = ref(false);
const error = ref("");
const successMsg = ref("");
const api = useDocentesCadastroApi();

// Busca CEP automaticamente
async function buscarCep() {
    const cep = form.value.cep.replace(/\D/g, "");
    if (cep.length !== 8) return;
    try {
        const res: any = await api.buscarCep(cep);
        if (!res.erro) {
            form.value.endereco = res.logradouro || form.value.endereco;
            form.value.bairro = res.bairro || form.value.bairro;
            form.value.cidade = res.localidade || form.value.cidade;
            form.value.estado = res.uf || form.value.estado;
        }
    } catch {
        // silencioso
    }
}

// Máscara de CPF
function mascaraCpf(v: string) {
    return v
        .replace(/\D/g, "")
        .replace(/(\d{3})(\d)/, "$1.$2")
        .replace(/(\d{3})(\d)/, "$1.$2")
        .replace(/(\d{3})(\d{1,2})$/, "$1-$2");
}

// Máscara de CEP
function mascaraCep(v: string) {
    return v.replace(/\D/g, "").replace(/(\d{5})(\d)/, "$1-$2");
}

function onCpfInput(e: Event) {
    const val = (e.target as HTMLInputElement).value;
    form.value.cpf = mascaraCpf(val);
}

function onCepInput(e: Event) {
    const val = (e.target as HTMLInputElement).value;
    form.value.cep = mascaraCep(val);
    if (form.value.cep.length === 9) {
        void buscarCep();
    }
}

async function handleSave() {
    error.value = "";
    successMsg.value = "";

    if (!form.value.nome.trim()) {
        error.value = "Nome completo é obrigatório.";
        return;
    }
    if (!form.value.email.trim()) {
        error.value = "Email é obrigatório.";
        return;
    }

    saving.value = true;

    try {
        const valorCentavos = Math.round(
            parseFloat((form.value.valor_hora_aula || "0").replace(",", ".")) *
                100,
        );

        const respostas: Record<string, string> = {};
        if (form.value.cpf) respostas[PERGUNTAS.cpf] = form.value.cpf;
        if (form.value.data_nascimento) {
            respostas[PERGUNTAS.data_nascimento] = form.value.data_nascimento;
        }
        if (form.value.cep) respostas[PERGUNTAS.cep] = form.value.cep;
        if (form.value.endereco) {
            respostas[PERGUNTAS.endereco] = form.value.endereco;
        }
        if (form.value.numero) respostas[PERGUNTAS.numero] = form.value.numero;
        if (form.value.complemento) {
            respostas[PERGUNTAS.complemento] = form.value.complemento;
        }
        if (form.value.bairro) respostas[PERGUNTAS.bairro] = form.value.bairro;
        if (form.value.cidade) respostas[PERGUNTAS.cidade] = form.value.cidade;
        if (form.value.estado) respostas[PERGUNTAS.estado] = form.value.estado;

        if (editando.value) {
            const res = (await api.atualizarDados({
                id_docente: props.editDocenteId,
                id_user_expandido: form.value.id_user_expandido,
                id_entidade: props.idEntidade,
                valor_hora_aula: valorCentavos > 0 ? valorCentavos : null,
                respostas,
            })) as any;

            if (res?.success) {
                successMsg.value = "Dados atualizados com sucesso!";
                await props.onSave("");
                setTimeout(() => emit("update:modelValue", false), 1000);
            } else {
                error.value = res?.message || "Erro ao atualizar.";
            }
        } else {
            const res = (await api.cadastrarCompleto({
                id_entidade: props.idEntidade,
                nome: form.value.nome.trim(),
                email: form.value.email.trim(),
                valor_hora_aula: valorCentavos > 0 ? valorCentavos : null,
                respostas,
            })) as any;

            if (res?.success) {
                const idUserExpandido = res.id_user_expandido;
                const ok = await props.onSave(idUserExpandido);
                if (ok) {
                    successMsg.value = "Docente cadastrado com sucesso!";
                    setTimeout(() => emit("update:modelValue", false), 1200);
                } else {
                    error.value = "Erro ao vincular como docente.";
                }
            } else {
                error.value = res?.message || "Erro ao cadastrar docente.";
            }
        }
    } catch (e: any) {
        error.value = e?.message || "Erro ao salvar docente.";
    } finally {
        saving.value = false;
    }
}

watch(
    () => props.modelValue,
    async (val) => {
        if (val) {
            error.value = "";
            successMsg.value = "";

            if (props.editDocenteId) {
                loadingDados.value = true;
                try {
                    const res = (await api.buscarDetalhes(
                        props.editDocenteId,
                    )) as any;
                    if (res?.success) {
                        const d = res.docente;
                        const r = d.respostas || {};
                        form.value = {
                            nome: d.nome_completo || "",
                            email: d.email || "",
                            valor_hora_aula: d.valor_hora_aula
                                ? (d.valor_hora_aula / 100)
                                      .toFixed(2)
                                      .replace(".", ",")
                                : "",
                            cpf:
                                r["05c0186e-af01-4220-8031-383c8611c4fa"]
                                    ?.resposta || "",
                            data_nascimento:
                                r["ebf7837b-545e-45a7-ac0d-55d7b235a2c2"]
                                    ?.resposta || "",
                            cep:
                                r["a918d49a-8ac2-4796-a656-4181897a00d1"]
                                    ?.resposta || "",
                            endereco:
                                r["745b61c2-161d-4cbb-af1c-e9065d3362f2"]
                                    ?.resposta || "",
                            numero:
                                r["1eebb87e-ec33-4155-be21-cc50f85d7fc5"]
                                    ?.resposta || "",
                            complemento:
                                r["23a6698e-8e01-4d58-965e-f927b2fb3d31"]
                                    ?.resposta || "",
                            bairro:
                                r["b30fee6d-29b4-4bf9-8569-2a141150d10e"]
                                    ?.resposta || "",
                            cidade:
                                r["9b638554-16c5-4a1a-aed8-755d85849c6c"]
                                    ?.resposta || "",
                            estado:
                                r["44b8bfef-6ad1-4a18-8f5c-83949895f44f"]
                                    ?.resposta || "",
                            id_docente: d.id || "",
                            id_user_expandido: d.id_user_expandido || "",
                        };
                    }
                } catch {
                    error.value = "Erro ao carregar dados.";
                } finally {
                    loadingDados.value = false;
                }
            } else {
                form.value = {
                    nome: "",
                    email: "",
                    valor_hora_aula: "",
                    cpf: "",
                    data_nascimento: "",
                    cep: "",
                    endereco: "",
                    numero: "",
                    complemento: "",
                    bairro: "",
                    cidade: "",
                    estado: "",
                    id_docente: "",
                    id_user_expandido: "",
                };
            }
        }
    },
    { immediate: true },
);
</script>

<template>
    <EdModal
        :modelValue="modelValue"
        :title="editando ? 'Editar Docente' : 'Cadastrar Docente'"
        eyebrow="CADASTRO DOCENTE"
        :subtitle="
            editando
                ? 'Altere os dados cadastrais'
                : 'Preencha os dados do novo docente'
        "
        size="lg"
        closeButtonClass="ds-modal-close-btn"
        @update:modelValue="emit('update:modelValue', $event)"
    >
        <!-- Loading dados no edit -->
        <div
            v-if="loadingDados"
            class="py-12 flex flex-col items-center justify-center gap-3"
        >
            <div class="ed-spinner" />
            <span
                class="ed-label-sm uppercase"
                style="color: var(--ed-on-surface-variant)"
            >
                Carregando dados...
            </span>
        </div>

        <template v-else>
            <!-- 01 / Dados Pessoais e Remuneração -->
            <section class="flex flex-col gap-4">
                <div class="ed-section-head">
                    <h3 class="ed-label-md uppercase">
                        01 / DADOS PESSOAIS E REMUNERAÇÃO
                    </h3>
                </div>

                <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                    <label class="ed-field-group">
                        <span class="ed-field-label ed-label-sm uppercase">
                            NOME COMPLETO *
                        </span>
                        <input
                            v-model="form.nome"
                            type="text"
                            placeholder="Nome do docente"
                            class="ed-input"
                        />
                    </label>

                    <label class="ed-field-group">
                        <span class="ed-field-label ed-label-sm uppercase">
                            EMAIL *
                        </span>
                        <input
                            v-model="form.email"
                            type="email"
                            placeholder="docente@email.com"
                            class="ed-input"
                        />
                    </label>
                </div>

                <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                    <label class="ed-field-group">
                        <div class="flex items-center gap-2">
                            <span class="ed-field-label ed-label-sm uppercase">
                                VALOR HORA/AULA (R$)
                            </span>
                            <span class="ed-opt-tag ed-label-sm uppercase">
                                OPCIONAL
                            </span>
                        </div>
                        <input
                            v-model="form.valor_hora_aula"
                            type="text"
                            placeholder="Ex: 50,00"
                            class="ed-input tabular-nums"
                        />
                    </label>

                    <label class="ed-field-group">
                        <div class="flex items-center gap-2">
                            <span class="ed-field-label ed-label-sm uppercase">
                                CPF
                            </span>
                            <span class="ed-opt-tag ed-label-sm uppercase">
                                OPCIONAL
                            </span>
                        </div>
                        <input
                            :value="mascaraCpf(form.cpf)"
                            type="text"
                            placeholder="000.000.000-00"
                            class="ed-input tabular-nums"
                            @input="onCpfInput"
                        />
                    </label>

                    <label class="ed-field-group">
                        <div class="flex items-center gap-2">
                            <span class="ed-field-label ed-label-sm uppercase">
                                DATA DE NASCIMENTO
                            </span>
                            <span class="ed-opt-tag ed-label-sm uppercase">
                                OPCIONAL
                            </span>
                        </div>
                        <input
                            v-model="form.data_nascimento"
                            type="date"
                            class="ed-input tabular-nums"
                        />
                    </label>
                </div>
            </section>

            <!-- 02 / Endereço -->
            <section class="flex flex-col gap-4">
                <div class="ed-section-head">
                    <h3 class="ed-label-md uppercase">02 / ENDEREÇO</h3>
                </div>

                <div class="flex flex-col sm:flex-row sm:items-end gap-2.5">
                    <label class="ed-field-group flex-1">
                        <div class="flex items-center gap-2">
                            <span class="ed-field-label ed-label-sm uppercase">
                                CEP
                            </span>
                            <span class="ed-opt-tag ed-label-sm uppercase">
                                OPCIONAL
                            </span>
                        </div>
                        <input
                            :value="mascaraCep(form.cep)"
                            type="text"
                            placeholder="00000-000"
                            class="ed-input tabular-nums"
                            @input="onCepInput"
                        />
                    </label>

                    <button
                        type="button"
                        class="ed-btn-secondary px-4 py-2 ed-label-sm uppercase h-[40px] shrink-0"
                        @click="buscarCep"
                    >
                        Buscar
                    </button>
                </div>

                <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                    <label class="ed-field-group md:col-span-2">
                        <div class="flex items-center gap-2">
                            <span class="ed-field-label ed-label-sm uppercase">
                                ENDEREÇO
                            </span>
                            <span class="ed-opt-tag ed-label-sm uppercase">
                                OPCIONAL
                            </span>
                        </div>
                        <input
                            v-model="form.endereco"
                            type="text"
                            placeholder="Rua / Avenida..."
                            class="ed-input"
                        />
                    </label>

                    <label class="ed-field-group">
                        <div class="flex items-center gap-2">
                            <span class="ed-field-label ed-label-sm uppercase">
                                NÚMERO
                            </span>
                            <span class="ed-opt-tag ed-label-sm uppercase">
                                OPCIONAL
                            </span>
                        </div>
                        <input
                            v-model="form.numero"
                            type="text"
                            placeholder="Ex: 123"
                            class="ed-input tabular-nums"
                        />
                    </label>
                </div>

                <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                    <label class="ed-field-group">
                        <div class="flex items-center gap-2">
                            <span class="ed-field-label ed-label-sm uppercase">
                                COMPLEMENTO
                            </span>
                            <span class="ed-opt-tag ed-label-sm uppercase">
                                OPCIONAL
                            </span>
                        </div>
                        <input
                            v-model="form.complemento"
                            type="text"
                            placeholder="Apto, Bloco, Casa..."
                            class="ed-input"
                        />
                    </label>

                    <label class="ed-field-group">
                        <div class="flex items-center gap-2">
                            <span class="ed-field-label ed-label-sm uppercase">
                                BAIRRO
                            </span>
                            <span class="ed-opt-tag ed-label-sm uppercase">
                                OPCIONAL
                            </span>
                        </div>
                        <input
                            v-model="form.bairro"
                            type="text"
                            placeholder="Nome do bairro"
                            class="ed-input"
                        />
                    </label>
                </div>

                <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                    <label class="ed-field-group">
                        <div class="flex items-center gap-2">
                            <span class="ed-field-label ed-label-sm uppercase">
                                CIDADE
                            </span>
                            <span class="ed-opt-tag ed-label-sm uppercase">
                                OPCIONAL
                            </span>
                        </div>
                        <input
                            v-model="form.cidade"
                            type="text"
                            placeholder="Nome da cidade"
                            class="ed-input"
                        />
                    </label>

                    <label class="ed-field-group">
                        <div class="flex items-center gap-2">
                            <span class="ed-field-label ed-label-sm uppercase">
                                ESTADO (UF)
                            </span>
                            <span class="ed-opt-tag ed-label-sm uppercase">
                                OPCIONAL
                            </span>
                        </div>
                        <input
                            v-model="form.estado"
                            type="text"
                            placeholder="Ex: SP"
                            class="ed-input"
                        />
                    </label>
                </div>
            </section>

            <div v-if="error" class="ed-alert-error ed-label-sm">
                {{ error }}
            </div>

            <div
                v-if="successMsg"
                class="ed-alert-success ed-label-sm text-center"
            >
                {{ successMsg }}
            </div>
        </template>

        <template #footer>
            <div class="flex items-center justify-end gap-2.5 w-full">
                <button
                    type="button"
                    class="ed-btn-secondary px-4 py-2"
                    :disabled="saving"
                    @click="emit('update:modelValue', false)"
                >
                    Cancelar
                </button>
                <button
                    type="button"
                    class="ed-btn-primary px-5 py-2 inline-flex items-center gap-2"
                    :disabled="saving || loadingDados"
                    @click="handleSave"
                >
                    <div v-if="saving" class="ed-btn-spinner" />
                    <span>
                        {{ editando ? "Salvar Docente" : "Cadastrar Docente" }}
                    </span>
                </button>
            </div>
        </template>
    </EdModal>
</template>

<style scoped>
.ed-section-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding-bottom: 8px;
    border-bottom: 1px solid var(--ed-outline-variant);
    color: var(--ed-secondary);
}

.ed-field-group {
    display: flex;
    flex-direction: column;
    gap: 6px;
}

.ed-field-label {
    color: var(--ed-on-surface-variant);
}

.ed-opt-tag {
    padding: 1px 6px;
    border-radius: 2px;
    border: 1px solid var(--ed-outline-variant);
    background-color: var(--ed-surface-low);
    color: var(--ed-on-surface-variant);
    font-size: 10px;
}

.ed-input {
    width: 100%;
    padding: 9px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-outline-variant) !important;
    background-color: var(--ed-surface-lowest) !important;
    color: var(--ed-on-surface) !important;
    font-family: var(--ed-font-body);
    font-size: 14px;
    line-height: 20px;
}

.ed-input:focus {
    border-color: var(--ed-border-strong) !important;
    outline: none !important;
}

.ed-alert-error {
    padding: 10px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-error);
    background-color: var(--ed-error-container);
    color: var(--ed-on-error-container);
}

.ed-alert-success {
    padding: 10px 12px;
    border-radius: 4px;
    border: 1px solid var(--ed-success);
    background-color: var(--ed-success-container);
    color: var(--ed-on-success-container);
}

.ed-btn-spinner {
    width: 14px;
    height: 14px;
    border-radius: 9999px;
    border: 2px solid var(--ed-outline-variant);
    border-top-color: var(--ed-on-primary);
    animation: edSpin 0.8s linear infinite;
}

@keyframes edSpin {
    to {
        transform: rotate(360deg);
    }
}
</style>
