# Lote público — cadastro docente, trabalhe conosco e calendários

## Escopo

Este lote fecha as três próximas frentes da auditoria vertical:

- `/cadastro-docente/:token`;
- `/trabalhe-conosco`;
- fluxo compartilhado de `/p/calendario/ciclo/:id` e `/p/calendario/docente/:id`.

As duas rotas de calendário são tratadas como uma única unidade porque tinham a
mesma implementação de carregamento e usam o mesmo contrato público.

## Resultado da revisão local

| Camada | Resultado |
|---|---|
| Páginas | As páginas ficaram orquestradoras; carregamento, validação, signup, upload e transformação de resposta foram movidos para composables. |
| Composables | `useDocenteOnboarding`, `useTrabalheConosco` e `usePublicCalendar` concentram a lógica dos fluxos. |
| BFF | O cadastro docente exige sessão; inscrições próprias não aceitam mais email arbitrário; currículo e editais resolvem entidade pelo domínio em produção; calendários validam UUID e não devolvem erro interno cru. |
| Identidade | O onboarding deriva a identidade de `auth.uid()` no servidor/RPC e valida o email do convite; o navegador não escolhe o usuário expandido. |
| Multi-entidade | `id_entidade` não vem mais do corpo do currículo/editais em produção; em localhost o resolver existente continua permitindo o override explícito para testes. |
| PII pública | O calendário público do docente deixou de retornar e-mail. O nome e a agenda continuam no contrato público existente. |
| SQL direto no BFF | Removida a leitura direta de `aca_edital_docente_inscricao`; a consulta própria passa por `aca_get_minhas_inscricoes_publicas()`. |
| Currículo | O upload público valida extensão/tamanho no servidor, registra o arquivo no tenant por `aca_registrar_arquivo_publico()` e só aceita associá-lo à proposta quando o arquivo pertence à mesma entidade. |

## Migration local

`supabase/migrations/20261207120000_auditoria_publico_docente_calendario.sql`

Ela preserva as assinaturas existentes e:

1. endurece `aca_completar_cadastro_docente` como exceção `SECURITY DEFINER`
   autenticada por convite, com `search_path` fixo e sem `anon`/`service_role`;
2. valida entidade, edital vigente e campos mínimos em
   `aca_inserir_proposta_publica`, mantendo a exceção pública necessária ao
   formulário de currículo;
3. cria `aca_registrar_arquivo_publico()` e `aca_get_minhas_inscricoes_publicas()` para registrar currículo no tenant e retornar somente as
   inscrições do usuário autenticado;
4. remove o email do retorno de `aca_get_calendario_docente_publico`;
5. remove `service_role` das RPCs públicas deste lote sem remover tabelas, rotas
   ou funções compartilhadas.

## Status e próximos testes

- [x] Inventário local e remoto realizado.
- [x] Implementação local e refatoração para composables realizada.
- [x] `git diff --check` sem erros.
- [x] `npm --prefix front_end run typecheck` finalizar sem erros.
- [x] Revisar a migration contra o contrato remoto antes de aplicar.
- [x] Usuário aplicar a migration no Supabase; versão `20261207120000` confirmada via MCP em 2026-12-07.
- [x] Commit local `20a459a` criado.
- [ ] Smoke HTTP autenticado do cadastro docente e da consulta de inscrições.
- [ ] Smoke público de editais, envio de currículo com/sem arquivo e calendários.
- [ ] Teste manual nos domínios reais e confirmação de que o edital pertence ao
      tenant resolvido pelo host.

O banco remoto já contém a migration deste lote. Ainda não houve push do commit
para o repositório remoto nem homologação manual completa das quatro rotas.
