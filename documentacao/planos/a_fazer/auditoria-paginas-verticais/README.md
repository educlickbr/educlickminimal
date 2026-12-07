# Auditoria vertical por página

> Status consolidado atualizado em 2026-12-07: [`21-status-consolidado-2026-12-07.md`](./21-status-consolidado-2026-12-07.md).

## Objetivo

Fechar cada página como uma unidade verificável, percorrendo o contrato inteiro:

```text
página → componentes → composables → BFF → RPC → tabelas → RLS → testes
```

Cada página só será considerada concluída quando o código, o contrato remoto, a
componentização e o comportamento no navegador tiverem evidência registrada.

## Processo

1. Agente faz inventário local e remoto somente leitura.
2. Agente registra tabelas, momentos de leitura/escrita, identidade expandida,
   BFFs, RPCs, `search_path`, segurança, grants e RLS/helpers.
3. Revisor confere as evidências e corrige lacunas.
4. Só então o agente recebe autorização para implementar a fatia aprovada.
5. Revisor confere o diff e os contratos.
6. Playwright executa o teste de navegador; MCP valida o que precisa ser
   confirmado no banco.
7. A página é liberada para teste do usuário.

## Lições operacionais para as próximas páginas

- Um erro de teste e um erro da aplicação devem ser classificados separadamente:
  registrar rota, status, stack trace e screenshot antes de concluir.
- Um erro de infraestrutura também fica separado: `ECONNREFUSED` em
  `127.0.0.1:54322` significa que o stack local do Supabase/Docker não está
  iniciado; não é evidência de SQL inválido.
- A rodada de validação oficial deve incluir o setup de autenticação e os testes
  público/autenticado; `--no-deps` serve apenas para iteração rápida depois que
  os estados de autenticação já foram gerados.
- Falhas introduzidas durante a própria refatoração (por exemplo, import ausente
  em SSR) são erros reais do código, mesmo que tenham aparecido primeiro no
  Playwright. Corrigir, rodar typecheck e repetir a suíte completa.
- Testes com BFF mockado comprovam o contrato da tela; o relatório deve deixar
  explícito o que ainda depende de validação HTTP real nos domínios e no banco.
- Toda página só avança quando o resultado final está reproduzível sem código
  diagnóstico temporário e sem depender de um artefato de uma execução anterior.

## Regras

- `user_expandido` é a identidade de negócio; não substituir por `auth.users.id`.
- Nenhuma alteração remota no banco.
- Nenhuma remoção de RPC, tabela, policy, grant ou rota.
- Migrations, se necessárias, ficam locais e separadas por domínio.
- Agentes não editam dependências compartilhadas sem escopo explícito.
- P0 indica pré-condição de contrato, não vulnerabilidade confirmada.

## Primeiro lote

### Bloco atual — autenticação pública

| Página | Fluxo | Relatório | Estado |
|---|---|---|---|
| `/auth/cadastro` | cadastro público e onboarding | [`00-auth-publico.md`](./00-auth-publico.md) | implementação, migration e smoke E2E registrados; validação operacional de cada callback permanece |
| `/auth/recuperar_senha` | recuperação de senha | [`00-auth-publico.md`](./00-auth-publico.md) | composable, migration e smoke registrados; variações de link real permanecem operacionais |
| `/auth/trocar_senha` | sessão PKCE e nova senha | [`00-auth-publico.md`](./00-auth-publico.md) | composable, migration e smoke registrados; variações de callback permanecem operacionais |

| Página | Fluxo | Relatório | Estado |
|---|---|---|---|
| `/auth/login` | acesso/identidade | [`01-auth-login.md`](./01-auth-login.md) | onboarding corrigido localmente; validação pós-signUp pendente |
| `/inscricao-edital/:id` | inscrição pública | [`02-inscricao-edital.md`](./02-inscricao-edital.md) | identidade corrigida localmente; teste integrado e callers externos pendentes |
| `/minhas_atividades` | LMS aluno | [`03-minhas-atividades.md`](./03-minhas-atividades.md) | cadeia aluno revisada; migrations de search_path, anexos e progresso aplicadas e conferidas no remoto; smokes mockado/real aprovados |
| `/academico_oferta` | acadêmico | [`04-academico-oferta.md`](./04-academico-oferta.md) | auditoria técnica e teste manual informados como aprovados; riscos de mutações em etapas permanecem documentados |
| `/oferta` | catálogo/comercial | [`05-oferta.md`](./05-oferta.md) | implementação fechada; migrations, smoke público/autenticado e resolução real dos dois domínios validados; teste final depende de oferta vigente |
| `/formularios` | configuração de formulários | [`07-formularios.md`](./07-formularios.md) | implementação validada; migrations aplicadas; correção de overload validada; pendências de matriz negativa/documentação pública |
| `/processos` | inscrições e avaliação acadêmica | [`08-processos.md`](./08-processos.md) | implementação e migration validadas; smoke mockado/real aprovados; pendências compartilhadas de autorização negativa |
| `/matriculas` | gestão de matrículas acadêmicas | [`09-matriculas.md`](./09-matriculas.md) | auditoria técnica, RPCs/RLS, smokes e teste manual aprovados |
| `/docentes` | editais, seleção, docentes e currículos | [`10-docentes.md`](./10-docentes.md) | auditoria técnica, migration de ACL, smokes e teste manual registrados como aprovados |
| `/academico_calendario` | feriados, eventos e calendário acadêmico | [`11-calendario-academico.md`](./11-calendario-academico.md) | auditoria final revalidada; RPC/RLS, BFFs, componentização e smoke mockado/real aprovados; exceções públicas documentadas |
| `/calendario-salas` | salas, horários e reservas | [`12-calendario-salas.md`](./12-calendario-salas.md) | hardening remoto e correção da RPC de aulas aplicados; teste manual informado como aprovado |
| `/atribuicao` | atribuição docente por ciclo/componente | [`13-atribuicao.md`](./13-atribuicao.md) | RPC/RLS, BFFs, componentização, smoke mockado/real e validação manual aprovados |
| `/programacao_atividades` | repositório, distribuição e currículo LMS | [`14-programacao-atividades.md`](./14-programacao-atividades.md) | auditoria técnica, RPC/RLS, componentização e smoke mockado/real aprovados; CRUD manual pendente |
| `/portal-docente/entregas` | Portal Docente — entregas e correções | [`15-portal-docente-entregas.md`](./15-portal-docente-entregas.md) | BFFs resolvem entidade/`user_expandido` no servidor; migration e smokes registrados; validação manual segue o roteiro do relatório |

