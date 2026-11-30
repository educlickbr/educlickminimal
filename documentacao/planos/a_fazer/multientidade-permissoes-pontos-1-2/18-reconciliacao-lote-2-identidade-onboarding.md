# Reconciliação local — Lote 2: identidade e onboarding

**Data:** 2026-11-24  
**Status:** bloqueado com segurança; nenhuma migration SQL criada para este lote.  
**Escopo:** reconciliação de assinaturas remotas, callers, RLS/helpers e exceções pré-login.

Este documento é o resultado da primeira etapa de implementação local. Ele não aplica SQL remoto, não altera o banco remoto e não autoriza conversão automática de `SECURITY DEFINER` para `SECURITY INVOKER`.

## Fontes reconciliadas

- [`05-inventario-rpcs-identidade.md`](./05-inventario-rpcs-identidade.md)
- [`10-inventario-acl-remoto-20261122.md`](./10-inventario-acl-remoto-20261122.md)
- [`11-correspondencia-assinaturas-callers.md`](./11-correspondencia-assinaturas-callers.md)
- [`12-matriz-rls-helpers-excecoes.md`](./12-matriz-rls-helpers-excecoes.md)
- [`13-evidencias-rls-remotas-20261123.md`](./13-evidencias-rls-remotas-20261123.md)
- migrations locais históricas de RPC/RLS
- BFFs e páginas de autenticação atualmente presentes no repositório

## Assinaturas remotas confirmadas

O artefato remoto 10 registra as seguintes assinaturas do escopo, todas como `SECURITY DEFINER` e com execução efetiva por `anon`, `authenticated` e `service_role` na fotografia de 2026-11-22:

| RPC | Assinatura remota | Caller local relevante | Decisão desta etapa |
|---|---|---|---|
| `nxt_upsert_user_expandido` | `(uuid, text, text, text, uuid, uuid, text)` | `server/api/auth/cadastro.post.ts` | bloqueada; identidade, papel e entidade vêm do body |
| `aca_find_or_create_user_expandido` | `(text, text)` | `server/api/auth/vincular-conta.post.ts` | bloqueada; busca/cria por email arbitrário e retorna UUID interno |
| `aca_vincular_auth_user` | `(uuid, uuid)` | `server/api/auth/vincular-conta.post.ts` | bloqueada; ambos os IDs vêm do body |
| `aca_atribuir_papel_auth` | `(uuid, uuid)` | `server/api/auth/vincular-conta.post.ts` | bloqueada; usuário e papel vêm do body |
| `aca_completar_cadastro_docente` | `(uuid, text, jsonb, uuid)` | `server/api/public/completar-cadastro-docente.post.ts` | bloqueada; token e identidade ainda não formam uma capacidade fechada |
| `aca_criar_docente_completo` | `(uuid, text, text, jsonb, uuid)` | `server/api/docentes/cadastro-completo.post.ts` | bloqueada; não demonstrados helper admin, RLS e auditoria coerentes |
| `aca_criar_docente_completo` | `(uuid, text, text, jsonb, integer, uuid)` | `server/api/docentes/cadastro-completo.post.ts` | bloqueada; mesma razão da sobrecarga anterior |
| `auth_verificar_email` | `(text)` | `auth/verificar-email.get.ts`, `public/verificar-inscricoes.get.ts` | bloqueada; retorno atual permite enumeração e o segundo caller depende do UUID |
| `aca_gerar_codigo_verificacao` | `(uuid, integer)` | `auth/enviar-codigo.post.ts`, `docentes/gerar-codigo.post.ts` | bloqueada; desafio não está vinculado ao caller e o código é retornado |
| `aca_verificar_codigo` | `(uuid, text)` | `auth/criar-conta.post.ts`, `docentes/verificar-codigo.post.ts` | bloqueada; UUID/código vêm do body e o retorno revela estado/tentativas |

As assinaturas acima coincidem com o artefato 11 e com os callers/runtime locais. Não foi criada assinatura alternativa por inferência.

## Reconciliação dos callers

### Autocadastro (`nxt_upsert_user_expandido`)

`front_end/app/pages/auth/cadastro.vue` chama `signUp` e depois envia ao BFF `authData.user.id`, email, nome, entidade e, implicitamente, o papel padrão. O BFF repassa `id_user`, `p_email`, `p_id_entidade` e `p_papel` à RPC.

O fato de o `supabase/config.toml` local possuir `enable_confirmations = false` não prova que o projeto remoto tenha a mesma configuração. Portanto não é seguro assumir que o BFF sempre receberá uma sessão autenticada. Além disso, a RPC atual pode escolher uma entidade padrão quando a entidade do body é nula e pode aceitar papel/entidade arbitrários.

