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

## Modelo de execução em lote

Depois que um bloco de páginas for escolhido, a execução fica pré-autorizada
para todo o bloco. Não é necessário pedir aprovação entre uma página e outra.
O trabalho segue sequencialmente, uma página por vez:

1. O agente recebe uma página e produz o inventário, o relatório de mudanças e
   as migrations locais necessárias.
2. O revisor confere o relatório, o diff, os contratos e as evidências.
3. Se houver falha, a página retorna ao mesmo agente com correções objetivas.
4. O revisor repete a validação até todos os gates passarem.
5. Só depois a próxima página do bloco começa.
6. Ao final do bloco, o usuário recebe um relatório consolidado e um roteiro de
   testes manuais.

O agente não aplica SQL remoto, não faz `db push`, não faz commit/push e não
altera outros projetos. O banco pode ser consultado somente para inventário e
validação autorizada; migrations ficam locais até a liberação posterior.

## Gates obrigatórios por página

### Gate 0 — escopo e inventário

- trabalhar somente dentro do workspace EduClick selecionado;
- mapear página, componentes, composables, BFFs, RPCs, tabelas, policies,
  grants, identidade, callers e testes existentes;
- registrar assinaturas locais/remotas e não remover nada sem verificar
  callers, dependências e compartilhamento com outros sistemas.

### Gate 1 — arquitetura do front-end

- página é orquestradora: rota, composição, estado de tela e coordenação;
- componentes são apresentação, bindings, eventos de UI, `props` e `emits`;
- lógica de domínio, validações, carregamento e mutações ficam em composables;
- componentes não fazem `$fetch`, `.rpc()`, `.from()` ou acesso direto ao
  Supabase;
- página não contém lógica de negócio nem chamadas diretas de dados;
- a tela deve permanecer componentizada, sem transformar a página em um arquivo
  monolítico.

### Gate 2 — BFF e identidade

- BFF é a fronteira entre navegador e banco;
- sessão deve ser validada server-side;
- entidade deve ser resolvida pelo domínio/sessão; `id_entidade` do cliente é
  apenas uma asserção de compatibilidade;
- auditoria e ownership usam `user_expandido`, nunca `auth.users.id` enviado
  pelo cliente;
- BFF não confia em `user_id`, papel, entidade ou autorização fornecidos no
  body/query;
- BFF não faz `.from()` direto quando existe RPC de domínio aprovada.

### Gate 3 — RPC

- padrão obrigatório: `SECURITY INVOKER`;
- papel de execução: `authenticated` quando o fluxo é autenticado;
- `service_role` não é contexto de autorização de RPC autenticada;
- `SECURITY DEFINER` só em bootstrap público, hook de Auth ou exceção extrema
  documentada, com justificativa e `search_path` protegido;
- toda função alterada/criada tem `search_path = public, pg_temp`;
- assinaturas, overloads e retornos existentes são preservados;
- mudança de assinatura exige revisão de callers e, se aplicável, migration
  explícita de `DROP`/recriação; nunca apagar migration histórica.

### Gate 4 — RLS, helpers e grants

- RLS habilitada nas tabelas sensíveis;
- `USING` e `WITH CHECK` cobrem entidade, ownership e papel reais;
- `TO` explícito nas policies;
- helpers podem ser usados quando a regra for complexa, mantendo a decisão
  dentro do contrato RLS;
- nenhum `anon`, `PUBLIC` ou `USING (true)` é aceito sem justificativa de fluxo
  público e escopo controlado;
- matriz allow/deny deve cobrir pelo menos sessão ausente, entidade divergente,
  papel sem permissão e caminho autorizado.

### Gate 5 — validação

- `git diff --check`;
- `npm run typecheck`;
- build quando a alteração atingir SSR, rotas ou bundle;
- Playwright mockado para contrato visual e Playwright real para BFF/integração;
- teste negativo sem sessão e com entidade incompatível;
- separar erro real da aplicação, erro do teste e erro de infraestrutura;
- nenhum teste pode depender de código diagnóstico temporário.

### Gate 6 — documentação e entrega

O agente entrega, por página:

- relatório do que encontrou;
- arquivos alterados e motivo de cada alteração;
- mapa página → composable → BFF → RPC → tabelas → RLS;
- migrations locais, separadas por domínio;
- comandos de validação e resultado dos testes;
- pendências, riscos e roteiro manual.

O revisor só marca a página como concluída quando o relatório e as evidências
estão coerentes com o diff. A página permanece em `a_fazer` até o teste manual
do usuário; depois disso o relatório pode ser movido para `realizados`.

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

### RPCs legadas fora do escopo de uma página

Uma RPC sem caller runtime comprovado na página auditada não deve entrar
automaticamente na migration dessa página. Ela permanece inalterada até que
seja feito inventário explícito de callers e compartilhamento entre EduClick,
CRM e financeiro.

Exemplo registrado no lote acadêmico final:

- `aca_listar_atribuicoes(uuid, uuid, uuid, integer, integer)` não é chamada
  pela cadeia atual de `/atribuicao`; por isso ficou fora da migration
  `20261202150000_atribuicao_vertical_security.sql`, inclusive sem `ALTER`,
  `REVOKE` ou `GRANT`.

## Critério de conclusão

- Cada página/fluxo possui uma cadeia BFF → RPC → tabelas → RLS → perfil
  documentada.
- Cada exceção de segurança possui justificativa e escopo explícitos.
- Nenhum fluxo autenticado depende de `service_role` para funcionar ou para
  validar autorização.
- Os achados críticos têm tarefa de correção, teste previsto e responsável
  pelo próximo lote.