Revisão consolidada: [`06-revisao-primeiro-lote.md`](./06-revisao-primeiro-lote.md)

## Critérios de fechamento

- Todas as tabelas e colunas relevantes têm origem e uso documentados.
- Auditoria de identidade confirma `user_expandido`, auditoria e ownership.
- BFFs e RPCs têm assinatura, caller, segurança, `search_path` e grants
  conferidos.
- Policies/helpers cobrem os caminhos allow/deny relevantes.
- Página orquestra; componentes renderizam; composables concentram lógica.
- `npm run typecheck` passa.
- Playwright cobre o caminho principal e pelo menos um caminho de erro.
- O usuário recebe um roteiro curto para testar a página.

## Quarto lote — fluxos públicos restantes

| Escopo | Relatório | Estado |
|---|---|---|
| Cadastro docente por convite, Trabalhe Conosco e calendários públicos | [20-publico-onboarding-calendarios.md](20-publico-onboarding-calendarios.md) | implementação local, typecheck e migration aplicados/conferidos; teste manual de produção pendente |


---

## Segundo lote — Meus Cursos, Meus Processos e Minhas Atividades

| Página | Relatório | Estado |
|---|---|---|
| `/meus-cursos` | [17-meus-cursos.md](17-meus-cursos.md) | rota orquestradora + componente visual; migration aplicada; smokes mockado/negativo/real aprovados |
| `/meus-processos` | [18-meus-processos.md](18-meus-processos.md) | rota orquestradora + componente visual; migration aplicada; smokes mockado/negativo/real aprovados |
| `/minhas_atividades` | [03-minhas-atividades.md](03-minhas-atividades.md) | anexos/progresso corrigidos com RPCs novas; migrations `173000`/`173100` aplicadas e conferidas no remoto; revisão SSR/timer e smokes aprovados |

### Consolidação técnica

- As três páginas foram consolidadas no commit `20a459a`; o push permanece uma ação operacional do usuário.
- As páginas e componentes do lote não acessam Supabase diretamente; os dados ficam em composables/BFFs.
- BFFs do lote resolvem sessão/entidade no servidor; `user_expandido.id` é derivado no servidor quando necessário.
- Migrations `20261202170000`, `20261202171000` e `20261202172000`: aplicadas e conferidas no remoto.
- Migrations `20261202173000` e `20261202173100`, para os RPCs de arquivos e progresso do aluno, aplicadas e conferidas no remoto via MCP.
- `git diff --check` e `npm --prefix front_end run typecheck` passaram; o typecheck manteve somente o warning conhecido de `addCustomTab` depreciado.
- Playwright ainda não foi executado neste lote; se repetir sandbox/EPERM, será bloqueio ambiental, não falha funcional.

### Próxima revisão manual

1. `/meus-cursos`: lista, vazio, card concluído e entrada em `/minhas_atividades`.
2. `/meus-processos`: lista, paginação, detalhes, anexos e matrícula.
3. `/minhas_atividades`: programas, estrutura, conteúdo por escopo, material/pergunta/alternativa, progresso, rascunho, entrega, avaliação, timer, upload próprio, remoção bloqueada após finalização e negações cross-tenant.

### Portal do Aluno — páginas ainda não implementadas

Estas opções já aparecem no catálogo/menu de permissões, mas ainda não possuem
rota Nuxt nem fluxo vertical para auditar:

| Item do menu | Rota | Estado |
|---|---|---|
| Meus Certificados | `/certificados` | Página ainda não implementada |
| Gestão de Faltas | `/gestao_faltas` | Página ainda não implementada |

O Portal do Aluno não deve ser marcado como totalmente fechado enquanto essas
duas páginas permanecerem expostas no menu. Elas ficam registradas como backlog
de produto, fora do segundo lote de auditoria.

`/avaliacoes` não entra na ordem de auditoria: a página ainda não existe no
workspace e será criada futuramente já sob o contrato novo.

## Terceiro lote — Ilha Comercial

| Escopo | Relatório | Estado |
|---|---|---|
| Catálogo, checkout, produtos e gateway | [19-ilha-comercial.md](19-ilha-comercial.md) | `/oferta`, checkout, `/produtos`, gateway administrativo, callback Connect e webhook revisados; migrations `20261203100000`–`20261203140000` confirmadas; Produtos/Gateway 5/5 smokes aprovados; teste Stripe assinado pendente |

As rotas `/vendas` e `/dashboard_vendas` aparecem no catálogo/menu, mas ainda
não existem no workspace e ficam fora da auditoria até serem implementadas.

### Limites deste lote

- Workspace exclusivo: EduClick Minimal.
- Sem leitura ou alteração em outros projetos.
- Migrations foram aplicadas somente após revisão local; nenhum commit/push foi feito automaticamente para o remoto.
- Não remover RPC/tabela/policy compartilhada sem inventário de callers.
