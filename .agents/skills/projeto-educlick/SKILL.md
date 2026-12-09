---
name: projeto-educlick
description: Ponto de entrada obrigatório para qualquer tarefa no projeto EduClick; decide se o pedido está claro, direciona a leitura da arquitetura aplicável e aplica os guards operacionais do projeto.
---

# Entrada de trabalho do EduClick

Use esta skill no início de toda tarefa deste repositório. Ela é a skill de entrada do projeto. Não crie ou carregue skills paralelas para design, banco, RPC ou BFF: esses assuntos são roteados para a documentação canônica abaixo.

## 1. Primeiro gate: clareza do pedido

Antes de ler código, documentação de domínio ou fazer uma investigação ampla, avalie somente o pedido do usuário:

- Está claro qual resultado ele quer?
- Está claro qual área, fluxo, página, integração ou camada pode ser afetada?
- Está claro se ele quer apenas diagnóstico, uma mudança local ou uma mudança ampla?

Se alguma resposta for “não” e descobrir a resposta exigiria examinar muitos arquivos, pare neste ponto. Não leia a codebase nem a arquitetura para tentar adivinhar a intenção. Faça perguntas curtas e objetivas ao usuário, explicando exatamente qual decisão falta. Depois da resposta, recomece a classificação.

Se o pedido estiver claro, não peça confirmação sobre decisões que esta skill consegue classificar. Faça a classificação internamente, registre mentalmente os eixos afetados e leia apenas as referências correspondentes antes de editar.

## 2. Classifique o impacto e leia as referências

Os eixos podem se acumular. Quando mais de um se aplicar, leia a união das referências.

| O pedido afeta | Leia antes de agir |
| --- | --- |
| Banco, schema, tabela, migration, RPC, RLS ou consulta de dados | `documentacao/arquitetura/banco_de_dados.md` e, quando houver acesso por entidade, papel ou produto, `documentacao/arquitetura/permissoes.md` |
| BFF, `server/api`, SSR, sessão, autenticação, integração HTTP ou fronteira frontend-servidor | `documentacao/arquitetura/servidor_ssr_bff.md`; acrescente `permissoes.md` se houver autorização ou tenant |
| Página, componente, layout, fluxo visual, responsividade ou design | `documentacao/arquitetura/design_system.md` e `documentacao/arquitetura/front_end.md`, além do arquivo correspondente em `documentacao/paginas/` quando a rota tiver documentação própria |
| Refatoração, desacoplamento, composição de componentes ou reorganização de fluxo | `documentacao/arquitetura/guia_refatoracao_desacoplamento.md` e `documentacao/arquitetura/front_end.md` |
| LMS, portal do aluno, portal docente ou outro domínio de página | `documentacao/paginas/lms.md` quando o domínio for LMS, mais os documentos das páginas/rotas específicas e as referências técnicas de frontend/BFF/banco que também forem afetadas |
| Regras de produto, conceitos, entidades, programas, ciclos ou mudança transversal | `documentacao/arquitetura/briefing_do_sistema.md` e as referências técnicas dos eixos afetados |
| Alteração da própria documentação de arquitetura ou de um plano | Leia o documento alvo e todas as referências canônicas que ele linka; se a alteração mudar um contrato transversal, aplique a regra de impacto amplo |
| Nova vertical, integração entre três ou mais camadas, mudança transversal, ou pedido explicitamente amplo | Leia todos os arquivos `*.md` diretamente dentro de `documentacao/arquitetura/` antes de agir |

Não leia toda a arquitetura por hábito em uma tarefa claramente local. Leia tudo quando o impacto for amplo ou não puder ser delimitado sem cruzar várias camadas.

Se o pedido mencionar uma rota, fluxo ou plano específico, procure a documentação própria depois de identificar o eixo; não substitua a arquitetura por uma referência de plano.

Documentos de domínio e de tela pertencem a `documentacao/paginas/`. Eles descrevem um fluxo ou produto específico e não devem ser tratados como arquitetura transversal. A arquitetura fica reservada aos contratos amplos do sistema; a documentação de páginas centraliza o domínio e aponta para as páginas que o compõem.

## 3. Auditoria de reaproveitamento

Antes de criar um componente, helper, validação ou lógica dentro de uma página, procure se o projeto já tem um contrato compartilhado para aquilo. Essa checagem é obrigatória mesmo em ajustes pequenos e deve começar pelas áreas canônicas, usando busca semântica pelo comportamento:

- componentes compartilhados em `front_end/app/components/global/`;
- utilitários em `front_end/app/utils/`;
- composables em `front_end/app/composables/`;
- implementações equivalentes na própria página e nas páginas do mesmo domínio.

Exemplos conhecidos do projeto: dropdowns devem ser comparados com `EdDropdown.vue` e `BaseSelect.vue`; operações de data, hora e fuso devem ser comparadas com `front_end/app/utils/date.ts` antes de escrever `new Date()`, `toLocaleDateString()` ou conversões locais. Esses exemplos não substituem a busca pelo nome e pelo comportamento real do pedido.

Se existir um componente ou utilitário compatível, use-o. Não replique a lógica dentro do componente da página só porque a implementação local parece mais rápida. Se o contrato compartilhado estiver incompleto, avalie primeiro se a correção deve ser feita nele para beneficiar todos os consumidores.

