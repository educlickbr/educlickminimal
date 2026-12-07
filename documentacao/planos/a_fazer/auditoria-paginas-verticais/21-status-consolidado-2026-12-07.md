# Status consolidado da auditoria vertical

**Data:** 2026-12-07  
**Projeto:** EduClick Minimal  
**Fonte de verdade:** este documento resume os relatórios verticais e separa
auditoria técnica, aplicação de migration e validação manual.

## Páginas existentes com auditoria técnica fechada

Estas páginas já passaram pelo ciclo de arquitetura e têm a cadeia registrada
em seus relatórios: página orquestradora, componentes, composables, BFF, RPC,
identidade expandida, RLS/grants e testes disponíveis.

| Rota/fluxo | Estado atual |
|---|---|
| `/oferta` | Fechada tecnicamente; domínio/tenant e smoke público/autenticado validados. |
| `/formularios` | Fechada tecnicamente; migrations e correção de overload aplicadas; teste manual informado como aprovado. |
| `/processos` | Fechada tecnicamente; migration e smokes aprovados; teste manual informado como aprovado. |
| `/matriculas` | Fechada tecnicamente; RPC/RLS, smokes e teste manual aprovados. |
| `/docentes` | Fechada tecnicamente; migration de ACL e smokes aprovados; teste manual informado como aprovado. |
| `/academico_calendario` | Fechada tecnicamente; RPC/RLS, BFFs, componentização e teste manual aprovados. |
| `/calendario-salas` | Fechada tecnicamente; correção da RPC de aulas aplicada; teste manual informado como aprovado. |
| `/atribuicao` | Fechada tecnicamente; RPC/RLS, BFFs, componentização e smokes aprovados. |
| `/programacao_atividades` | Fechada tecnicamente; migrations, BFFs, arquivos e smokes aprovados. |
| `/minhas_atividades` | Fechada tecnicamente; migrations de arquivos/progresso aplicadas e conferidas. |
| `/portal-docente/entregas` | Fechada tecnicamente; BFFs, identidade e migration revisados. |
| `/meus-cursos` | Fechada tecnicamente; migration aplicada e smokes aprovados. |
| `/meus-processos` | Fechada tecnicamente; migration aplicada e smokes aprovados. |
| `/produtos` e `/configuracoes/pagamento` | Fechadas tecnicamente; Produtos/Gateway revisados; teste Stripe assinado continua pendente. |

“Fechada tecnicamente” não significa que todas as jornadas futuras do produto
estejam implementadas. Significa que a página existente foi auditada dentro do
contrato atual.

## Fluxos existentes ainda não totalmente fechados

| Rota/fluxo | O que falta |
|---|---|
| `/auth/login` | validar o onboarding completo, confirmação de email e claims após criação de conta. |
| `/inscricao-edital/:id` | fechar a cadeia de inscrição, upload, `aca_resposta_form`, overloads legadas e callers externos. |
| `/form/:tipo_proc/:tipo_cand/:area_id/:programa_id` | concluir a extração da lógica de checkout/formulário e a revisão de contrato. |
| `/` | auditar landing, sessão, resolução pública de domínio e gate de produto. |

As páginas de autenticação pública (`/auth/cadastro`,
`/auth/recuperar_senha` e `/auth/trocar_senha`) têm implementação e smoke
registrados; a validação real de cada variação de link/callback continua sendo
uma etapa operacional, não uma nova arquitetura.

## Retomada concluída nesta conversa

O lote público foi implementado, revisado e aplicado:

- `/cadastro-docente/:token`;
- `/trabalhe-conosco`;
- `/p/calendario/ciclo/:id`;
- `/p/calendario/docente/:id`.

Migration aplicada e confirmada via MCP:

`20261207120000_auditoria_publico_docente_calendario.sql`

O lote foi consolidado no commit `20a459a`. O teste manual de produção ainda é
o próximo passo para estas rotas.

## Rotas que não são pendências de auditoria

Estas páginas ainda não existem no workspace e serão implementadas futuramente
já sob o contrato novo:

- `/certificados`;
- `/gestao_faltas`;
- `/avaliacoes`;
- `/diario-classe`;
- `/vendas`;
- `/dashboard_vendas`.

Portanto, elas não devem ser marcadas como “auditoria pendente”. São backlog de
produto.

## Critério para mover o plano geral

O plano geral continua em `a_fazer` porque ainda faltam os fluxos existentes
listados acima, especialmente `/` e a inscrição/formulário. O fato de uma
página vertical estar fechada não encerra o plano inteiro.