**Contrato necessário antes de SQL:** separar provisionamento pós-signup autenticado de qualquer bootstrap pré-confirmação; derivar o usuário de `auth.uid()`; validar entidade por domínio, convite ou fluxo explicitamente aprovado; retirar papel e IDs de autoridade do body; retornar somente status mínimo.

### Vinculação (`aca_find_or_create_user_expandido`, `aca_vincular_auth_user`, `aca_atribuir_papel_auth`)

`auth/login.vue` chama o fluxo depois de `signUp`, mas `inscricao-edital/[id].vue` também envia `id_user_expandido`, `id_user` e email. O BFF ainda aceita ambos os IDs do body, cria ou localiza perfil por email, depois vincula qualquer perfil ao `id_user` recebido e atribui qualquer `id_papel` que o próprio BFF tenha encontrado.

A sessão pós-signup não foi demonstrada para todos os ambientes. Mesmo se existir, isso não corrige a autoridade dos parâmetros: `auth.uid()` precisa ser a origem do vínculo; o email deve coincidir com `auth.users`; o perfil não pode estar vinculado a outro usuário; e a autoatribuição deve ser limitada a papéis não administrativos e a um fluxo de convite/inscrição comprovado.

**Contrato necessário antes de SQL:** uma operação pós-login para vincular somente o próprio usuário, sem `p_id_user` no body; uma operação administrativa separada para papéis; e eliminação da criação pública de perfil por email arbitrário.

### Verificação de email e códigos (`auth_verificar_email`, `aca_gerar_codigo_verificacao`, `aca_verificar_codigo`)

O login usa `auth_verificar_email` antes da sessão e recebe atualmente `nome` e `id_user_expandido`. Depois usa esse UUID para solicitar código e verificar código. O endpoint público de inscrições também usa o mesmo retorno para consultar inscrições pelo UUID.

Esse compartilhamento impede uma simples limpeza de grants: o retorno atual é um mecanismo de enumeração e permite que uma chamada pública alcance um identificador interno. As RPCs de código ainda atualizam/consultam `user_expandido` por UUID arbitrário, retornam o código pela RPC de geração e revelam detalhes de existência, expiração e tentativas na verificação.

**Contrato necessário antes de SQL:** desafio opaco e vinculado a email/convite, hash no banco, expiração, consumo atômico, limite de tentativas/rate limit, canal de entrega controlado e retorno indistinguível de sucesso/falha. O endpoint público de inscrições precisa de uma operação agregada própria; não pode continuar usando o UUID devolvido por `auth_verificar_email`.

Essas funções podem continuar sendo exceções `SECURITY DEFINER` somente depois desse redesign. A exceção não autoriza `PUBLIC` nem `service_role` e não transforma as implementações atuais em contrato aprovado.

### Convite docente (`aca_completar_cadastro_docente`)

`cadastro-docente/[token].vue` cria a conta e envia ao BFF o `token`, o nome, as respostas e `userIdFromAuth` no campo `p_id_user_expandido`. A RPC local procura o convite por token e depois aceita esse ID para preencher `user_expandido`, inserir papel e vínculo.

O token é uma possível capacidade, mas o contrato ainda não está fechado: não há comprovação de que o email da sessão seja o email do convite, de que a sessão exista no ambiente remoto, de que o perfil não esteja vinculado a outro `auth.users`, nem de que as respostas estejam limitadas às perguntas/entidade do convite. A policy remota de `aca_resposta_form` também registra `ALL USING true WITH CHECK true`, o que não pode ser aceito como proteção da operação.

**Contrato necessário antes de SQL:** consumir o convite uma única vez, derivar o perfil por `auth.uid()`, conferir email/convite, validar a entidade do convite, restringir perguntas/respostas e retornar apenas status/identificador mínimo. Se houver etapa realmente anônima, ela deve ser uma operação de capacidade separada da RPC atual.

## Bloqueio específico de `aca_criar_docente_completo`

A conversão para `SECURITY INVOKER` não foi autorizada porque as pré-condições exigidas ainda não estão demonstradas:

1. **Helper admin-da-entidade:** não existe helper consolidado no inventário que prove `auth.uid()` como administrador da entidade solicitada. As policies registradas usam claims globais (`papel`/`entidades`) e não constituem, sozinhas, o contrato do helper.
2. **RLS das tabelas tocadas:** `user_expandido`, `user_entidade_user` e `user_papeis_auth` possuem escritas administrativas; `user_expandido` não tem no artefato remoto uma leitura administrativa equivalente para localizar email de terceiro. `aca_resposta_form` possui escrita ampla (`USING/WITH CHECK true`). A troca de security sem corrigir isso falharia ou manteria uma lacuna.
3. **Auditoria:** `aca_docente.criado_por`, `modificado_por` e os campos equivalentes de `aca_resposta_form` referenciam `user_expandido.id`. O BFF atual envia `event.context.user.id`, que é o UUID de `auth.users`, não o `id` de `user_expandido`. A origem correta precisa ser derivada dentro da operação a partir de `auth.uid()`.
4. **Caller/BFF:** `server/api/docentes/cadastro-completo.post.ts` não exige explicitamente `serverSupabaseUser(event)` e ainda envia `p_criado_por` como autoridade. O endpoint precisa validar sessão e papel/entidade antes de chamar uma RPC invoker; o contrato de resposta e conflito de email também precisa ser preservado.
5. **Sobrecargas:** o remoto possui as duas assinaturas de cinco e seis argumentos. Qualquer migration precisa tratar ambas explicitamente e manter somente a chamada compatível aprovada, sem deixar uma sobrecarga antiga com autoridade diferente.