Se não existir uma abstração compartilhada e o comportamento puder reaparecer, crie-a no diretório canônico (`components/global`, `utils` ou `composables`) e faça a página usá-la. Não esconda uma nova abstração dentro de uma página se ela representa um padrão do produto.

Se a busca revelar várias implementações divergentes, registre a dívida de padronização. Para a tarefa atual, não migre páginas não relacionadas silenciosamente: use o contrato existente quando houver um, entregue o escopo pedido e proponha uma refatoração separada. Uma migração de vários consumidores é implementação ampla e segue a confirmação final desta skill; depois de aprovada, pode ser dividida entre agentes quando isso for autorizado e tornar o trabalho mais seguro.

Se descobrir a implementação equivalente exigiria ler muitas páginas ou uma varredura extensa, não adivinhe. Pergunte ao usuário qual rota, componente ou exemplo deve ser tratado como referência antes de continuar. A busca rápida nos diretórios compartilhados e por símbolos do comportamento continua sendo obrigatória.

## 4. Guards obrigatórios

Estes guards valem para qualquer tarefa que possa tocar a respectiva área.

### Banco, RPC e migrations

- O fluxo autenticado segue `frontend → BFF → RPC → banco/RLS`. O frontend não chama RPC diretamente e o BFF não faz leitura ou escrita relacional direta com `.from(...)`, salvo exceção documentada para fluxo deslogado.
- RPC nova ou alterada usa `SECURITY INVOKER` por padrão. `SECURITY DEFINER` é exceção restrita, precisa de justificativa no comentário da migration e deve proteger o `search_path`, conforme a arquitetura.
- Antes de criar uma migration, examine `supabase/migrations/`, inclusive arquivos não rastreados e mudanças pendentes em `git status`, para verificar colisão de timestamp/nome ou outra migration da mesma frente aguardando envio. Não crie uma migration com nome já existente nem empilhe outra para contornar uma migration pendente sem entender o estado dela.
- Ao alterar permissões, confira RLS, claims, entidade e papel em `permissoes.md`; não trate middleware, store ou flag local como autorização real.

### Servidor e integrações

- BFFs validam a identidade no servidor e permanecem finos: validam entrada, chamam a RPC e normalizam a resposta. Lógica de negócio complexa fica na RPC.
- Qualquer integração que atravesse frontend, servidor e persistência deve ser classificada nos três eixos correspondentes e deve respeitar a fronteira BFF → RPC → banco.

### Servidor local, Playwright e portas

- Se for necessário subir o projeto para teste ou Playwright, a porta padrão é `3002`.
- Se `3002` já estiver em uso ou for necessário um segundo servidor, use somente portas terminadas em `2`, em sequência: `3012`, `3022`, `3032`, `3042` e assim por diante.
- Nunca escolha uma porta terminada em outro algarismo para este projeto. Registre a porta usada nos comandos e no resultado dos testes.
- Antes de iniciar outro servidor, verifique se há um processo existente na porta e preserve servidores de outras tarefas.

### Validação

Leia os guards antes de editar, aplique os checks adequados ao eixo alterado e não trate apenas typecheck como prova de uma alteração de banco, autorização ou integração. Para Playwright, confirme também que o servidor foi iniciado na porta permitida.

## 5. Tamanho da mudança e confirmação final

Depois da classificação e da leitura das referências, decida o tamanho da mudança:

- Ajuste pequeno e localizado: se a intenção estiver clara, avance diretamente. Exemplos: correção de copy, ajuste visual isolado, bug restrito a um componente ou correção documental sem mudança de contrato.
- Implementação ampla ou feature nova: mesmo com o pedido e a documentação claros, não edite ainda. Prepare uma confirmação curta com suas próprias palavras: o que será construído, quais camadas e documentos serão afetados e como será validado. Peça ao usuário para confirmar esse entendimento e aguarde a resposta.

Considere ampla uma nova página ou domínio, um fluxo ponta a ponta, uma integração nova, uma mudança que atravesse frontend + BFF + banco, uma alteração transversal de arquitetura ou qualquer trabalho cujo resultado envolva várias partes coordenadas. A confirmação é para alinhar o escopo; não a substitua por perguntas que a documentação já responde.

## 6. Ordem de trabalho

1. Avalie a clareza do pedido. Se estiver ambíguo e exigiria investigação, pergunte e pare.
2. Classifique os eixos afetados sem pedir ao usuário as perguntas que a própria tarefa já responde.
3. Leia as referências canônicas correspondentes, incluindo documentação de rota quando aplicável.
4. Faça a auditoria de reaproveitamento nos diretórios compartilhados e nas implementações equivalentes.
5. Faça uma checagem de guards antes de editar; para migrations, faça também a checagem de colisão local.
6. Classifique a mudança como ajuste pequeno ou implementação ampla/feature nova.
7. Para implementação ampla/feature nova, peça a confirmação de entendimento e aguarde; para ajuste pequeno, avance.
8. Implemente, valide e relate quais referências, componentes/utilitários reaproveitados e guards foram relevantes.

O diretório `documentacao/arquitetura/` é a fonte canônica. Esta skill direciona a leitura; ela não duplica a arquitetura nem substitui suas regras detalhadas.
