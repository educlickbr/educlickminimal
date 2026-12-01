# Revisão do primeiro lote de auditoria vertical

**Status:** `/oferta` fechada e revisada; migrations do lote publicadas; onboarding do `/auth/login` corrigido localmente
**Data:** 2026-11-30

## Resultado

Os cinco agentes entregaram relatórios verticais completos, sem alterações de
código, banco, migrations, commit ou push. Os relatórios foram revisados contra
os arquivos locais e consultas remotas somente leitura.

O contrato da página fica fechado somente quando as evidências abaixo estiverem
resolvidas ou formalmente aceitas. Componentização não substitui validação de
identidade, BFF, RPC ou RLS.

## Confirmações independentes

- `aca_vincular_auth_user(uuid, uuid)` é `SECURITY DEFINER`, usa
  `search_path = public` e tem execução para `anon`, `authenticated` e
  `service_role` no remoto.
- `aca_atribuir_papel_auth(uuid, uuid)` tem a mesma combinação de segurança e
  grants.
- `app_get_minha_sessao(uuid)` é `SECURITY INVOKER`, mas mantém `search_path`
  não configurado e ACL mais ampla que o caller autenticado.
- `aca_edital_docente_inscricao.criado_por` referencia `user_expandido(id)`.
- O BFF `inscrever-edital.post.ts` envia `user?.id` como `p_criado_por`, ou
  seja, usa o `auth.users.id` nesse campo de negócio.

## Decisão por página

| Página | Resultado | Bloqueio antes de implementar |
|---|---|---|
| `/auth/login` | Correção local aprovada | validar signUp com sessão, confirmação de email e claims pós-criação |
| `/inscricao-edital/:id` | Correção local aprovada | teste integrado, callers externos desconhecidos, upload, `aca_resposta_form` e grants das overloads legadas |
| `/minhas_atividades` | Inventário aprovado | ownership de arquivos, progresso, escopo de matrícula e resposta de feedback |
| `/academico_oferta` | Inventário aprovado | identidade de auditoria, entidade ativa, `search_path`, grants e mutações em etapas |
| `/oferta` | Implementação fechada e migration aplicada | validar domínios reais |

## Correções de classificação

- “P0” nos relatórios significa pré-condição para refatoração segura; não é
  afirmação de exploração confirmada.
- O bloqueio de porta registrado no relatório do LMS é ambiental: o Playwright
  já foi executado com sucesso neste projeto após permitir que o Nuxt escutasse
  uma porta local.
- A divergência de grants de onboarding foi confirmada pelo MCP; não deve ser
  corrigida automaticamente porque o banco é compartilhado com outros sistemas.
- A divergência `criado_por` da inscrição foi confirmada no schema e no BFF;
  qualquer correção precisa preservar a possibilidade de inscrição pública e o
  modelo `user_expandido`.

## Próxima ordem de trabalho

1. Criar uma matriz de identidade comum para `auth.users.id`,
   `user_expandido.id_user`, `user_expandido.id`, entidade e papel.
2. Definir o contrato público/autenticado da inscrição e do onboarding.
3. Validar o onboarding pós-`signUp` em conta controlada; a migration local já
   reconcilia as duas RPCs sem apagar funções e sem prejudicar CRM/financeiro.
4. Definir ownership e ciclo de arquivos para inscrição e LMS.
5. Só então aprovar uma implementação pequena e isolada, preferencialmente:
   - `usePasswordRecovery` em `/auth/login`/recuperação; ou
   - retirada das chamadas diretas de componentes em `OfertaTabComponentes`.
6. Executar Playwright e roteiro manual da página alterada.

## Critério para chamar a página de concluída

- contrato de identidade e auditoria documentado;
- tabela, coluna, caller, RPC, `search_path`, grants e RLS conferidos;
- página orquestra, componentes renderizam e composables concentram a lógica;
- typecheck passa;
- Playwright cobre caminho principal e erro;
- roteiro manual do usuário executado;
- nenhum contrato compartilhado foi alterado sem revisão explícita.

## Atualização da revisão — `/oferta` (2026-12-01)

O fluxo público foi fechado localmente como unidade vertical:

```text
/oferta → componentes oferta/* → useCatalogoPublico
→ /api/public/{programas,areas,ofertas}
→ RPCs de catálogo → tabelas acadêmicas/comerciais → RLS/ACL
```

Também foi revisada a consulta de inscrições próprias:

```text
/oferta → /api/form/inscricoes-lote
→ aca_verificar_inscricoes_lote → user_expandido + inscrições próprias
```

Evidências da revisão:

- entidade do catálogo passa a ser resolvida pelo host; o fallback fica restrito
  ao localhost e a query não pode trocar o tenant de um domínio real;
- header, hero, filtros, estado, card e footer foram extraídos da página;
- sessão aceita a hidratação do Supabase e do store global; o BFF continua
  derivando a identidade no servidor;
- CTAs anônimas preservam o destino em `/auth/login?redirectTo=...`;
- múltiplas ofertas por programa não são reduzidas silenciosamente a uma só;
- a migration local mantém `SECURITY DEFINER` apenas nas leituras públicas de
  catálogo, fixa `search_path`, remove `PUBLIC/service_role` e limita a
  verificação de inscrições a `authenticated` com `SECURITY INVOKER`;
- a revisão remota confirmou assinaturas, corpos, `search_path`, grants e
  policies relevantes por leitura somente;
- `npm run typecheck`: aprovado;
- Suíte oficial Playwright público + autenticado: 7 testes aprovados, sendo 4
  cenários da página e 3 autenticações do setup;
- o teste manual do usuário confirmou a abertura da vitrine.

O código da página está fechado na working tree. Ela não deve ser movida para
`realizados` ainda: a migration `20261201100000_harden_oferta_public_catalog_acl.sql`
continua local e precisa ser aplicada explicitamente, seguida de validação nos
domínios reais `educlick.com.br` e `ensi.educlick.com.br`.
