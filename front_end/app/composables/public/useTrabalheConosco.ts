import { computed, ref } from "vue";

export interface EditalDocente {
  id: string;
  nome: string;
  descricao?: string | null;
  data_ini: string;
  data_fim: string;
}

interface CurriculoForm {
  nome: string;
  email: string;
  telefone: string;
  minibio: string;
  id_edital: string;
}

export function useTrabalheConosco() {
  const user = useSupabaseUser();
  const loading = ref(true);
  const enviando = ref(false);
  const enviado = ref(false);
  const errorMsg = ref("");
  const editais = ref<EditalDocente[]>([]);
  const inscricoes = ref<Set<string>>(new Set());
  const form = ref<CurriculoForm>({
    nome: "",
    email: "",
    telefone: "",
    minibio: "",
    id_edital: "",
  });
  const arquivoCurriculo = ref<File | null>(null);
  const temEditais = computed(() => editais.value.length > 0);

  async function fetchEditais() {
    try {
      const response = await $fetch("/api/public/editais-docentes");
      if ((response as any)?.success) editais.value = (response as any).itens || [];
    } catch {
      errorMsg.value = "Não foi possível carregar os editais abertos.";
    }
  }

  async function fetchInscricoes() {
    if (!user.value) return;

    try {
      const response = await $fetch("/api/public/verificar-inscricoes");
      if ((response as any)?.success && Array.isArray((response as any).ids)) {
        inscricoes.value = new Set((response as any).ids);
      }
    } catch {
      // A consulta é complementar; ela não impede o envio público de currículo.
    }
  }

  async function load() {
    loading.value = true;
    await Promise.all([fetchEditais(), fetchInscricoes()]);
    loading.value = false;
  }

  function handleFileChange(event: Event) {
    const file = (event.target as HTMLInputElement).files?.[0] || null;
    if (!file) {
      arquivoCurriculo.value = null;
      return;
    }

    const allowedTypes = new Set([
      "application/pdf",
      "application/msword",
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
    ]);
    if (!allowedTypes.has(file.type) || file.size > 10 * 1024 * 1024) {
      arquivoCurriculo.value = null;
      errorMsg.value = "Envie um PDF ou DOC/DOCX de até 10 MB.";
      return;
    }

    errorMsg.value = "";
    arquivoCurriculo.value = file;
  }

  async function handleUpload(): Promise<string | null> {
    if (!arquivoCurriculo.value) return null;

    const formData = new FormData();
    formData.append("file", arquivoCurriculo.value);
    formData.append("escopo", "curriculos_publicos");

    try {
      const response = await $fetch("/api/r2/upload", {
        method: "POST",
        body: formData,
      });
      return (response as any)?.id || null;
    } catch {
      errorMsg.value = "Erro ao fazer upload do currículo.";
      return null;
    }
  }

  async function handleSubmit() {
    errorMsg.value = "";
    const nome = form.value.nome.trim();
    const email = form.value.email.trim().toLowerCase();
    if (!nome) { errorMsg.value = "Nome é obrigatório."; return; }
    if (!email) { errorMsg.value = "Email é obrigatório."; return; }

    enviando.value = true;
    try {
      const idCurriculo = await handleUpload();
      if (arquivoCurriculo.value && !idCurriculo) return;

      const response = await $fetch("/api/public/enviar-curriculo", {
        method: "POST",
        body: {
          nome,
          email,
          telefone: form.value.telefone.trim() || null,
          minibio: form.value.minibio.trim() || null,
          id_curriculo: idCurriculo,
          id_edital: form.value.id_edital || null,
        },
      });

      if (!(response as any)?.success) throw new Error("Não foi possível enviar o currículo.");
      enviado.value = true;
    } catch (error: any) {
      errorMsg.value = error?.data?.message || error?.message || "Erro ao enviar currículo. Tente novamente.";
    } finally {
      enviando.value = false;
    }
  }

  return {
    loading,
    enviando,
    enviado,
    errorMsg,
    editais,
    inscricoes,
    form,
    arquivoCurriculo,
    temEditais,
    load,
    handleFileChange,
    handleSubmit,
  };
}
