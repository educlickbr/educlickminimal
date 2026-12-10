# Página Matrículas (`/matriculas`)

## Visão Geral

Tela **administrativa** para gestão de matrículas de alunos nos programas acadêmicos:

- **Abas dinâmicas por Área** — carregadas via RPC, com filtro por área acadêmica
- **Cards de alunos matriculados** — foto (ou avatar), nome, email, programa, turma, badges de status
- **Filtros** — ano/semestre (algarismos romanos), programa, ciclo via RPC, status (ativa/inativa/cancelada), busca por nome/email
- **Paginação** — 20 itens por página, scroll interno, paginação fixa no rodapé
- **Modal de Detalhes** — exibe as respostas do formulário de matrícula preenchido pelo aluno, com abas por bloco e arquivos/fotos
- **Modal de Inativação** — confirmação para inativar matrícula, com atualização reativa instantânea do badge no card

**Rota:** `/matriculas` | **Layout:** `base-02` (com `#sidebar` sem moldura via `MatriculasDashboardSidebar`) | **Orquestrador:** `pages/matriculas/index.vue`

---

## Arquitetura (padrão desacoplado)

Pipeline: **Orquestrador → Componente → Composable → BFF → RPC → Banco**

```
app/pages/matriculas/index.vue                           ← orquestrador
app/components/matriculas/
├── MatriculasList.vue                                     ← tabs + filtros + cards + paginação
├── MatriculasModalDetalhes.vue                            ← formulário preenchido em modo leitura
└── MatriculasModalInativar.vue                            ← confirmação da ação
app/composables/matriculas/
├── useMatriculasCore.ts                                   ← sessão, entidade ativa, áreas e tabs
├── useMatriculas.ts                                       ← dados, filtros, paginação e fotos
├── useMatriculasDetalhes.ts                               ← detalhe e signed URLs
├── useMatriculasAcoes.ts                                  ← inativação
└── useMatriculasPage.ts                                   ← composição do fluxo
server/api/matriculas/
├── index.get.ts                                           ← GET áreas (RPC aca_get_areas_para_processos)
├── lista.get.ts                                           ← GET matrículas paginadas
├── detalhes.get.ts                                        ← GET dados completos para modal
├── inativar.post.ts                                       ← POST inativar matrícula
└── turmas.get.ts                                          ← GET turmas para dropdown (opcional)
supabase/migrations/
├── 20260713000001_add_status_to_aca_matricula.sql         ← ADD COLUMN status
├── 20260713000002_rpc_aca_get_matriculas_filtradas.sql    ← RPC listagem paginada
├── 20260713000003_rpc_aca_inativar_matricula.sql          ← RPC de inativar
├── 20260713000004_rpc_aca_get_turmas_para_matriculas.sql  ← RPC turmas para dropdown
├── 20260713000005_fix_rpc_aca_get_matriculas_filtradas.sql ← fix ORDER BY
└── 20261209170000_matriculas_filtros_programa_ciclo.sql    ← filtros independentes
```

### Estrutura de diretórios

```
front_end/app/
├── pages/matriculas/index.vue
├── components/matriculas/
│   ├── MatriculasList.vue
│   ├── MatriculasModalDetalhes.vue
│   └── MatriculasModalInativar.vue
├── composables/matriculas/
│   ├── useMatriculasCore.ts
│   ├── useMatriculas.ts
│   ├── useMatriculasDetalhes.ts
│   ├── useMatriculasAcoes.ts
│   └── useMatriculasPage.ts

server/api/matriculas/
├── index.get.ts
├── lista.get.ts
├── detalhes.get.ts
├── inativar.post.ts
└── turmas.get.ts

supabase/migrations/
├── 20260713000001_add_status_to_aca_matricula.sql
├── 20260713000002_rpc_aca_get_matriculas_filtradas.sql
├── 20260713000003_rpc_aca_inativar_matricula.sql
├── 20260713000004_rpc_aca_get_turmas_para_matriculas.sql
├── 20260713000005_fix_rpc_aca_get_matriculas_filtradas.sql
├── 20261209160000_realign_cursos_livres_ciclos_semestres.sql
├── 20261209170000_matriculas_filtros_programa_ciclo.sql
└── 20261201130000_harden_matriculas_vertical.sql
```

