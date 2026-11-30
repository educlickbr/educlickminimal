# Proposta de solução — pontos 1 e 2

## 1. Princípios que serão aplicados

1. RPC de usuário/entidade/aluno: `SECURITY INVOKER` + `authenticated` + RLS/policies/helpers.
2. `SECURITY DEFINER` não será usado para compensar RLS mal definida.
3. A única exceção inicialmente aceitável é a resolução pública pré-login de domínio/branding, e somente com retorno mínimo e grant público explícito.
4. `service_role` não será concedido a RPCs de aplicação só porque o Supabase o concede por privilégio padrão.
5. `service_role` não será removido de uma RPC chamada por máquina sem primeiro mapear e substituir o chamador.
6. Toda mudança de privilégio será acompanhada de uma consulta de verificação e de testes de chamada como `anon`, `authenticated` e, quando pertinente, machine-to-machine.

## 2. Solução recomendada para domínio/branding

### Recomendação

Manter um único resolver público controlado como `SECURITY DEFINER` por enquanto, porque o fluxo deslogado precisa resolver a entidade antes de existir sessão e porque `entidade_produto` não é legível por `anon` segundo a RLS atual.

Esse `DEFINER` deve:

- usar `SET search_path = public, pg_temp`;
- normalizar/validar o host recebido;
- retornar somente `id`, nome público, domínio canônico, tema e campos de branding necessários;
- não retornar `produtos[]`, dados de usuários, papéis ou qualquer dado de aluno;
- revogar `EXECUTE` de `PUBLIC` e `service_role`;
- conceder somente aos papéis realmente necessários ao fluxo público (`anon` e, se o BFF autenticado continuar usando o mesmo resolver, `authenticated`);
- manter a justificativa escrita na migration.

`app_resolver_entidade_por_id` deve receber tratamento equivalente. O ID de query string não pode transformar a função em catálogo irrestrito de entidade/produto. A opção preferida é um retorno público mínimo por ID, sem produtos; o fallback de desenvolvimento deve ser tratado no BFF e não ampliar o grant da função.

### Alternativa a validar

Migrar ambos os resolvers para `SECURITY INVOKER` e fornecer uma view/catálogo público somente com colunas de branding. Essa alternativa elimina o `DEFINER`, mas exige revisar a policy pública atual de `user_entidades` e todos os RPCs invoker que dependem dela. Não deve ser aplicada sem uma matriz de dependências.

## 3. Solução para sessão

### `app_get_minha_sessao`

- Continuar `SECURITY INVOKER`.
- Usar `auth.uid()` como única identidade.
- Revogar `PUBLIC`, `anon` e `service_role`.
- Conceder `EXECUTE` apenas a `authenticated`.
- Manter a validação de pertencimento à entidade e a leitura de permissões por RLS.
- Não transformar a função em bypass de RLS para admin; o bypass lógico de permissões continua sendo avaliado dentro do contexto autenticado.

### `nxt_get_user_session_v1`

- Continuar `SECURITY INVOKER`.
- Revogar `PUBLIC`, `anon` e `service_role`.
- Conceder `EXECUTE` apenas a `authenticated`.
- Adicionar verificação explícita de que o ID solicitado é o `auth.uid()` da sessão, ou criar uma assinatura compatível que não receba ID de outro usuário.
- Manter o contrato de retorno que o BFF usa, sem alterar roteamento ou comportamento visual.

## 4. Solução para `service_role`

### 4.1 Privilégios padrão

Criar uma migration específica para retirar `EXECUTE` padrão de `anon`, `authenticated` e `service_role` para funções futuras, nos owners que aparecem no catálogo (`postgres` e `supabase_admin`). Depois disso, cada RPC nova deverá receber grants explícitos.

Isso evita que uma função nova seja pública por herança e torna o review de cada migration verificável.

### 4.2 Funções existentes

A revogação deve ser feita em lotes coerentes:

- sessão e identidade;
- acadêmico/LMS que acessam alunos ou entidades;
- comercial que acessa usuários/pedidos;
- catálogo público;
- machine-to-machine.

