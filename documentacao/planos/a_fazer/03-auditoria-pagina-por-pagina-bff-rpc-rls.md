# Plano — Auditoria página por página: BFF → RPC → RLS

**Status:** 🔴 A fazer

> Esta decisão substitui, para novos fluxos, rascunhos anteriores que tratavam
> `anon` como candidato aceitável para `SECURITY DEFINER`. Inventários antigos
> permanecem como evidência histórica; a auditoria deve decidir caso a caso a
> revogação ou a migração dos grants existentes.

## Objetivo

Auditar cada página/fluxo do EduClick de ponta a ponta, registrando a cadeia:

```text
página → composable → BFF → RPC → tabelas → policies/RLS → perfil/entidade
```

O objetivo é confirmar que o acesso real do banco corresponde ao contrato da
página, sem confiar apenas no middleware, no store ou na visibilidade de botões.

## O que deve ser verificado em cada página

- [ ] Rota e perfil esperado (`admin`, gestor, docente, aluno etc.).
- [ ] Composable e endpoints BFF consumidos.
- [ ] Validação de autenticação com `serverSupabaseUser(event)` ou equivalente
  autoritativo.
- [ ] RPC chamada, assinatura, parâmetros e retorno.
- [ ] `SECURITY INVOKER` ou exceção `SECURITY DEFINER` autenticada, com
  justificativa e `search_path` protegido.
- [ ] Grants: somente os papéis necessários; nunca tratar `service_role` como
  consumidor ou contexto de autorização.
- [ ] Inventariar qualquer grant para `anon` e qualquer função `DEFINER` usada
  sem sessão; não aprovar novos casos e registrar a estratégia de migração ou
  revogação antes de alterar o fluxo público.
- [ ] Tabelas tocadas e escopo por `auth.uid()`, ownership e `id_entidade`.
- [ ] RLS habilitada em todas as tabelas sensíveis.
- [ ] Policies cobrindo somente as operações necessárias (`SELECT`, `INSERT`,
  `UPDATE`, `DELETE`).
- [ ] `TO` explícito nas policies (`authenticated`, `anon`, etc.).
- [ ] Ausência de policy pública ou anônima indevida.
- [ ] `USING` e `WITH CHECK` impedindo acesso/criação/alteração fora do escopo.
- [ ] Índices para ownership, entidade e joins usados pelas policies/RPCs.
- [ ] Casos positivos e negativos testados com os perfis reais do fluxo.

## Sobre `PUBLIC`, `anon` e `USING (true)`

Uma policy sem `TO` vale para `PUBLIC`, isto é, não restringe o alvo a
`authenticated` ou `anon`. Já `USING (true)` faz a condição de visibilidade
ser sempre verdadeira para o papel alcançado pela policy. Exemplos:

- `TO authenticated USING (true)`: qualquer usuário logado pode enxergar todas
  as linhas da tabela.
- `TO anon USING (true)`: qualquer acesso anônimo permitido pela tabela pode
  enxergar todas as linhas.
- `WITH CHECK (true)`: qualquer linha passa na condição de INSERT/UPDATE para o
  papel alcançado.

Isso pode ser correto para um catálogo realmente público, mas em tabela de
usuários, entidade, matrícula, financeiro, documentos ou qualquer dado
sensível é um achado de segurança. A auditoria deve confirmar se existe
ownership/entidade/papel real; se não existir, registrar a correção necessária.

## Ordem de execução

- [ ] Montar inventário das páginas em `front_end/app/pages/`.
- [ ] Agrupar páginas que compartilham o mesmo BFF/RPC sem perder o registro de
  cada rota e perfil.
- [ ] Começar por autenticação, sessão, entidade/branding e páginas públicas.
- [ ] Auditar depois os domínios acadêmico, LMS, comercial, formulários,
  calendário, docentes, aluno e arquivos/R2.
- [ ] Para cada fluxo, preencher uma matriz com página, BFF, RPC, tabelas,
  policies, grants, perfil, resultado e pendências.
- [ ] Registrar achados como tarefas separadas quando a correção não puder ser
  feita com segurança no mesmo lote.
- [ ] Repetir a verificação após cada migration ou mudança de BFF relevante.
- [ ] Ao finalizar um domínio, atualizar a documentação da arquitetura e o
  inventário de contratos.

## Entregáveis

- [ ] Matriz auditada por página/fluxo.
- [ ] Lista de RPCs sem consumidor, com consumidor não documentado ou com
  consumidor fora do BFF.
- [ ] Lista de funções `DEFINER`, grants, policies e tabelas que exigem
  correção.
- [ ] Lista de policies com alvo implícito `PUBLIC`, `anon` indevido,
  `USING (true)` ou `WITH CHECK (true)` indevido.
- [ ] Lista de índices ausentes em colunas de escopo/ownership.
- [ ] Registro de testes positivos e negativos por perfil.
- [ ] Plano de correção priorizado por risco, sem alterar migrations históricas.

## Critério de conclusão

- Cada página/fluxo possui uma cadeia BFF → RPC → tabelas → RLS → perfil
  documentada.
- Cada exceção de segurança possui justificativa e escopo explícitos.
- Nenhum fluxo autenticado depende de `service_role` para funcionar ou para
  validar autorização.
- Os achados críticos têm tarefa de correção, teste previsto e responsável
  pelo próximo lote.

