# Proposta Lote 2 — identidade e onboarding

**Status:** proposta documental em revisão. Nenhuma migration, código, SQL remoto, commit ou push foi feito nesta etapa.

## Base da análise

Esta proposta cruza os artefatos [`05`](./05-inventario-rpcs-identidade.md), [`10`](./10-inventario-acl-remoto-20261122.md), [`11`](./11-correspondencia-assinaturas-callers.md), [`12`](./12-matriz-rls-helpers-excecoes.md) e [`13`](./13-evidencias-rls-remotas-20261123.md), além das definições locais das migrations históricas. O catálogo remoto de 2026-11-22 registrou `service_role` efetivo nas 228 RPCs auditadas; nas funções deste documento também há execução efetiva para `anon`/`authenticated`, por ACL explícito ou por `PUBLIC`. Isso é evidência, não autorização para alterar grants.

## Decisão de classificação

- **Conversão para `INVOKER` + `authenticated`:** somente o cadastro manual de docente é candidato, e ainda depende de helpers/policies e da derivação da identidade por `auth.uid()`.
- **Redesign obrigatório:** `nxt_upsert_user_expandido`, `aca_find_or_create_user_expandido`, `aca_vincular_auth_user`, `aca_atribuir_papel_auth` e `aca_completar_cadastro_docente`. Todos recebem IDs, email, papel ou entidade do body e hoje usam `DEFINER` para atravessar policies administrativas.
- **Exceções pré-login mínimas:** `auth_verificar_email`, `aca_gerar_codigo_verificacao` e `aca_verificar_codigo`, tratadas separadamente abaixo. A exceção só é aceitável com retorno mínimo, capacidade/token vinculada, limite de tentativas e grants sem `PUBLIC`/`service_role`.

## Matriz função a função

