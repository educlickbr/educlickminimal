# Plano paralelo — lote acadêmico final

**Plano-mãe:** `03-auditoria-pagina-por-pagina-bff-rpc-rls.md`
**Escopo:** fechamento local das páginas acadêmicas restantes deste bloco
**Estado:** encerrado na execução autônoma; duas páginas revisadas e duas bloqueadas por falta de contrato funcional

## Páginas do lote

| Ordem | Página | Rota | Estado |
|---:|---|---|---|
| 1 | Atribuição | `/atribuicao` | revisão local aprovada; typecheck/diff aprovados; Playwright bloqueado pela infraestrutura; migration e CRUD manual pendentes |
| 2 | Programação de Atividades | `/programacao_atividades` | correções locais concluídas; diff/typecheck aprovados; Playwright bloqueado pela infraestrutura; migration local e validação remota/manual pendentes |
| 3 | Avaliações | `/avaliacoes` | inventário concluído; bloqueada: rota sem página e sem contrato funcional; sem implementação/migration/Playwright |
| 4 | Gestão de Frequência | `/gestao_frequencia` | primeira aba Diário funcional; Justificativas e Atestados em preparação; relatório 16 |

## Objetivo

Fechar cada página localmente contra os gates do plano-mãe, sem aplicar mudanças
remotas e sem fazer commit/push durante a execução. O fechamento deste lote não
encerra o plano-mãe: ele apenas entrega as páginas prontas para a revisão manual
final do usuário e registra pendências que dependam dessa revisão.

## Protocolo de execução

Para cada página, em ordem:

1. inventariar página, componentes, composables, BFFs, RPCs, tabelas, RLS,
   grants, identidade e callers;
2. registrar o inventário no relatório da página;
3. implementar correções locais necessárias;
4. revisar o diff contra os gates do plano-mãe;
5. corrigir qualquer falha encontrada antes de avançar;
6. executar typecheck, build quando necessário e Playwright mockado/real;
7. registrar roteiro manual, riscos e pendências;
8. só então iniciar a página seguinte.

## Restrições

- escopo exclusivo do workspace EduClick;
- nenhuma leitura ou edição de outro projeto;
- nenhuma aplicação remota de SQL/migration;
- nenhuma remoção de RPC, tabela, policy, grant ou rota sem inventário de
  callers e dependências;
- nenhuma alteração de migration histórica;
- nenhuma autorização implícita para commit ou push;
- preservar contratos compartilhados com CRM e financeiro;
- manter `user_expandido` como identidade de negócio;
- manter RPCs autenticadas em `SECURITY INVOKER`, com `search_path` fixo;
- registrar toda exceção pública/`DEFINER` e não introduzir `service_role`.

## Entrega por página

O relatório deve listar:

- arquivos inspecionados e alterados;
- cadeia página → composable → BFF → RPC → tabelas → RLS;
- contratos locais/remotos e callers encontrados;
- migrations locais criadas;
- gates aprovados e testes executados;
- problemas devolvidos ao agente e correções feitas;
- roteiro manual e pendências que ficam para o usuário.

## Encerramento desta execução

O agente e o revisor esgotaram as ações locais seguras deste lote. Atribuição e
Programação de Atividades estão revisadas localmente, com migrations locais e
roteiros pendentes de aplicação/teste. Avaliações e Diário de Classe foram
auditadas e bloqueadas por ausência de página e contrato funcional; os
relatórios registram exatamente as decisões necessárias para destravar.

Por isso, este plano paralelo é movido para `documentacao/planos/realizados/`.
Isso não encerra o plano-mãe, que continua aberto para a revisão manual geral,
para a aplicação controlada das migrations e para as decisões de produto das
duas rotas ainda inexistentes.
