# Revisão dos inventários de componentização por fluxo

**Status:** revisão concluída; implementação ainda não autorizada
**Data:** 2026-11-30

## Resultado da revisão

Os cinco relatórios foram entregues, lidos e confrontados com o mapa de páginas
e composables do projeto. Os escopos são independentes o bastante para manter
lotes separados e os relatórios preservam a regra de não alterar código,
endpoints, RPCs, RLS, migrations ou banco nesta fase.

Não foi encontrado erro estrutural que exija refazer um relatório inteiro. Há,
porém, pré-condições que precisam ser respeitadas na próxima etapa.

## Normalizações obrigatórias

### 1. Significado de P0

Nos relatórios, P0 significa “bloqueia uma refatoração segura até o contrato
ser confirmado”. Não significa que uma exploração ou regressão em produção já
foi comprovada. Qualquer afirmação de segurança precisa ser validada no BFF,
RPC, grant e RLS correspondentes antes de virar correção.

### 2. Componentização não corrige autorização por si só

Achados sobre sessão, `user_expandido`, arquivos, progresso, matrícula,
pagamento, Stripe ou callback são pré-condições de contrato. Não podem ser
resolvidos movendo código para um composable ou componente. A autoridade deve
continuar no BFF/RPC/RLS, conforme o caso.

### 3. Identidade do negócio

Nenhum lote pode trocar `user_expandido` por `auth.users.id`. O ponto observado
no onboarding docente, em que `authData.user.id` aparece no campo
`id_user_expandido`, fica bloqueado para reconciliação explícita do contrato.

### 4. Entidade e branding

Não será criado um composable compartilhado que escolha silenciosamente outra
entidade. Primeiro deve ser documentada a precedência entre domínio, sessão,
query e fallback legado, preservando os sistemas que compartilham o banco.

## Decisão por lote

| Lote | Revisão | Pré-condição antes de implementar |
|---|---|---|
| 1 — acesso, identidade e onboarding | Aprovado como inventário | matriz de identidade; separar recuperação de senha do onboarding pré-cadastrado |
| 2 — inscrição, processos e formulários | Aprovado como inventário | confirmar `user_expandido`, ciclo de arquivos e autorização dos BFFs de processos |
| 3 — LMS aluno/docente | Aprovado como inventário | revisar sessão/RLS de matrículas, arquivos e progresso; definir dono do upload |
| 4 — acadêmico, docentes e calendário | Aprovado como inventário | confirmar contratos dos BFFs; candidato inicial: dono de carregamento de docentes e `OfertaTabComponentes` |
| 5 — comercial e pagamentos | Aprovado como inventário | fechar estado persistido do pedido, retorno/webhook e `state` do Stripe Connect |

## Dependências cruzadas

1. `auth_id` versus `user_expandido` aparece no acesso, inscrição, LMS e
   comercial; deve haver uma matriz única, não quatro interpretações.
2. Resolução de entidade aparece no branding, formulários, acadêmico e
   comercial; deve haver uma regra documentada antes de consolidar composables.
3. Upload/arquivos aparece na inscrição e no LMS; o ciclo de assinatura,
   registro, ownership e exclusão precisa ser comum e testado.
4. Achados de BFF/RLS serão encaminhados à auditoria página → BFF → RPC → RLS;
   não serão mascarados como refatoração de UI.
5. O fluxo de pagamento permanece separado da componentização até existir uma
   confirmação persistida e verificável do estado pago.

## Próximo passo autorizado

A próxima rodada deve ser de **matrizes de contrato**, sem implementação:

1. matriz única de identidade (`auth_id`, `user_expandido`, entidade e papel);
2. matriz do ciclo de arquivos (inscrição e LMS);
3. matriz de sessão/ownership dos BFFs apontados como P0;
4. matriz do pedido/pagamento e callback Stripe.

Depois da revisão dessas matrizes, o primeiro lote de implementação pode ser
pequeno e isolado. A recomendação inicial é escolher entre:

- extração controlada de `usePasswordRecovery`, mantendo o contrato já testado;
- correção de ownership do carregamento de `OfertaTabComponentes`/`/docentes`,
  sem alterar endpoints ou payloads.

Nenhum desses caminhos está autorizado automaticamente por este documento.