| RPC / assinatura | Caller local | Tabelas e RLS/policies observadas | Autoridade atual dos parâmetros e risco | Helper/policy necessário | Retorno e alvo de segurança/grant |
|---|---|---|---|---|---|
| `nxt_upsert_user_expandido(uuid, text, text default '', text default '', uuid default null, uuid default null, text default 'aca_candidato')` | `server/api/auth/cadastro.post.ts`; body fornece `id_user`, email, papel e entidade | `auth.users`; `user_expandido`; `user_entidades`; `user_papeis`; `user_papeis_auth`; `user_entidade_user`. As escritas de perfil/vínculos são administrativas; leituras próprias são por `auth.uid()`/claims. | Pode criar ou atualizar o perfil de outro `p_user_id`, escolher entidade/papel e usar fallback da primeira entidade. Retorna IDs internos e captura `SQLERRM`. Risco crítico de provisionamento entre usuários/tenants e enumeração. | Helper de identidade pós-signup (`auth.uid()`), validação de email em `auth.users`, seleção de entidade por convite/fluxo validado e autoatribuição limitada; policies de insert/update próprias. | JSON atual expõe `id_user_expandido`, papel e entidade. Redesenhar para status/IDs mínimos. Alvo: `INVOKER`, somente `authenticated`, sem `anon`/`service_role`; se o cadastro precisar ocorrer sem sessão, usar mecanismo de onboarding separado e restrito. |
| `aca_find_or_create_user_expandido(text, text default '')` | `server/api/auth/vincular-conta.post.ts`; chamado após signup, mas o endpoint aceita email/nome do body | `user_expandido`: select do próprio usuário e escritas administrativas; não há policy de insert público comprovada. | Busca por email arbitrário e cria perfil sem `id_user`; permite preparar/descobrir perfil de terceiro. O ACL remoto mostra `DEFINER` e execução efetiva por `anon`, `authenticated` e `service_role`. | Helper que compare `auth.uid()` com `auth.users.email` e vínculo/convite; policy de criação do próprio perfil ou fluxo transacional interno. | Retorna UUID puro, que é identificador interno. Redesenhar para retorno mínimo e idempotente. Alvo: `authenticated` somente; não converter antes de remover busca arbitrária por email e de fechar a criação no próprio usuário. |
| `aca_vincular_auth_user(uuid p_id_user_expandido, uuid p_id_user)` | `server/api/auth/vincular-conta.post.ts`; ambos os IDs vêm do body | `user_expandido`; policy de update é administrativa, enquanto select é do próprio usuário. | Atualiza qualquer perfil para qualquer `p_id_user`; não valida `auth.uid()`, email, convite nem posse. Risco de takeover de perfil. | Helper `vincular_proprio_auth_user()` derivando `p_id_user` de `auth.uid()`, validando email/convite e impedindo vínculo já ocupado; policy de update do próprio perfil ou função estreita. | JSON `{success,message}` atual é genérico, mas não compensa a autoridade indevida. Alvo: `INVOKER authenticated` após redesign; sem `anon`/`service_role`. |
| `aca_atribuir_papel_auth(uuid p_id_user, uuid p_id_papel)` | `server/api/auth/vincular-conta.post.ts`; papel é descoberto pelo BFF, mas o ID é enviado pelo body | `user_papeis_auth`; policy de insert é administrativa e select é do próprio usuário; `user_papeis` tem leitura autenticada ampla. | Insere qualquer papel para qualquer usuário; não liga papel a entidade nem restringe papel de autoatribuição. Risco de elevação a admin ou papel de outra entidade. | Helper de autoatribuição limitada a papéis não administrativos, validando relação docente/matrícula/candidato e entidade; admin precisa de operação separada e policy própria. | JSON success sem dados adicionais. Alvo: `INVOKER authenticated` somente para autoatribuição limitada; operação administrativa separada; sem `anon`/`service_role`. |
| `aca_completar_cadastro_docente(uuid p_token, text p_nome, jsonb p_respostas, uuid p_id_user_expandido)` | `server/api/public/completar-cadastro-docente.post.ts`; também aparece no fluxo de convite | `aca_docente_convite`, `user_expandido`, `aca_resposta_form`, `aca_docente`, `user_entidade_user`, `user_papeis_auth`. Há policy por claims para convite/docente; `aca_resposta_form` tem `ALL` com `USING/WITH CHECK true`; vínculos/papéis são administrativos. | O token é uma capacidade, mas `p_id_user_expandido` pode ser arbitrário; pode criar perfil sem vínculo e gravar respostas/docente em entidade do convite. Retorno expõe IDs. | Helper que consuma o convite uma única vez, confira email e `auth.uid()` quando houver sessão, derive o perfil e limite respostas à entidade do convite; policies de insert/update por convite. | JSON `{success,id_user_expandido,id_docente}` deve virar status/identificador mínimo. Alvo: `authenticated` após signup e validação forte do token; eventual `anon` somente como função de capacidade separada, não na forma atual. |
| `aca_criar_docente_completo(uuid p_id_entidade, text p_nome, text p_email, jsonb p_respostas, uuid p_criado_por default null)` e overload com `integer p_valor_hora_aula` | `server/api/docentes/cadastro-completo.post.ts`; BFF passa entidade do body e `event.context.user` como `p_criado_por` | `user_expandido`, `aca_resposta_form`, `aca_docente`, `user_entidade_user` e, no overload atual, `user_papeis_auth`. `aca_docente`/convite usam claims de papel/entidades; perfil e vínculos têm escrita administrativa; respostas têm escrita ampla. | Admin pode escolher entidade do body e email existente; auditoria aceita parâmetro. Hoje o `DEFINER` mascara falta de cobertura uniforme. | Helper `admin_da_entidade(auth.uid(), p_id_entidade)`, derivação de `criado_por/modificado_por` por sessão, validação de perguntas/entidade e policies `WITH CHECK` nas cinco tabelas. | JSON retorna IDs de perfil/docente; manter apenas o necessário ao BFF. **Candidato à conversão `INVOKER authenticated`**, admin por entidade, depois de helpers/policies e testes; retirar `anon`/`service_role`. |

## Exceções pré-login mínimas

Estas três funções não devem ser convertidas isoladamente para `INVOKER`, pois o fluxo atual ocorre antes da sessão e as policies de `user_expandido` não permitem a leitura/escrita necessária. A exceção proposta é estreita e temporária, com `SECURITY DEFINER`, `search_path` fixo, validação de formato, rate limit e nenhum retorno de identificador ou dado de perfil.

### `auth_verificar_email(text)`