---

## Fluxo de Dados

### Áreas (abas dinâmicas)
```
GET /api/matriculas
  → RPC aca_get_areas_para_processos(p_id_entidade)
    → aca_area LEFT JOIN aca_programa LEFT JOIN aca_processo_seletivo
    → retorna { id, nome_area, qtd_processos_ativos }
```
> Reusa a mesma RPC da página de Processos Seletivos.

### Matrículas (cards + paginação)
```
GET /api/matriculas/lista?pagina=1&limite=20&id_area=Y&ano_semestre=26Is&id_programa=P&id_turma=T&status=ativa&busca=Z
  → RPC aca_get_matriculas_filtradas(p_id_entidade, p_id_area, p_ano_semestre, p_id_programa, p_id_turma, p_busca, p_status, p_pagina, p_limite)
    → aca_matricula
      JOIN user_expandido (nome, email)
      JOIN aca_programa (descricao)
      LEFT JOIN aca_area (nome_area)
      LEFT JOIN com_pedido (valor_pago_centavos)
      LEFT JOIN aca_resposta_form (pergunta "sua_foto" → id_arquivo)
      LEFT JOIN aca_ciclo_programa + aca_ciclo (turma, ano_semestre)
    → retorna { itens[], total, pagina, limite }
```

### Fotos (signed URLs)
```
Para cada matrícula com id_foto:
  GET /api/r2/sign?id=ID_ARQUIVO
    → global_arquivos (path)
    → HMAC SHA-256 + worker_url → signedUrl
```

### Detalhes (modal)
```
GET /api/matriculas/detalhes?id_matricula=X
  → RPC aca_get_matricula_detalhes_admin(p_id_matricula)
    → matrícula + user_expandido + programa + área + turma
    → configuração do formulário (hierarquia programa→área)
    → respostas por user_expandido.id
  → retorna { matricula, programa, blocos[], perguntas[], respostas{} }
```

### Inativação
```
POST /api/matriculas/inativar { id, status }
  → RPC aca_inativar_matricula(p_id, p_status)
    → Valida status permitido
    → Verifica se matrícula existe
    → UPDATE aca_matricula SET status = p_status
    → retorna { success, id, status }
  → Composable atualiza o card e recarrega a lista
```

---

## APIs

| Método | Endpoint | Pipeline |
|---|---|---|
| `GET` | `/api/matriculas` | → entidade resolvida da sessão + RPC `aca_get_areas_para_processos` |
| `GET` | `/api/matriculas/lista` | → RPC `aca_get_matriculas_filtradas` |
| `GET` | `/api/matriculas/detalhes` | → entidade da sessão + RPC `aca_get_matricula_detalhes_admin` |
| `POST` | `/api/matriculas/inativar` | → RPC `aca_inativar_matricula` |
| `GET` | `/api/matriculas/turmas` | → RPC `aca_get_turmas_para_matriculas` (uso opcional) |

### APIs externas usadas
| Endpoint | Motivo |
|---|---|
| `/api/r2/sign` | Signed URLs para fotos de perfil e arquivos |

---

## Composables

| Composable | Responsabilidade |
|---|---|
| `useMatriculasCore` | sessão, entidade ativa, `fetchAreas()`, `areas`, `loadingAreas`, `activeTab`, `setActiveTab()` |
| `useMatriculas` | `fetchMatriculas()`, `fetchTurmas()`, filtros server-side, paginação, fotos e funções de apresentação |
| `useMatriculasDetalhes` | detalhe, arquivos assinados e estado da aba do formulário |
| `useMatriculasAcoes` | confirmação, mutação e erro da inativação |
| `useMatriculasPage` | coordena inicialização, watchers e comunicação entre lista/modais |