Para as funções `INVOKER` autenticadas, o destino normal é `REVOKE EXECUTE FROM PUBLIC, anon, service_role` + `GRANT EXECUTE TO authenticated`.

Para funções públicas, o destino depende do contrato:

- `anon` somente para catálogo/branding/inscrição explicitamente pública;
- `authenticated` quando exige sessão;
- ambos somente quando o mesmo contrato for comprovadamente necessário;
- nunca `service_role` por default.

A função `jwt_custom_claims` fica fora da limpeza comum porque é chamada pelo Auth Hook. A chamada do Stripe precisa de decisão própria antes de revogar o grant de `aca_criar_matricula`.

## 5. Redesign dos `DEFINER` de identidade

A troca não será feita com `ALTER FUNCTION ... SECURITY INVOKER` isolado. O desenho previsto é:

1. derivar o usuário de `auth.uid()` e do email/claims da sessão, não de IDs arbitrários do body;
2. criar helpers de RLS estáveis para verificar “é o próprio usuário”, “é membro da entidade” e “é admin da entidade”;
3. adicionar policies mínimas de INSERT/UPDATE apenas quando a operação for parte do onboarding legítimo;
4. separar auto-onboarding de atribuição administrativa de papel;
5. reduzir retornos a IDs/status necessários, sem expor dados de terceiros;
6. testar cada fluxo com sessão ausente, sessão de outro usuário, usuário correto sem entidade, membro correto e admin.

### Pontos que exigem desenho antes da migration

- `nxt_upsert_user_expandido` hoje aceita papel e entidade enviados pelo cliente.
- `aca_vincular_auth_user` aceita qualquer `p_id_user`.
- `aca_atribuir_papel_auth` permite inserir papel arbitrário.
- `aca_gerar_codigo_verificacao` e `aca_verificar_codigo` operam sobre um UUID recebido e têm etapas pré-login.
- `auth_verificar_email` pode permitir enumeração de contas; o contrato de resposta precisa ser revisto.
- `aca_completar_cadastro_docente` precisa de token, email e `auth.uid()` coerentes.

Esses itens são P0 de segurança, mas não serão implementados nesta fase de inventário.

## 6. Critérios de aceitação da implementação futura

### Grants

- `app_get_minha_sessao` e `nxt_get_user_session_v1`: `authenticated` executa; `anon`, `PUBLIC` e `service_role` não executam.
- Resolver público: somente os papéis aprovados executam; `PUBLIC` não executa; resposta não contém produtos, usuários ou papéis.
- RPC de aplicação de usuário: nenhum `service_role` sem exceção registrada.
- Funções novas: nenhum grant herdado de `pg_default_acl`.

### Segurança de dados

- usuário autenticado não lê sessão de outro `auth.uid()`;
- usuário não membro não obtém sessão da entidade;
- RLS continua sendo aplicada nas RPCs invoker;
- deny de RLS não é contornado pelo BFF;
- tentativa pública de chamar RPC autenticada retorna erro de privilégio, não dados vazios ambíguos.

### Regressão de fluxo

- `/api/me` autenticado continua carregando sessão;
- `/api/entidade/dominio` deslogado continua carregando somente branding público;
- onboarding e verificação continuam funcionando após o redesign próprio;
- Stripe só será validado depois de um mecanismo machine-to-machine aprovado.

## 7. Decisões que o agente principal precisa aprovar

1. Aceitar o resolver público mínimo como a única exceção `SECURITY DEFINER`, com `anon`/`authenticated` explícitos e sem `service_role`.
2. Aceitar que `app_get_minha_sessao` e `nxt_get_user_session_v1` sejam somente `authenticated`.
3. Autorizar a revisão das policies/helpers de onboarding antes de converter `DEFINER` de identidade.
4. Definir o destino de `aca_criar_matricula` usado pelo Stripe antes do lote global de revogação.
5. Autorizar uma migration separada para corrigir privilégios padrão de funções futuras.