- **Caller:** `server/api/auth/verificar-email.get.ts` e `server/api/public/verificar-inscricoes.get.ts`.
- **Tabelas:** `user_expandido` e `auth.users`; o segundo não deve ser tratado como legível por uma função invoker comum. O segundo caller atualmente usa o ID retornado para consultar inscrições, ampliando o risco de enumeração.
- **Problema:** a implementação retorna existência, nome e `id_user_expandido`, e ainda faz auto-vínculo quando encontra email em `auth.users`. Isso permite enumeração e associação indevida por email.
- **Redesign/retorno:** status genérico e constante; remover nome/IDs e o auto-vínculo. O fluxo de inscrições deve receber uma operação pública própria, com resultado agregado mínimo.
- **Alvo:** `SECURITY DEFINER` controlado, grant apenas a `anon` e `authenticated` se ambos forem comprovadamente necessários, sem `PUBLIC` e sem `service_role`.
- **Testes:** email inexistente/existente; perfil sem conta; conta sem perfil; diferenças de maiúsculas; sessão ausente; tentativa de inferir nome/ID; repetição e rate limit.

### `aca_gerar_codigo_verificacao(uuid, integer)`

- **Callers:** `auth/enviar-codigo.post.ts` (pré-login) e `docentes/gerar-codigo.post.ts` (fluxo administrativo).
- **Tabela:** `user_expandido`, atualizada por UUID arbitrário. RLS permite apenas escrita administrativa; por isso o `DEFINER` foi introduzido.
- **Problema:** retorna o código em JSON e permite pedir código para perfil de terceiro. O endpoint administrativo e o pré-login compartilham a mesma autoridade.
- **Redesign/retorno:** separar geração administrativa de geração pré-login; usar convite/desafio opaco, hash, expiração, limite por email/IP e resposta apenas `{success,status}`. O código deve sair por canal controlado, não pela RPC pública.
- **Alvo:** exceção `SECURITY DEFINER` somente para a operação pré-login baseada em desafio, grant mínimo `anon`/`authenticated` conforme o fluxo real, sem `PUBLIC`/`service_role`; operação administrativa `INVOKER authenticated` com helper de admin.
- **Testes:** desafio válido/expirado/consumido; outro perfil; validade negativa/excessiva; repetição; rate limit; código não aparece na resposta; admin de outra entidade; `anon` sem desafio.

### `aca_verificar_codigo(uuid, text)`

- **Callers:** `auth/criar-conta.post.ts` e `docentes/verificar-codigo.post.ts`.
- **Tabela:** `user_expandido`, com leitura e atualizações de hash, expiração e tentativas.
- **Problema:** UUID e código vêm do body; mensagens revelam se o usuário/código existe e o número de tentativas restantes. O desafio não é explicitamente vinculado à sessão/convite/email.
- **Redesign/retorno:** validar desafio opaco vinculado ao email/convite, consumir de forma atômica, manter tentativas no servidor e retornar apenas sucesso/falha genérico.
- **Alvo:** `SECURITY DEFINER` mínimo para o pré-login, grant somente aos papéis realmente usados (`anon` e, se necessário, `authenticated`), sem `PUBLIC`/`service_role`; variante administrativa, se necessária, separada.
- **Testes:** código correto/incorreto; expirado; cinco tentativas; replay após sucesso; desafio de outro email; sessão ausente; mensagens indistinguíveis; concorrência/consumo único.

## Pacote de testes obrigatório antes de qualquer SQL

Para todas as funções: executar matriz com usuário correto, usuário de outra entidade, usuário autenticado sem papel, `anon`, `service_role`, parâmetros nulos/malformados e retorno sem dados internos. Para as operações autenticadas, confirmar que a identidade efetiva é `auth.uid()` e que entidade, papel, auditoria e IDs do body não conseguem ampliar autoridade.

Para `aca_criar_docente_completo`, acrescentar admin na própria entidade, admin em outra entidade, docente comum e conflito de email. Para onboarding, acrescentar replay, troca de email, troca de entidade, troca de papel, convite de outra pessoa e chamada após vínculo já existente.

## Critério de avanço

Esta proposta não autoriza migration. O próximo lote só poderá ser desenhado após: (1) confirmar as assinaturas/overloads no catálogo read-only; (2) decidir o contrato de pré-login; (3) criar e revisar helpers/policies por operação; (4) atualizar callers para não enviar identidade como autoridade; e (5) aprovar a matriz de testes allow/deny. Até lá, nenhuma RPC acima deve receber `REVOKE/GRANT` ou mudança de `SECURITY` por inferência.

