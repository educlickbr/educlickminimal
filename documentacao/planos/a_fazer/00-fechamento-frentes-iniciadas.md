# Checklist de fechamento das frentes já iniciadas

**Status:** em execução — smoke E2E dos três perfis aprovado; bateria funcional ainda pendente
**Data:** 2026-11-30  
**Objetivo:** concluir, documentar e testar as frentes já abertas antes de iniciar a auditoria página por página.

## Regra de trabalho

- Marcar como concluído somente quando houver implementação e evidência.
- Itens parcialmente concluídos permanecem separados dos concluídos.
- Não apagar RPCs, migrations históricas ou contratos compartilhados sem revisão explícita.
- Nenhuma alteração remota no Supabase é autorizada por esta checklist.

## Checklist principal

### 1. Retomada do projeto

- [x] Registrar o commit de retomada com o conteúdo que estava na worktree.
- [x] Confirmar que a branch está alinhada com `origin/main` após o commit.

### 2. Hardening de RPCs e permissões

- [x] Aplicar e validar o lote de migrations de grants, `search_path` e resolvers/sessão.
- [x] Confirmar no remoto as assinaturas, callers e contratos preservados.
- [x] Manter os contratos legados compartilhados sem remoção destrutiva.
- [ ] Executar os testes funcionais positivos/negativos por perfil.
- [ ] Tratar a lista de RPCs candidatas a remoção/depreciação, sem apagar por enquanto.

Registro relacionado: [`_referencia/01-rpcs-candidatas-a-remocao.md`](./_referencia/01-rpcs-candidatas-a-remocao.md)

### 3. Gate de produto por domínio

- [x] Implementar o gate no BFF `/api/me`.
- [x] Derivar o produto esperado pelo host, sem usar o primeiro produto ativo como fallback.
- [x] Falhar fechado para domínio desconhecido ou produto não configurado/inativo.
- [x] Preservar o comportamento do endpoint público de branding.
- [x] Confirmar que não foi necessária migration ou alteração de RPC.
- [ ] Executar smoke tests autenticados em `educlick.com.br`, `ensi.educlick.com.br` e nos domínios não registrados.

Registro relacionado: [`multientidade-permissoes-pontos-1-2/27-inventario-gate-produto.md`](./multientidade-permissoes-pontos-1-2/27-inventario-gate-produto.md)

### 4. Remoção do legado `ROLES`

- [x] Confirmar que a constante existia apenas em `front_end/stores/app.ts`.
- [x] Confirmar que não havia consumidores da constante.
- [x] Remover a constante sem migration ou alteração de banco.
- [x] Atualizar a documentação de permissões e do plano de multientidade.
- [x] Executar `npm run typecheck`.
- [x] Commitar a correção junto com a documentação desta rodada (`e181a80`).

### 5. Correção de identidade nos BFFs

- [x] Revisar os quatro BFFs que usavam `getSession().user`.
- [x] Migrar a identidade autoritativa para `serverSupabaseUser(event)`.
- [x] Preservar contratos HTTP, respostas e vínculos ao usuário expandido/entidade.
- [x] Validar no POST de matrícula que `id_usuario` pertence ao usuário autenticado.
- [ ] Testar sessão válida, ausência de sessão e token inválido/expirado.
- [x] Executar typecheck após a alteração.

Plano relacionado: [`01-corrigir-getsession-user.md`](./01-corrigir-getsession-user.md)

### 6. Guardrail `architecture:check`

- [ ] Criar `scripts/architecture-check.mjs`.
- [ ] Adicionar os modos completo, `--changed`, `--json` e `--report-only`.
- [ ] Separar dívida histórica de regressão nova.
- [ ] Documentar o uso e executar o inventário inicial.

Plano relacionado: [`02-criar-architecture-check.md`](./02-criar-architecture-check.md)

### 7. LMS Fase 2

- [x] Registrar que as fases 2.0–2.4 foram implementadas.
- [x] Confirmar remotamente os pré-requisitos de entidade, produto, programa e conteúdos.
- [x] Obter acesso autorizado às contas de admin e aluno e validar os dois smoke tests.
- [x] Confirmar/corrigir a senha de `docente-roteiro@educlick.com.br` e validar o smoke test docente.
- [ ] Executar a bateria de testes da Fase 2.
- [ ] Registrar falhas, correções e evidências de runtime.
- [ ] Só então decidir se o plano pode ser movido para `realizados` ou se a Fase 2.5 continua aberta.

Planos relacionados: [`lms_fase_2.md`](./lms_fase_2.md) e [`testes_lms_fase_2.md`](./testes_lms_fase_2.md)

### 8. Higiene da documentação de multientidade

- [x] Registrar as migrations aplicadas e a validação remota do lote principal.
- [ ] Revisar documentos que ainda dizem “draft não aplicado” quando estiverem descrevendo o lote já aplicado.
- [ ] Distinguir claramente histórico/análise, tarefa pendente e implementação concluída.
- [ ] Mover somente documentos integralmente encerrados para `realizados`.

### 9. Auditoria de componentização

- [x] Fazer o inventário inicial de páginas, componentes, composables e chamadas diretas.
- [x] Registrar prioridades P0, P1 e P2.
- [ ] Aprovar o primeiro lote de refatoração.
- [ ] Implementar e testar os lotes de componentização.

Registro relacionado: [`auditoria-componentizacao-desacoplamento.md`](./auditoria-componentizacao-desacoplamento.md)
Relatórios por fluxo e revisão: [`auditoria-componentizacao-fluxos/README.md`](./auditoria-componentizacao-fluxos/README.md)

### 10. Auditoria página por página BFF → RPC → RLS

- [ ] Iniciar somente depois de fechar os itens anteriores prioritários.
- [ ] Auditar cada rota, caller, RPC, tabela, policy, grant e perfil.
- [ ] Registrar testes allow/deny e tarefas de correção por domínio.

Plano relacionado: [`03-auditoria-pagina-por-pagina-bff-rpc-rls.md`](./03-auditoria-pagina-por-pagina-bff-rpc-rls.md)

## Próxima sequência proposta

1. Executar a bateria funcional das Fases 2.0–2.4 do LMS, começando pelos fluxos do aluno e do Portal Docente.
2. Registrar falhas, correções e evidências de runtime.
3. Atualizar os status documentais do lote de RPCs já aplicado.
4. Executar os smoke tests do gate de produto nos domínios previstos.
5. Fechar a documentação das frentes concluídas e mover somente planos integralmente encerrados.
6. Retomar a auditoria página por página.
