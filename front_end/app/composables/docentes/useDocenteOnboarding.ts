import { ref } from "vue";
import { buscarCEP, mascaraCEP } from "~/utils/viacep";
import { formatarCPF } from "~/utils/cpf";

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
} as const;

export interface DocenteOnboardingForm {
  nome: string;
  email: string;
  senha: string;
  confirmarSenha: string;
  cpf: string;
  data_nascimento: string;
  cep: string;
  endereco: string;
  numero: string;
  complemento: string;
  bairro: string;
  cidade: string;
  estado: string;
}

export function useDocenteOnboarding(token: string) {
  const supabase = useSupabaseClient();
  const user = useSupabaseUser();
  const form = ref<DocenteOnboardingForm>({
    nome: "",
    email: "",
    senha: "",
    confirmarSenha: "",
    cpf: "",
    data_nascimento: "",
    cep: "",
    endereco: "",
    numero: "",
    complemento: "",
    bairro: "",
    cidade: "",
    estado: "",
  });
  const step = ref<"form" | "loading" | "confirmation" | "erro">("form");
  const errorMsg = ref("");

  async function buscarCep() {
    const endereco = await buscarCEP(form.value.cep);
    if (!endereco) return;

    form.value.endereco = endereco.logradouro || form.value.endereco;
    form.value.bairro = endereco.bairro || form.value.bairro;
    form.value.cidade = endereco.localidade || form.value.cidade;
    form.value.estado = endereco.uf || form.value.estado;
  }

  function buildRespostas(): Record<string, string> {
    const respostas: Record<string, string> = {};
    const fields = Object.entries(PERGUNTAS) as Array<[keyof typeof PERGUNTAS, string]>;

    for (const [field, perguntaId] of fields) {
      const value = form.value[field];
      if (value) respostas[perguntaId] = value;
    }

    return respostas;
  }

  async function completarCadastro() {
    const response = await $fetch("/api/public/completar-cadastro-docente", {
      method: "POST",
      body: {
        token,
        nome: form.value.nome.trim(),
        respostas: buildRespostas(),
      },
    });

    if (!(response as any)?.success) {
      throw new Error((response as any)?.message || "Não foi possível concluir o cadastro.");
    }
  }

  async function handleSubmit() {
    errorMsg.value = "";
    const nome = form.value.nome.trim();
    const email = form.value.email.trim().toLowerCase();

    if (!nome) { errorMsg.value = "Nome completo é obrigatório."; return; }
    if (!email && !user.value?.email) { errorMsg.value = "Email é obrigatório."; return; }
    if (!user.value && (!form.value.senha || form.value.senha.length < 6)) {
      errorMsg.value = "Senha deve ter no mínimo 6 caracteres.";
      return;
    }
    if (!user.value && form.value.senha !== form.value.confirmarSenha) {
      errorMsg.value = "Senhas não conferem.";
      return;
    }

    step.value = "loading";

    try {
      if (user.value) {
        await completarCadastro();
        await navigateTo("/", { replace: true });
        return;
      }

      const { data: authData, error: authError } = await supabase.auth.signUp({
        email,
        password: form.value.senha,
        options: { data: { nome } },
      });

      if (authError) throw authError;

      if (!authData.session || !authData.user) {
        step.value = "confirmation";
        errorMsg.value = "Conta criada. Confirme seu email e entre para concluir o cadastro docente.";
        return;
      }

      await completarCadastro();
      await navigateTo("/", { replace: true });
    } catch (error: any) {
      errorMsg.value = error?.data?.message || error?.message || "Erro ao finalizar cadastro.";
      step.value = "erro";
    }
  }

  return {
    form,
    step,
    errorMsg,
    buscarCep,
    mascaraCpf: formatarCPF,
    mascaraCep: mascaraCEP,
    handleSubmit,
  };
}
