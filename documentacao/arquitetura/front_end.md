# Arquitetura do Front-End — EduClick

> Stack: **Nuxt 3** + **Tailwind CSS** + **Pinia** + **Phosphor Icons** + **@nuxt/icon**
> Localização: `front_end/`

---

## Sumário

- [1. Stack e Visão Geral](#1-stack-e-visão-geral)
- [2. Estrutura de Diretórios](#2-estrutura-de-diretórios)
- [3. Mapa de Rotas](#3-mapa-de-rotas)
  - [3.1 Páginas Públicas](#31-páginas-públicas)
  - [3.2 Páginas Administrativas (Requer Login)](#32-páginas-administrativas-requer-login)
- [4. Padrão Desacoplado (Pipeline)](#4-padrão-desacoplado-pipeline)
  - [4.1 Regras por Camada](#41-regras-por-camada)
  - [4.2 Organização por Domínio](#42-organização-por-domínio)
- [5. Composables por Domínio](#5-composables-por-domínio)
- [6. Componentes por Domínio](#6-componentes-por-domínio)
- [7. Design System — Contrato Visual Editorial](#7-design-system--contrato-visual-editorial)
- [8. Diretrizes de UX e Padrão de Layouts](#8-diretrizes-de-ux-e-padrão-de-layouts)
- [9. Tipos Compartilhados (TypeScript)](#9-tipos-compartilhados-typescript)
  - [9.1 Situação Atual](#91-situação-atual)
  - [9.2 Inventário de Tipos Existentes](#92-inventário-de-tipos-existentes)
  - [9.3 Padrões Identificados](#93-padrões-identificados)
  - [9.4 Recomendação de Centralização](#94-recomendação-de-centralização)
- [10. Histórico de Revisão](#10-histórico-de-revisão)

> **Permissões/controle de sessão:** ver `documentacao/arquitetura/permissoes.md` (modelo de permissões por entidade × papel × produto, catálogo de ilhas/botões, fluxo de sessão por domínio).

---

## 1. Stack e Visão Geral

| Camada | Tecnologia | Localização |
|---|---|---|
| **Framework** | Nuxt 3 | `front_end/` |
| **Estilização** | Tailwind CSS | `app/assets/css/` |
| **Estado** | Pinia (stores) | `app/stores/` |
| **Ícones** | Phosphor Icons via `@nuxt/icon` | — |
| **Autenticação** | Supabase Auth + `@nuxtjs/supabase` | `nuxt.config.ts` |
| **Deploy** | Cloudflare Pages | `front_end/` + `wrangler.toml` |

### Configuração de Autenticação (Supabase)

O módulo `@nuxtjs/supabase` está registrado no `nuxt.config.ts` com:

- **Login**: `/auth/login` (redirecionamento para não autenticados)
- **Callback**: `/confirm` (processa retorno de autenticação)
- **Público**: `/` (página inicial liberada)

### Variáveis de Ambiente (`.env`)

```
SUPABASE_URL=<url_do_projeto>
SUPABASE_KEY=<chave_anon>
```

---

## 2. Estrutura de Diretórios

```
front_end/
├── app/
│   ├── pages/<dominio>/        ← Orquestradores (~40-150 linhas)
│   ├── components/<dominio>/   ← Componentes de UI
│   ├── composables/<dominio>/  ← Toda lógica de negócio
│   ├── layouts/                ← base-02.vue, wide-02.vue (Editorial) + base.vue, wide.vue (legado)
│   ├── utils/                  ← Funções puras + editorialPdf.ts
│   ├── stores/                 ← Stores Pinia (app, session)
│   └── assets/css/             ← editorial.css (.ed-shell / --ed-*) + style.css (base global)
│
└── server/api/<dominio>/       ← BFFs *(detalhado no documento servidor_ssr_bff)*
```

---

## 3. Mapa de Rotas

Legenda:

| Ícone | Significado |
|---|---|
| 🔓 | Pública (sem login) |
| 🔒 | Requer autenticação |
| 👑 | Requer admin |
| `base-02` | Layout Editorial principal com slot `#sidebar` opcional sem moldura externa (`base-02.vue`) |
| `wide-02` | Layout Editorial full-width sem sidebar (`wide-02.vue`) |
| `EdAuthShell` | Shell Editorial centralizado para autenticação e status |
| `false` | Sem `NuxtLayout` automático (página standalone ou wrap explícito com `<NuxtLayout name="base-02|wide-02">`) |

### 3.1 Páginas Públicas

| Rota | UI / Shell | Auth | Orquestrador |
|---|---|---|---|
| `/` | Editorial (`LandingInstitucional/*` / `<FullPageMenu isStatic />`; tenant ENSI mantém `EnsiLanding`) | 🔓 | `pages/index.vue` |
| `/auth/login` | Editorial (`<EdAuthShell>`) | 🔓 | `pages/auth/login.vue` |
| `/auth/cadastro` | Editorial (`<EdAuthShell>`) | 🔓 | `pages/auth/cadastro.vue` |
| `/auth/recuperar_senha` | Editorial (`<EdAuthShell>`) | 🔓 | `pages/auth/recuperar_senha.vue` |
| `/auth/trocar_senha` | Editorial (`<EdAuthShell>`) | 🔓 | `pages/auth/trocar_senha.vue` |
| `/mensagem` | Editorial (`<EdAuthShell>`) | 🔓 | `pages/mensagem.vue` |
| `/oferta` | Legado (pendente migração Editorial) | 🔓 | `pages/oferta.vue` |
| `/checkout/:slug` | Legado (pendente migração Editorial) | 🔓 | `pages/checkout/[slug].vue` |
| `/checkout/sucesso` | Legado (pendente migração Editorial) | 🔓 | `pages/checkout/sucesso.vue` |
| `/trabalhe-conosco` | Legado (pendente migração Editorial) | 🔓 | `pages/trabalhe-conosco.vue` |
| `/inscricao-edital/:id` | Legado (pendente migração Editorial) | 🔓 | `pages/inscricao-edital/[id].vue` |
| `/cadastro-docente/:token` | Legado (pendente migração Editorial) | 🔓 | `pages/cadastro-docente/[token].vue` |
| `/form/:tipo_proc/:tipo_cand/:area_id/:programa_id` | Legado (pendente migração Editorial) | 🔓 | `pages/form/[tipo_proc]/[tipo_cand]/[area_id]/[programa_id].vue` |
| `/form/sucesso` | Legado (pendente migração Editorial) | 🔓 | `pages/form/sucesso.vue` |
| `/p/calendario/ciclo/:id` | Legado (pendente migração Editorial) | 🔓 | `pages/p/calendario/ciclo/[id].vue` |
| `/p/calendario/docente/:id` | Legado (pendente migração Editorial) | 🔓 | `pages/p/calendario/docente/[id].vue` |
| `/test` / `/teste-layout` | Teste dev (`base` legado em `teste-layout`) | 🔓 | `pages/test.vue` / `pages/teste-layout.vue` |

### 3.2 Páginas Autenticadas (Requer Login — 100% Migradas ao Editorial)

| Rota | Layout | Auth | Orquestrador |
|---|---|---|---|
| `/academico_oferta` | `base-02` | 🔒 | `pages/academico_oferta/index.vue` |
| `/formularios` | `wide-02` | 🔒 | `pages/formularios/index.vue` |
| `/processos` | `base-02` | 🔒 | `pages/processos/index.vue` |
| `/matriculas` | `base-02` | 🔒 | `pages/matriculas/index.vue` |
| `/docentes` | `base-02` | 🔒 | `pages/docentes/index.vue` |
| `/academico_calendario` | `base-02` | 🔒 | `pages/academico_calendario/index.vue` |
| `/calendario-salas` | `base-02` | 🔒 | `pages/calendario-salas/index.vue` |
| `/atribuicao` | `base-02` | 🔒 | `pages/atribuicao/index.vue` |
| `/diario_classe` | `base-02` | 🔒 | `pages/diario_classe/index.vue` |
| `/programacao_atividades` | `base-02` | 🔒 | `pages/programacao_atividades/index.vue` |
| `/produtos` | `base-02` | 🔒 | `pages/produtos/index.vue` |
| `/configuracoes/pagamento` | `base-02` | 🔒 | `pages/configuracoes/pagamento.vue` |
| `/meus-processos` | `base-02` | 🔒 | `pages/meus-processos/index.vue` |
| `/meus-cursos` | `base-02` | 🔒 | `pages/meus-cursos/index.vue` |
| `/minhas_atividades` | `base-02` | 🔒 | `pages/minhas_atividades/index.vue` |
| `/portal-docente/entregas` | `base-02` | 🔒 | `pages/portal-docente/entregas.vue` |

> **Nota:** O controle de autenticação é feito pelo middleware do Supabase (`@nuxtjs/supabase`), configurado em `nuxt.config.ts` com as rotas de exclusão.

---

## 4. Padrão Desacoplado (Pipeline)

> **Páginas orquestram. Componentes renderizam. Composables contêm lógica. BFFs medeiam. RPCs executam.**

```
Página (orquestrador)
  → Componente (UI)
    → Composable (lógica + estado)
      → BFF (server/api/<dominio>/)
        → RPC Supabase (SECURITY INVOKER)
          → Banco PostgreSQL
```

### 4.1 Regras por Camada

| Camada | O que faz | O que NÃO faz |
|---|---|---|
| `pages/<dominio>/index.vue` | Inicializa sessão, chama composables, monta template | Lógica de negócio, `$fetch` direto |
| `components/<dominio>/` | Renderiza UI, props, emits, `v-model` | `$fetch`, manipular rota |
| `composables/<dominio>/` | Fetch, filtros, paginação, estado reativo | Importar Vue Router |
| `server/api/<dominio>/` | Valida entrada, chama RPC, retorna JSON | Lógica complexa de negócio |
| `supabase/migrations/` | RPCs `SECURITY INVOKER`, RLS | Nunca mexer pelo dashboard |

### 4.2 Organização por Domínio

Cada domínio segue uma estrutura consistente:

```
pages/matriculas/index.vue
components/matriculas/MatriculasList.vue
components/matriculas/MatriculasModalDetalhes.vue
composables/matriculas/useMatriculasCore.ts    ← dados fixos (áreas, tabs)
composables/matriculas/useMatriculas.ts        ← dados dinâmicos (lista, filtros)
server/api/matriculas/index.get.ts
server/api/matriculas/lista.get.ts
server/api/matriculas/detalhes.get.ts
server/api/matriculas/inativar.post.ts
```

Cada domínio tem **2 composables mínimos**:
- `use<Nome>Core.ts` — dados "fixos" (áreas, tabs, fallbacks)
- `use<Nome>.ts` — dados dinâmicos (listas, filtros, paginação)

### Utils (raiz de `app/utils/`)

Funções **puras e testáveis**, sem estado:

| Arquivo | Função |
|---|---|
| `cpf.ts` | Validação de CPF |
| `date.ts` | Formatação de datas |
| `anoSemestre.ts` | Lógica de ano/semestre acadêmico |
| `viacep.ts` | Consulta de CEP |
| `EnderecoViaCEP` | Interface de retorno do ViaCEP |

---

## 5. Composables por Domínio

| Domínio | Composables |
|---|---|
| `academico_oferta/` | `useOfertaCore`, `useOfertaAreas`, `useOfertaComponentes`, `useOfertaModulos`, `useOfertaCursos`, `useOfertaCiclos`, `useOfertaProgramas`, `useProgramaForm` |
| `matriculas/` | `useMatriculasCore`, `useMatriculas` |
| `processos/` | `useProcessosCore`, `useProcessos` |
| `formularios/` | `useFormulariosCore`, `useFormulariosPerguntas` |
| `calendario/` | `useCalendarioCore`, `useCalendarioFeriados`, `useCalendarioEventos`, `useCalendarioCalendario` |
| `meus-processos/` | `useMeusProcessos` |
| `docentes/` | *(em desenvolvimento)* |
| `checkout/` | `useCheckout` |
| `produtos/` | `useProdutosCore`, `useProdutosActions` |
| `auth/` | _(via Supabase)_ |
| `configuracao-gateway/` | `useConfigGateway` |
| **Raiz** | `useCargaHoraria`, `useFavicon`, `useLandingTenant`, `useToast` |

---

## 6. Componentes por Domínio

| Domínio | Componentes |
|---|---|
| `academico_oferta/` | `OfertaTabAreas`, `OfertaTabComponentes`, `OfertaTabModulos`, `OfertaTabCursos`, `OfertaTabCiclos`, `OfertaTabProgramas`, `ModalArea`, `ModalComponente`, `ModalModulo`, `ModalCurso`, `ModalCiclo`, `ModalPrograma`, `programa/ProgramaStep*` |
| `matriculas/` | `MatriculasList`, `MatriculasModalDetalhes` |
| `processos/` | `ProcessosTabInscritos`, `ProcessosModalDetalhes`, `ProcessosModalAvaliar` |
| `form/` | _(form steps)_ |
| `formularios/` | *(em desenvolvimento)* |
| `calendario/` | *(em desenvolvimento)* |
| `docentes/` | `ModalAvaliarCandidato` |
| `checkout/` | `CheckoutResumo` |
| `produtos/` | `ProdutosTabLista`, `ModalProduto`, `ModalOferta` |
| `auth/` | _(form-based)_ |
| `configuracoes/` | `ConfigGatewayStatus` |
| `global/` | Componentes reutilizáveis (UI atoms) |
| `landing/` | Componentes da landing page |

---

## 7. Design System — Contrato Visual Editorial

> **⚠️ O contrato visual vigente do projeto foi consolidado em [`documentacao/arquitetura/design_system.md`](./design_system.md) (roteado a partir de [`.agents/skills/projeto-educlick/SKILL.md`](../../.agents/skills/projeto-educlick/SKILL.md)).**  
> As especificações antigas em `#0a0a0c`, `rounded-xl` e `<select>` nativo de `base.vue` foram descontinuadas nas rotas migradas e permanecem apenas enquanto as 10 páginas públicas restantes não são convertidas.

### Síntese do Padrão Vigente (`editorial.css`)
- **Temas dual-theme isolados sob `.ed-shell[data-ed-theme="light" | "dark"]`:**
  - Light Editorial: `--ed-surface: #FAF9F5`, cards/header `--ed-card-bg: #FFFFFF`, texto `--ed-on-surface: #1B1C1A`.
  - Dark Azulado: `--ed-surface: #13131a`, cards/header `--ed-card-bg: #181822`, campos `--ed-surface-lowest: #0e0e14`, texto `--ed-on-surface: #E8E6F0`.
  - Acento cromático dinâmico por entidade (`--ed-brand` → `--ed-secondary`), derivado de `var(--color-primary)`.
- **Tipografia:** `Raleway` (títulos/KPIs `.ed-font-headline`), `Geist` (corpo/cards/botões) e `Geist Mono` caixa alta + `tabular-nums` (`.ed-label-md`, `.ed-label-sm`, badges, abas, dropdowns).
- **Geometria nítida:** `2px` em badges/pills/tabs/paginação e `4px` em cards/botões/modais/inputs (proibido `rounded-xl`/`rounded-2xl`, gradientes decorativos e botões escondidos por `opacity: 0`).
- **Primitivos globais (`components/global/Ed*`):** `<EdDropdown>`, `<EdTabs>`, `<EdModal>`, `<EdPagination>`, `<EdStatusPill>`, `<EdBarChart>`, além de `<FullPageMenu>` e `<EdAuthShell>`.
- **Ícones:** Phosphor Icons via `@nuxt/icon` (`<Icon name="ph:..." />`).

---

## 8. Diretrizes de UX e Padrão de Layouts

1. **Regra de Ouro — Miolo (`#default`) vs. Sidebar (`#sidebar`):**
   - Toda ação primária (`+ Nova...`, busca, filtros `<EdDropdown>`, lista/grade e `<EdPagination>` ancorada no rodapé) permanece **sempre no miolo (`#default`)**, visível tanto no desktop quanto no mobile.
   - A `#sidebar` (`base-02`) contém **apenas segunda natureza**: painel resumo, exportação PDF (`editorialPdf.ts`), KPIs, gráficos `<EdBarChart>` e marcos. No mobile (`< lg`), recolhe para drawer lateral direito acessado pelo header ou pela aba fixa `< KPI`.
2. **Sidebar Sem Moldura Externa:** em `base-02.vue`, a `<aside>` de `#sidebar` não possui borda/fundo envolvente; os blocos `.ed-aside-box` apoiam-se direto sobre `--ed-surface` para parecerem parte contínua do miolo.
3. **Inputs e Autofill (`.ed-input`):** toda entrada de formulário em `.ed-shell` usa `.ed-input` (`.ed-textarea`, `.ed-input--with-icon`), com moldura `1px solid`, padding `11px 14px` e neutralização de fundo amarelo/oliva em `:-webkit-autofill` nos dois temas.
4. **Modais e Portais:** renderizar `<EdModal>` sempre dentro do `<NuxtLayout>` para herdar `.ed-shell` e `--ed-*`. Qualquer popover/tooltip teleportado fora da árvore principal deve incluir `class="ed-shell" :data-ed-theme="..."`.
5. **Dropdowns:** usar `<EdDropdown>` no lugar de `<select>` nativo nas interfaces do Design System Editorial.

---

> *(Observação: para páginas públicas legadas ainda não migradas como `/oferta`, `/checkout`, `/form`, `/trabalhe-conosco`, `/inscricao-edital`, `/cadastro-docente` e `/p/calendario/*`, consulte `style.css` até sua conversão definitiva para o padrão Editorial em [`design_system.md`](./design_system.md).)*

---

## 9. Tipos Compartilhados (TypeScript)

### 9.1 Situação Atual

O projeto **não tem** uma pasta `types/` dedicada. Os tipos estão espalhados pelos composables, cada um definindo suas próprias interfaces localmente.

```
composables/ → cada um com seus exports de interface
stores/      → sem tipos exportados
utils/       → EnderecoViaCEP
```

### 9.2 Inventário de Tipos Existentes

#### `app/utils/viacep.ts`

```typescript
export interface EnderecoViaCEP {
  logradouro: string
  bairro: string
  localidade: string
  uf: string
  cep: string
  erro?: boolean
}
```

#### `app/composables/academico_oferta/useOfertaAreas.ts`

```typescript
export interface Area {
  id: string
  nome_area: string
  descricao?: string | null
  id_entidade: string
  criado_em: string
}
```

#### `app/composables/academico_oferta/useOfertaComponentes.ts`

```typescript
export interface Componente {
  id: string
  id_entidade: string
  nome_componente: string
  descricao?: string | null
  criado_por?: string
  criado_em: string
  modificado_em: string
}
```

#### `app/composables/form/useFormInscricao.ts`

```typescript
export interface InscricaoData {
  id: string
  id_usuario: string
  id_programa: string
  id_processo: string
  status_dados: string
  status_documentacao: string
  status_candidatura: string
  tipo_processo: string
  tipo_candidatura: string
  criado_em: string
}
```

#### `app/composables/form/useFormMatricula.ts`

```typescript
export interface MatriculaData {
  id: string
  id_programa: string
  id_usuario: string
  id_pedido: string | null
  criado_em: string
}
```

#### `app/composables/formularios/useFormulariosPerguntas.ts`

```typescript
export interface Pergunta {
  id: string
  id_entidade: string | null
  nome_interno: string
  label: string
  placeholder: string
  tipo_pergunta: string
  opcoes: any
  global: boolean
  created_at: string
}
```

#### Docentes — tipo retornado por composable

```typescript
export type UseDocentesListaReturn = ReturnType<typeof useDocentesLista>;
export type UseDocentesEditaisReturn = ReturnType<typeof useDocentesEditais>;
export type UseDocentesCurriculosReturn = ReturnType<typeof useDocentesCurriculos>;
export type UseDocentesSelecaoReturn = ReturnType<typeof useDocentesSelecao>;
```

### 9.3 Padrões Identificados

| Padrão | Descrição | Prós | Contras |
|---|---|---|---|
| **Interface inline no composable** | Tipo exportado dentro do próprio composable | Coeso, perto de quem usa | Duplicado se mais de um domínio usa a mesma entidade |
| **ReturnType (docentes)** | Tipo inferido do retorno do composable | Sem declaração manual | Apenas para uso local |

### 9.4 Recomendação de Centralização

#### Criar `front_end/types/` para tipos compartilhados entre domínios

```
front_end/types/
├── aca.d.ts          ← Tipos do módulo acadêmico (Area, Componente, Modulo, Curso, Ciclo, Programa)
├── user.d.ts         ← Tipos de usuário (UserExpandido, Entidade, Produto)
├── form.d.ts         ← Tipos de formulário (Pergunta, Resposta, InscricaoData)
├── com.d.ts          ← Tipos comerciais (Pedido, Produto, Assinatura)
└── api.d.ts          ← Tipos de resposta de API (PaginatedResponse<T>, ApiResponse<T>)
```

#### Tipos genéricos de API (úteis em todo BFF)

```typescript
// types/api.d.ts
export interface PaginatedResponse<T> {
  itens: T[]
  total: number
  pagina: number
  limite: number
}

export interface ApiResponse<T = null> {
  success: boolean
  message?: string
  data?: T
}
```

#### Tipos que já poderiam ser compartilhados

| Tipo | Usado em | Candidato a |
|---|---|---|
| `Area` | `academico_oferta`, `processos`, `matriculas` | `types/aca.d.ts` |
| `Pergunta` | `formularios`, `form` | `types/form.d.ts` |

> `Area` é o caso mais claro: a mesma interface aparece em múltiplos domínios (oferta, processos, matrículas) e hoje é redeclarada em cada composable.

#### Quando manter inline

- Tipos **exclusivos** de um único composable (ex: `InscricaoData` só existe em `useFormInscricao`)
- Tipos inferidos via `ReturnType`

#### Exemplo de como ficaria

```typescript
// types/aca.d.ts — Tipos acadêmicos compartilhados
export interface Area {
  id: string
  nome_area: string
  descricao?: string | null
  id_entidade: string
  criado_em: string
}

export interface Componente {
  id: string
  id_entidade: string
  nome_componente: string
  descricao?: string | null
}

export interface Modulo {
  id: string
  id_entidade: string
  nome_modulo: string
  // ...
}
```

```typescript
// composables/academico_oferta/useOfertaAreas.ts — agora importa o tipo
import type { Area } from "~/types/aca";

// ... usar Area diretamente, sem redeclarar
```

#### Próximos passos

1. Garantir que o `tsconfig.json` inclua `~/types/*` (já deve estar configurado pelo Nuxt)
2. Migrar tipos que já são usados em mais de um lugar (`Area` é o candidato #1)
3. Adotar `PaginatedResponse<T>` e `ApiResponse<T>` como padrão nos BFFs

---

## 10. Histórico de Revisão

| Data | Descrição |
|---|---|
| 2026-12-07 | Atualizado Mapa de Rotas (Seção 3), Estrutura de Diretórios e Seções 7–8 para apontar para o **Design System Editorial** (`base-02`/`wide-02`/`EdAuthShell` + `design_system.md`), listando as 21 rotas migradas e as 10 públicas pendentes |
| 2026-08-21 | Criado `documentacao/arquitetura/permissoes.md` (permissões por entidade × papel, catálogo de recursos, fluxo de sessão) e feito o plano de multientidade para a Fase A |
| 2026-07-24 | Criado `documentacao/arquitetura/design_system.md` como referência canônica do Design System premium (cards, accent bars, pills, filtros, modais, hierarquia de aninhamento) |
| 2026-07-23 | Consolidação dos documentos: `UX_DESIGN.md`, `contrato-visual.md`, `rotas.md`, `tipos.md` em documento único de arquitetura front-end |

---

_Consolidado a partir de: `UX_DESIGN/UX_DESIGN.md`, `design-system/contrato-visual.md`, `rotas.md`, `tipos.md`_