---

## Componentes

| Componente | Props | Emits | Descrição |
|---|---|---|---|
| `MatriculasList` | `areas`, `activeTab`, `setActiveTab`, `ctx` | `verDetalhes(id)`, `inativar(id, dados)` | Tabs de áreas + barra de filtros + cards + paginação. Versão adaptada de `ProcessosTabInscritos` |
| `MatriculasModalDetalhes` | `ctx` | — | Exibe formulário de matrícula preenchido com abas por bloco, thumbnails de foto e links para arquivos |
| `MatriculasModalInativar` | `ctx` | — | Confirma a inativação sem concentrar lógica na página |

---

## Lógica de Negócio

### Tabela principal: `aca_matricula`
```sql
aca_matricula
  id                    UUID PRIMARY KEY
  id_entidade           UUID FK → user_entidades
  id_programa           UUID FK → aca_programa
  id_usuario            UUID FK → user_expandido (aluno)
  id_pedido             UUID FK → com_pedido (opcional)
  status                TEXT ('ativa', 'inativa', 'cancelada') ← NOVO
  declaracao_matricula  BOOLEAN
  arquivo_declaracao_matricula UUID FK → global_arquivos
  criado_por            UUID
  criado_em             TIMESTAMPTZ
  modificado_por        UUID
  modificado_em         TIMESTAMPTZ
```

### Status da matrícula
- **`ativa`** → Badge `● Ativa` (verde) — matrícula vigente
- **`inativa`** → Badge `○ Inativa` (cinza) — matrícula desativada pelo admin
- **`cancelada`** → Badge `✕ Cancelada` (vermelho) — matrícula cancelada

### Ano/Semestre — convenção do banco (reusada de Processos)
- Formato: `26Is` (ano 26, semestre I = 1º), `26IIs` (semestre II = 2º)
- Utilitário compartilhado: `front_end/app/utils/anoSemestre.ts`
- `getAnoSemestreAtual()` calcula o código a partir da data local: janeiro–junho → `I`, julho–dezembro → `II`.
- `getSemestresParaDrop(3)` gera opções de navegação sem duplicar a regra de cálculo.
- A página de Matrículas inicia no semestre atual, mas mantém `TODOS OS SEMESTRES` como opção explícita.

### Programa e ciclo
- Matrícula é vinculada ao **programa**, não à turma diretamente
- O programa pode atravessar vários semestres e um ciclo pode ser compartilhado por vários programas.
- Os filtros de programa e ciclo são independentes e opcionais.
- O semestre é a única restrição das opções dos dois dropdowns.
- Somente ciclo selecionado lista todos os programas vinculados àquele ciclo; somente programa lista todas as matrículas do programa; ambos selecionados formam a interseção.
- O ciclo exibido no card é a primeira associação dentro do escopo selecionado (semestre/ciclo), ordenada por `data_ini`; o filtro de ciclo é server-side.

### Hierarquia de formulário (reusada de Processos)
```
aca_get_form_config_completo:
  1. Tenta config por programa_id + tipo_proc='matricula' + tipo_cand='estudante'
  2. Se não encontrar, herda da área do programa
```

### Foto de perfil (reusada de Processos)
```
aca_resposta_form (pergunta global "sua_foto", nome_interno="sua_foto")
  → id_arquivo → global_arquivos.id
    → /api/r2/sign?id=X → signedUrl → <img>
```
Fallback: avatar com inicial do nome.

### Inativação com reatividade
```
Modal Inativar → POST /api/matriculas/inativar → RPC UPDATE
  → orquestrador: ctx.atualizarStatusInPlace(id, 'inativa')
    → badge no card reage instantaneamente
```
Botão "Inativar" fica desabilitado se matrícula já estiver inativa ou cancelada.

### Paginação
- 20 itens por página (limite fixo no composable)
- Scroll interno na área de cards (`flex-1 overflow-y-auto`)
- Paginação fixa no rodapé (`shrink-0`)
- Range de páginas: primeiras 5 + "..." + últimas 2
- Reset para página 1 ao mudar aba, ano/semestre, busca ou status

