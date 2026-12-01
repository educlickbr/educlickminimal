# Auditoria de componentização por fluxos

## Objetivo

Agrupar as páginas do front-end por fluxo de negócio para auditar componentização
e desacoplamento em lotes independentes. Esta rodada é somente inventário: não
autoriza refatoração, alteração de endpoint, RPC, RLS, migration ou banco.

## Contrato arquitetural

- Páginas orquestram o fluxo.
- Componentes renderizam e emitem eventos de UI.
- Composables concentram estado, carregamento, validações e regras do fluxo.
- BFFs mediam o acesso do navegador ao domínio.
- RPCs e banco executam persistência e autorização de dados.

## Lotes

| Lote | Fluxo | Relatório | Estado |
|---|---|---|---|
| 1 | Acesso, identidade e onboarding | [`01-acesso-identidade-onboarding.md`](./01-acesso-identidade-onboarding.md) | Inventário revisado; contrato pendente |
| 2 | Inscrição, processos e formulários | [`02-inscricao-processos-formularios.md`](./02-inscricao-processos-formularios.md) | Inventário revisado; contrato pendente |
| 3 | LMS de aluno e docente | [`03-lms-aluno-docente.md`](./03-lms-aluno-docente.md) | Inventário revisado; contrato pendente |
| 4 | Acadêmico, docentes e calendário | [`04-academico-calendario.md`](./04-academico-calendario.md) | Inventário revisado; sublote candidato |
| 5 | Comercial, oferta e pagamentos | [`05-comercial-pagamentos.md`](./05-comercial-pagamentos.md) | Inventário revisado; pagamento pendente |

Revisão consolidada: [`06-revisao-dos-inventarios.md`](./06-revisao-dos-inventarios.md)

Páginas de teste e protótipos ficam fora dos lotes funcionais até serem
classificadas como uso real ou dívida histórica.

## Saída obrigatória de cada lote

1. Rotas e páginas abrangidas.
2. Componentes e composables principais.
3. Chamadas diretas a dados e dependências de BFF/RPC.
4. Estado, validação e regra de negócio acoplados à UI.
5. Duplicações e dependências compartilhadas.
6. Classificação P0/P1/P2.
7. Fronteiras de extração propostas, preservando contratos.
8. Critérios de aceite, riscos e testes necessários.

## Processo de revisão

1. O agente entrega o inventário do lote.
2. O revisor confere escopo, evidências, contratos e ausência de suposições.
3. O agente corrige o relatório até não haver lacunas relevantes.
4. Só depois é aprovado um lote de implementação.
5. Implementações terão escopo de escrita disjunto, revisão e typecheck/testes.

## Não fazer nesta etapa

- Não mover código apenas por tamanho do arquivo.
- Não substituir chamadas por composables sem confirmar o contrato do BFF.
- Não alterar payloads, RPCs, grants, policies ou migrations.
- Não remover páginas, componentes ou composables legados.