**Decisão:** não foi criada migration para `aca_criar_docente_completo` e não foi alterado o BFF/types. Fazer apenas `ALTER FUNCTION ... SECURITY INVOKER` neste estado seria uma regressão funcional ou uma falsa sensação de segurança.

## Matriz de fechamento

| Operação | Assinatura fechada? | Identidade derivada de `auth.uid()`? | RLS/helpers comprovados? | Caller compatível? | SQL nesta etapa |
|---|---:|---:|---:|---:|---:|
| Autocadastro | não | não | não | não | nenhum |
| Vinculação de conta | não | não | não | não | nenhum |
| Atribuição de papel | não | não | não | não | nenhum |
| Verificação pré-login | não | não | não | não | nenhum |
| Código pré-login/admin | não | não | não | não | nenhum |
| Convite docente | não | não | não | não | nenhum |
| Cadastro manual de docente | não | não | não | não | nenhum |

Não há operação do Lote 2 que satisfaça simultaneamente as condições para uma migration local segura. Portanto, este lote termina nesta rodada com relatório de bloqueio, sem SQL especulativo.

## Por que não houve um subconjunto ACL isolado

Foi considerada a alternativa de criar somente `REVOKE EXECUTE ... FROM service_role`, sem alterar os corpos das funções. Ela não foi registrada como migration porque:

- os grants de `anon`/`authenticated` ainda dependem de saber se o `signUp` remoto cria sessão ou exige confirmação;
- `aca_find_or_create_user_expandido` e `nxt_upsert_user_expandido` têm acesso público/anon associado a contratos de identidade ainda arbitrários; retirar `PUBLIC` ou manter `anon` sem redesign não fecha a operação;
- em `auth_verificar_email` e nas RPCs de código, a escolha de grants precisa acompanhar o novo desafio pré-login e o endpoint público de inscrições, que ainda não existem;
- revogar apenas `service_role` não corrige a autoridade dos IDs do body, a enumeração nem a policy ampla de `aca_resposta_form`; seria uma redução parcial de ACL, não uma operação de segurança fechada;
- não há caller `service_role` local que precise ser preservado, mas a ausência desse caller não substitui o fechamento do contrato de cada RPC.

Assim, não existe neste lote um subconjunto ACL que possa ser aplicado isoladamente sem congelar uma decisão de contrato ou deixar a RPC insegura por desenho. O resultado correto é relatório de bloqueio e nenhuma migration.

## Próximo pacote necessário para destravar

1. Fechar, com decisão funcional, se o cadastro exige sessão imediatamente após `signUp` ou se há confirmação de email antes do provisionamento.
2. Definir o modelo de convite/desafio e sua tabela/índices/limites, incluindo consumo único e vínculo com email.
3. Desenhar e revisar helpers invoker baseados em `auth.uid()` para: `user_expandido` atual, membro da entidade, admin da entidade e autoatribuição limitada.
4. Substituir a policy ampla de `aca_resposta_form` por policies de entidade/próprio usuário adequadas ao fluxo.
5. Separar o endpoint público de inscrições da resolução de identidade e remover dependência de UUID retornado publicamente.
6. Alterar os callers para não enviarem identidade/auditoria como autoridade e atualizar `database.types.ts` somente após as assinaturas finais.
7. Só então preparar migrations separadas: helpers/policies, identidade pós-login, convite docente e exceções pré-login.

## Validações locais desta etapa

- Assinaturas alvo conferidas contra os artefatos 10 e 11.
- Todos os callers runtime encontrados por busca local e confrontados com os campos enviados.
- Definições locais mais recentes das RPCs e policies relevantes lidas nas migrations históricas.
- Evidência da policy ampla de `aca_resposta_form` confirmada no artefato 13 e na migration local.
- Nenhum `CREATE/ALTER FUNCTION`, `GRANT`, `REVOKE`, `CREATE POLICY` ou `DROP POLICY` foi criado para o Lote 2.
- Nenhuma chamada remota, commit ou push foi executada.