### Filtros
- **Área** → RPC (recarrega)
- **Ano/Semestre** → RPC (recarrega)
- **Programa** → RPC (opcional, independente do ciclo)
- **Ciclo** → RPC (opcional, independente do programa; opções restritas pelo semestre)
- **Status** → RPC (recarrega)
- **Busca** → RPC (recarrega, busca por nome_completo ILIKE ou email ILIKE)

O KPI de ciclos conta ciclos vinculados ao escopo mesmo quando ainda não há
matrículas; o KPI de matrículas permanece zero nesses casos.

---

## Estados da UI

| Estado | Renderização |
|---|---|
| `loadingAreas` | Spinner centralizado |
| `areas.length === 0` | Empty state com ícone e mensagem |
| `loading` (matrículas) | 5 skeleton cards |
| `matriculas.length === 0` | Empty state "Nenhuma matrícula encontrada" |
| `total > 0` | Paginação visível no rodapé |
| Normal | Cards com avatar/foto, nome, email, programa, turma, badge de status, data, botões |

---

## Contrato Visual Aplicado (Design System Editorial)

> Ver especificação completa em [`design_system.md`](../arquitetura/design_system.md).

- **Layout (`base-02`):** `#header-tabs` com `<EdTabs>` por área (sobe para o topo no mobile), miolo (`#default`) com filtros estruturados + cards `.ed-card` + `<EdPagination>` ancorada no rodapé, e `#sidebar` sem moldura externa (`MatriculasDashboardSidebar`) dedicada a indicadores KPI, contagem e exportação.
- **Filtros:** `<EdDropdown variant="inline">` (semestre, turma, status) + busca textual; em `< md` colapsa para linha única **Busca + `FILTROS`** com contador.
- **Cards e Ações:** `.ed-card` (`border-radius: 4px`, `--ed-card-bg`, borda `1px solid var(--ed-outline-variant)`), avatar `48×48px`, badges `--ed-secondary-container` / `--ed-surface-container`, `<EdStatusPill>` para status e botões de ação `.ed-act-btn` sempre visíveis.
- **Modais (`<EdModal>`):** `MatriculasModalDetalhes` e `MatriculasModalInativar` renderizados dentro do `<NuxtLayout name="base-02">` para herdar `.ed-shell` e tokens Light/Dark `--ed-*`.

---

## Paralelo com a página de Processos Seletivos

| Elemento | `/processos` | `/matriculas` |
|---|---|---|
| Tabela principal | `aca_processo_seletivo_inscricoes` | `aca_matricula` |
| Orquestrador | `pages/processos/index.vue` | `pages/matriculas/index.vue` |
| Componente principal | `ProcessosTabInscritos.vue` | `MatriculasList.vue` |
| Modal detalhes | `ProcessosModalDetalhes.vue` | `MatriculasModalDetalhes.vue` |
| Modal ação | `ProcessosModalAvaliar.vue` (3 toggles) | Modal de confirmação inline (inativar) |
| Core composable | `useProcessosCore.ts` | `useMatriculasCore.ts` |
| Data composable | `useProcessos.ts` | `useMatriculas.ts` |
| BFF áreas | `index.get.ts` | `index.get.ts` (mesma RPC) |
| BFF dados | `inscricoes.get.ts` | `lista.get.ts` |
| BFF detalhes | `detalhes.get.ts` | `detalhes.get.ts` |
| BFF ação | `avaliar.post.ts` | `inativar.post.ts` |
| Badges | 3 (Dados, Docs, Candidatura) | 1 (Ativa/Inativa/Cancelada) |
| Filtro extra | — | Filtro de Turma + Filtro de Status |

---

## Dependências com outras partes do sistema

