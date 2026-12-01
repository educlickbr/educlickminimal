import { computed, ref } from "vue"
import { useToast } from "~/composables/useToast"
import { useFormulariosBuilder } from "./useFormulariosBuilder"
import { useFormulariosCore } from "./useFormulariosCore"
import { useFormulariosLista } from "./useFormulariosLista"
import { useFormulariosPerguntas } from "./useFormulariosPerguntas"

export const formularioBaseItems = [
  {
    label: "Nome Completo",
    tipo_pergunta: "text",
    largura: "2",
    isLocked: true,
  },
  { label: "E-mail", tipo_pergunta: "email", largura: "2", isLocked: true },
]

/** Unified page context shared by both form tabs and the builder. */
export function useFormularios() {
  const core = useFormulariosCore()
  const toast = useToast()
  const formView = ref<"list" | "builder">("list")

  const perguntasCtx = useFormulariosPerguntas({
    garantirEntidade: core.garantirEntidade,
    toast,
  })
  const listaCtx = useFormulariosLista({
    garantirEntidade: core.garantirEntidade,
  })
  const builderCtx = useFormulariosBuilder({
    garantirEntidade: core.garantirEntidade,
    perguntas: perguntasCtx.perguntas,
    toast,
    fetchFormulariosSalvos: listaCtx.fetchFormulariosSalvos,
  })

  async function init() {
    await perguntasCtx.fetchPerguntas()
  }

  async function initConfiguracoes() {
    await core.garantirEntidade()
    await Promise.all([
      listaCtx.fetchContexts(),
      listaCtx.fetchFormulariosSalvos(),
    ])
  }

  function novoFormulario() {
    builderCtx.novoFormulario()
    formView.value = "builder"
  }

  function abrirFormulario(
    formulario: Parameters<typeof builderCtx.abrirFormulario>[0],
  ) {
    builderCtx.abrirFormulario(formulario)
    formView.value = "builder"
  }

  async function voltarParaLista() {
    formView.value = "list"
    await listaCtx.fetchFormulariosSalvos()
  }

  return {
    core,
    perguntasCtx,
    listaCtx,
    builderCtx,
    formView,
    idEntidade: computed(() => core.getEntidadeAtivaId()),
    baseItems: formularioBaseItems,
    init,
    initConfiguracoes,
    novoFormulario,
    abrirFormulario,
    voltarParaLista,
  }
}

export type FormulariosContext = ReturnType<typeof useFormularios>