### Reusa de Processos Seletivos
- RPC `aca_get_areas_para_processos` (mesma, sem alterações)
- RPC `aca_get_form_config_completo` (com `tipo_proc => 'matricula'`)
- RPC `aca_get_respostas_usuario`
- Utils `anoSemestre.ts`
- Lógica de signed URLs via `/api/r2/sign`
- Mesmo contrato visual (cards, badges, tabs, modais)

### Nova infraestrutura criada
- Coluna `status` em `aca_matricula` (migration 00001)
- RPC `aca_get_matriculas_filtradas` (migration 00002, corrigida em 00005)
- RPC `aca_inativar_matricula` (migration 00003)
- RPC `aca_get_turmas_para_matriculas` (migration 00004, uso opcional)
- 5 BFFs em `server/api/matriculas/`
- 5 composables em `composables/matriculas/`
- 3 componentes em `components/matriculas/`
- Página orquestradora em `pages/matriculas/index.vue`

---

## Histórico de Mudanças

### 2026-12-01 — Auditoria vertical e hardening local

- Página reduzida a orquestração via `useMatriculasPage`.
- Detalhes e inativação movidos para composables e componentes próprios.
- BFFs passaram a resolver a entidade pela sessão autenticada e deixaram de
  consultar tabelas diretamente no detalhe.
- Filtro de turma passou a ser server-side.
- Migration `20261201130000_harden_matriculas_vertical.sql` aplicada no remoto.
- Typecheck, build, smoke mockado e smoke real da página passaram.
- Lista, filtros, detalhes e inativação foram validados no fluxo administrativo.

### 2026-07-13 — Criação da página

**Banco de dados:**
- Migration `00001`: Adiciona coluna `status` (ativa/inativa/cancelada) em `aca_matricula`, com índice e CHECK constraint. Atualiza RPC `aca_criar_matricula` para explicitar status.
- Migration `00002`: Cria RPC `aca_get_matriculas_filtradas` — listagem paginada com JOINs (aluno, programa, área, turma, foto), filtros por área, ano/semestre, turma, status e busca textual.
- Migration `00003`: Cria RPC `aca_inativar_matricula` — valida status, verifica existência, UPDATE com modificado_em.
- Migration `00004`: Cria RPC `aca_get_turmas_para_matriculas` — lista turmas com matrículas para dropdown.
- Migration `00005`: Corrige ORDER BY no `jsonb_agg` (referenciava `m.criado_em` em escopo onde `m` não era visível).

**BFFs (server/api/matriculas/):**
- `index.get.ts` — GET áreas (reusa RPC de processos)
- `lista.get.ts` — GET matrículas paginadas com todos os filtros
- `detalhes.get.ts` — GET via `aca_get_matricula_detalhes_admin`: matrícula + programa + turma + form config + respostas
- `inativar.post.ts` — POST para inativar/reativar matrícula
- `turmas.get.ts` — GET turmas para dropdown (opcional)

**Composables:**
- `useMatriculasCore.ts` — sessão, entidade ativa, áreas e tabs
- `useMatriculas.ts` — fetch, filtros server-side (ano, turma, busca, status), paginação e fotos
- `useMatriculasDetalhes.ts` — carregamento do modal e signed URLs
- `useMatriculasAcoes.ts` — confirmação e mutação de inativação
- `useMatriculasPage.ts` — composição do fluxo da página

**Componentes:**
- `MatriculasList.vue` — tabs de áreas, barra de filtros (4 inputs), cards de matrícula com avatar/nome/email/programa/turma/badge/data, botões Detalhes + Inativar, paginação
- `MatriculasModalDetalhes.vue` — exibe formulário de matrícula com abas por bloco, fotos em thumbnail, links para arquivos

**Página:**
- `pages/matriculas/index.vue` — orquestrador de layout e composição, sem `$fetch` ou lógica de negócio
- `layouts/base.vue` — adicionado pageTitle para rota `/matriculas`

**Design:**
- Removido título do conteúdo da página (já existe no header do layout)
- Padding superior reduzido para aproximar o header do layout dos filtros
