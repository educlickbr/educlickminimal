# Análise de cenários — Avaliação, condições e LMS

**Situação:** análise para discussão, não especificação final nem declaração de funcionalidades prontas. Os exemplos usam números e condições ilustrativos, salvo o formato informado pelo usuário. Nenhuma migration é autorizada por este documento.

## 1. Objetivo e linguagem

Definir um núcleo que permita escolas combinarem instrumentos de avaliação existentes, condições por aluno e operações sobre resultados, sem criar um mecanismo exclusivo para cada cliente. Os casos AIC e Psicologia representam cenários relatados, não uma descrição integral validada das regras dessas instituições.

- **Pacote:** configuração de avaliação reaproveitável e aplicada a um ou mais contextos acadêmicos. Sua vinculação concreta a programa/ciclo será especificada após conferência do modelo existente.
- **Grupo avaliativo:** organização com avaliações e, quando necessário, subgrupos. Grupo avaliativo não é equipe de alunos. Cada avaliação pertence a um grupo; se o grupo estiver em uma etapa acadêmica, seus itens seguem o contexto da etapa. Um grupo pode não ter etapa.
- **Etapa acadêmica:** janela opcional do ciclo, já modelada em `aca_ciclo_etapa`. Organiza fechamentos, mas não exige peso próprio ou uma média geral. Um ciclo sem etapas pode ter fechamento diretamente no ciclo.
- **Alvo de resultado:** aquilo cujo resultado é produzido ou modificado: avaliação, grupo, subconjunto de avaliações, componente, ciclo ou programa, sempre associado à matrícula e ao contexto aplicável. Uma etapa pode ter vários resultados por componente.
- **Relação de cálculo:** origem → operação → um ou mais destinos, com critérios de seleção, escala, limites e ordem. A operação pode ser soma, média, média ponderada, substituição ou maior nota; o catálogo inicial será decidido antes de implementar.
- **Condição:** predicado sobre dado disponível para a matrícula e contexto, com resultado verdadeiro, falso ou pendente. Pode controlar visibilidade, liberação, obrigatoriedade ou aplicação de regra; essas quatro decisões são distintas.
- **Equipe:** conjunto de pessoas que realiza uma atividade; não confundir com grupo avaliativo, ciclo, turma ou agrupamento de calendário.

## 2. Contrato conceitual de uma relação

Para cada relação, a escola escolhe: (1) origem e escala; (2) operação; (3) destino individual, conjunto selecionado ou agregado; (4) pesos, limites e arredondamento; (5) condição, quando houver; (6) momento e precedência. A interface deve descrever o efeito em português e permitir simular o cálculo.

Uma mesma origem pode contribuir para vários destinos quando configurado explicitamente. **Replicar** o mesmo acréscimo a cada destino e **repartir** um total entre destinos são operações diferentes. Aplicar pontos à média do grupo também é diferente de modificar cada avaliação antes da média. Não inferir equivalência nem distribuir valores implicitamente.

Dados pendentes, não aplicáveis, ausentes e nota zero são estados diferentes. Quando faltar informação necessária para decidir a expressão composta, a condição fica pendente; uma condição já decisiva pode determinar o resultado mesmo com outro dado pendente, como especificado abaixo. Não liberar DP somente por falta de correção. Regra de ausência deve ter fonte e tratamento próprios. Evitar dependências circulares; definir ordenação, reprocessamento e conservação do histórico quando uma nota, frequência ou configuração mudar.

### Decisão — E, OU e pendências (12/12/2026)

- A escola poderá compor condições com **E**, **OU** e combinações aninhadas E/OU, em blocos com precedência explícita; exemplo: `etapa encerrada E (nota < 6 OU frequência < 75%)`. Visibilidade, liberação, obrigatoriedade e aplicação da regra continuam sendo decisões separadas.
- Cada condição tem três estados: **atendida**, **não atendida** e **pendente**. No **E**, uma não atendida determina não atendida; todas atendidas determinam atendida; nos demais casos permanece pendente. No **OU**, uma atendida determina atendida; todas não atendidas determinam não atendida; nos demais casos permanece pendente. Uma condição externa, como exigir encerramento, ainda precisa ser respeitada.
- Exemplo aprovado: condição `prova < 6 OU frequência < 75%`, sem outra restrição de fechamento; prova ainda não corrigida e frequência insuficiente **já apurada de acordo com a regra escolhida** → condição atendida. Se nenhum ramo for decisivo, não decidir e não avançar no fluxo dependente; informar a pendência e sua origem aos responsáveis autorizados. Resolver o dado pendente ou, com permissão e auditoria, alterar/remover a regra e reavaliar.
- O aviso deve dizer o que falta e onde resolver, por exemplo: “Frequência da etapa ainda não apurada: existem aulas ou lançamentos pendentes”. Não presumir que toda frequência parcial é final nem divulgar dados sensíveis a pessoas não autorizadas. A configuração pode mostrar o conteúdo bloqueado ou ocultá-lo; avaliação da condição é independente dessa escolha visual.
- Em uma etapa ainda aberta, frequência abaixo de 75% **pode melhorar** com presença nas aulas restantes: por exemplo, 6 presenças em 10 aulas realizadas = 60%; mais 10 presenças em 10 aulas → 16/20 = 80%. Portanto, só considerar insuficiência definitiva antes do encerramento se uma projeção fundamentada provar que o mínimo é inalcançável mesmo com presença integral nas aulas restantes e sob as regras de calendário e frequência adotadas. Distinguir frequência parcial, projetada e final; ausência de dados torna a conclusão pendente.
- Aulas futuras, cancelamentos, reposições, ajustes de frequência, faltas justificadas/abonadas e eventual compensação podem mudar a projeção; não assumir que trabalho de compensação altera presença ou faltas sem regra acadêmica própria.

### Proposta — projeção de frequência e ativação

- Investigar uma RPC e, caso necessário por desempenho, uma tabela/projeção persistida de frequência por entidade, matrícula, ciclo, etapa e/ou componente conforme o escopo real do Diário. É uma proposta de arquitetura, **não uma decisão de criar tabela ativadora nem um contrato existente**. Separar a fonte acadêmica de frequência da decisão de elegibilidade para evitar duplicação de verdade.
- Projetar: dados de origem e período, aulas/períodos elegíveis realizados, presença/faltas computáveis, aulas futuras válidas, percentual atual, máximo possível, situação parcial/final/pendente, motivo, data de cálculo e referência à versão dos dados/regras. Definir fórmula, unidade (minutos ou períodos), escopo e tratamento de cancelamentos antes de implementar.
- A projeção deve ser invalidada ou recalculada quando houver lançamento/edição/exclusão no Diário, justificativa/abono, calendário, etapa, matrícula, regra de frequência ou compensação aplicável. Definir atualização transacional ou reconciliação segura, concorrência e atrasos; indicador desatualizado não pode ativar atividade sem verificação de atualidade.
- Uma projeção pode servir várias regras e consumidores; medir custo e validar acesso antes de decidir entre consulta sob demanda, cache ou persistência. A decisão de ativação deve registrar a regra, fontes e instante, ser reavaliável e respeitar RLS, matrícula e entidade; o LMS deve verificar liberação no servidor também no acesso e envio.
- A migration local `20261208240000_diario_aluno_relatorio_rpc.sql` já contém relatório administrativo e percentuais de frequência por matrícula/ciclo; investigar contrato vigente, denominadores, uso e permissões antes de criar outro cálculo. O relatório citado não demonstra, por si só, projeção de aulas futuras ou elegibilidade.

### Exemplos de aceite adicionais

| Expressão | Dados | Resultado esperado |
|---|---|---|
| Nota insuficiente OU frequência insuficiente | Nota pendente; frequência final insuficiente | Atendida |
| Nota insuficiente OU frequência insuficiente | Nota suficiente; frequência pendente | Pendente e aviso |
| Nota insuficiente E frequência insuficiente | Nota suficiente; frequência pendente | Não atendida |
| Nota insuficiente E frequência insuficiente | Nota insuficiente; frequência pendente | Pendente e aviso |
| Etapa encerrada E (nota insuficiente OU frequência insuficiente) | Etapa aberta; frequência insuficiente parcial | Não atendida enquanto o encerramento for requisito |
| Frequência final abaixo de 75% | Etapa aberta; 6 de 10 presenças e 10 aulas futuras | Pendente; 80% ainda é possível |
| Frequência final abaixo de 75% | Calendário e lançamentos definitivos; mesmo com todas as presenças futuras não alcança 75% | Pode ser atendida antecipadamente somente se a regra autorizar projeção conclusiva |

Esses exemplos definem o resultado da expressão, não determinam por si sós se o aluno é reprovado, recebe DP ou vê uma atividade; cada efeito precisa ser configurado.

## 3. Cenários de referência

Valores são dados de exemplo, em escala 0–10, salvo indicação. Não representam políticas obrigatórias de qualquer escola.

### C1 — Curso curto, uma prova, sem etapas

- Oficina de duas semanas; um ciclo sem etapas; grupo regular com uma prova.
- Aluno tira 7,0 de 10. O resultado do ciclo é **7,0**. Se o mínimo configurado for 6,0, aprovado.
- Não há requisito de cadastrar bimestre, grupo complementar ou recuperação. Nota não corrigida mantém fechamento pendente; nota 0 corrigida é zero, não ausência.

### C2 — Média ponderada simples

- Grupo de provas: resultado 8,0, peso 1. Trabalho final: resultado 6,0, peso 2. Ambos em 0–10.
- Resultado do ciclo: `(8 × 1 + 6 × 2) / 3 = 6,666…`, apresentado como **6,67** se arredondamento para duas casas ocorrer ao final.
- Sem etapas. Esse é um exemplo de cálculo configurado, não a regra obrigatória para todos os pacotes.

### C3 — AIC: média e dependência por nota ou frequência

- Curso com um ciclo, sem etapas; grupo de resultados dos componentes peso 1; trabalho final peso 2. Exemplo: 8,0 e 6,0 resultam em **6,67**, como em C2.
- Além da média geral, preservar os resultados por componente. Exemplo ilustrativo: B = 5,0; mínimo por componente = 6,0. A média global 6,67 não apaga a insuficiência de B se a escola configurar ambos os requisitos.
- Grupo condicional de dependência abre se algum componente elegível ficar abaixo de 6,0 **ou** se frequência apurada ficar abaixo do mínimo configurado. Cada item aponta ao respectivo componente ou escopo; um item só é liberado para o aluno que cumprir sua condição individual.
- Compensação de B: exemplo com limite +2,0; professor atribui 1,0. Regra de soma em B produz **6,0**, antes de verificar os demais requisitos. A pontuação e o efeito são configuráveis; a DP poderia em outro cenário substituir a nota.
- Frequência: exemplo hipotético 70% com mínimo 75% aciona a condição de frequência. A atividade não altera faltas nem frequência automaticamente; eventual efeito acadêmico precisa de contrato próprio. Frequência não apurada é pendente, não reprovação. Confirmar se a política da instituição usa frequência por componente ou ciclo e como fecha a apuração.
- Condições, limites, forma de compensação e aprovação são hipóteses a validar com o cliente; não são inferidas como regras históricas completas da AIC.

### C4 — Psicologia: fechamento por componente e integrada

- Uma etapa acadêmica; grupo de provas individuais por componente, cada prova até 8 pontos; grupo de avaliação integrada individual até 1 ponto; grupo de trabalho em equipe até 1 ponto.
- A integrada e o trabalho têm regras explícitas para **replicar** a contribuição a cada um de A, B, C e D. A etapa produz quatro fechamentos por aluno, sem obrigação de produzir média geral do curso.
- Exemplo: provas A=7, B=6, C=8, D=5; integrada=0,75; trabalho compartilhado=0,50. Resultados: A **8,25**; B **7,25**; C **9,25**; D **6,25**. A escala é 0–10 e cada contribuição respeita seu máximo.
- Se o mínimo for 7,0, apenas D fica abaixo. Sub de D vale 0–10 e **substitui todo o fechamento anterior de D**, não apenas a prova de 0–8. Se a sub for 8,0, D final = **8,0**, preservando anterior 6,25 e fonte da mudança; A, B e C permanecem iguais.
- Se D na sub ainda ficar abaixo de 7,0, liberar a dependência apenas de D. A DP pode usar avaliação 0–10 com efeito configurado; vínculo acadêmico da dependência e a política efetiva da instituição permanecem a confirmar.
- Trabalho em equipe: alternativa 1, nota 0,50 comum a todos; alternativa 2, nota individual por integrante, por exemplo Ana 0,50 e Bruno 0,25. Definir se é permitida nota comum com ajustes individuais. Guardar integrantes e origem da nota no momento definido pela política da escola.

### C5 — Complemento para um subconjunto e para a média

- Provas A=6, B=8 e C=7, cada uma 0–10; complemento de origem = 0,5 ponto.
- Regra 1: replicar +0,5 somente em A e C → A=6,5; B=8; C=7,5; média simples **7,333…**.
- Configuração alternativa, independente: aplicar +0,5 apenas à média original `(6+8+7)/3 = 7` → resultado **7,5**, sem alterar notas A/B/C.
- Outro modo seria repartir um total de 0,5 entre A e C; isso exige critério de repartição explícito e não é o mesmo que replicar +0,5 a ambos. Cada cálculo é um cenário separado.

### C6 — Sub de prova e recuperação do grupo

- Duas provas 0–10, pesos iguais: A=4, B=8, média inicial **6**. Sub por ausência comprovada substitui especificamente A por 7 → média **7,5**; não se presume ausência por nota faltante.
- Em uma configuração alternativa, recuperação do grupo com nota 8 substitui o resultado **inteiro** do grupo: resultado **8**, mantendo o histórico anterior. Em outra configuração, pode combinar anterior e recuperação por média ou manter a maior nota. A regra deve indicar qual resultado e momento são usados.
- Casos de sub por ausência e recuperação por nota têm condições distintas, embora usem uma operação de substituição em alvos diferentes.

### C7 — Condição composta, limite e múltiplos grupos

- Etapa com grupos Práticas e Teóricas. O grupo complementar fica visível conforme política escolhida, mas só fica liberado e obrigatório se `(média de Práticas < 6 OU média de Teóricas < 6) E fechamento da etapa concluído`.
- Práticas=5; Teóricas=7: condição verdadeira. Aplicar +1 somente às Práticas → **6**; Teóricas permanece **7**. Se a regra atuar sobre a média agregada, o resultado é diferente e deve ser configurado como outro destino.
- Se Práticas estiver pendente de correção e Teóricas não tornar o OU verdadeiro, a expressão pode continuar pendente; se outro ramo a decidir, aplicar a tabela E/OU acima. Se uma regra posterior depender da nova nota, reavaliar na ordem configurada. Evitar que a própria liberação dependa circularmente do resultado que ela produz.

### C8 — Equipes e notas diferentes

- Duas equipes realizam trabalho enviado por um integrante autorizado. Nota compartilhada da equipe 1 = 8/10; conforme regra, cada integrante recebe essa contribuição em seu próprio fechamento.
- Alternativamente, professor define Ana=9 e Bruno=7. Cada matrícula usa sua nota; não sobrescrever as outras. Alterar membros após entrega não deve modificar retroativamente quem recebeu resultado sem uma operação registrada.
- Modalidade de envio, autoria, anexos, prazo, feedback e permissões de equipe exigem revisão do LMS; agrupamentos do calendário não são presumidos como equivalentes.

## 4. Condicionais no LMS: proposta de fronteira

O usuário pode preparar uma atividade e configurar sua disponibilização condicional. Recomenda-se que a avaliação seja responsável pelo **significado e cálculo** de resultados e condições acadêmicas, enquanto o LMS consome a decisão de elegibilidade para listar, abrir e receber a atividade. A localização exata da configuração da interface e do avaliador de condições fica para a análise de arquitetura; não criar duas fontes independentes de verdade.

- Definir por matrícula e aplicação: **visível**, **liberado**, **obrigatório**, **prazo** e **elegibilidade** são estados separados. Política da escola decide se conteúdo futuro fica oculto ou visível e bloqueado.
- Exemplo DP: grupo visível/liberado se ao menos um resultado estiver abaixo do mínimo; item de B liberado apenas para aluno elegível em B. O usuário informou que, nesse cenário, o aluno sem dependência não vê o grupo.
- Condição acadêmica pendente não libera o item por padrão; apresentar estado apropriado a gestores sem expor nota ou motivo sensível a terceiros. Condições compostas precisam de semântica explícita para dados pendentes.
- A mesma decisão precisa ser aplicada no servidor/banco em listagem, detalhe, início, envio, reenvio, anexos e acesso direto; esconder um card no frontend não é autorização. Ao reavaliar condição depois de iniciado ou entregue, definir política de preservação e decisão auditável, sem descartar trabalho silenciosamente.
- Combinar condição acadêmica com matrícula, entidade, escopo, publicação, disponibilidade temporal, tentativas e permissões; não substituir as verificações existentes. Testar acesso direto não autorizado e isolamento entre matrículas e entidades.
- O LMS atual documenta distribuição, prazos, tentativas e submissões por matrícula. As migrations locais indicam uma rotina de início que escolhe uma associação operacional por conteúdo e entidade; auditar implementação vigente e todas as rotas antes de usar condições. A submissão atual não identifica inequivocamente a aplicação operacional em todos os casos de reuso: resolver antes de inferir origem de nota.
- Não presumir que condição acadêmica genérica, entrega de equipe, publicação controlada de resultados ou nota individual por integrante já existam. Serão avaliadas como evoluções, com contratos e testes próprios.

## 5. Princípios de segurança e histórico

- Resultado, cálculo, condições e contribuições devem ser rastreáveis à matrícula, aplicação, instrumento, tentativa e versão efetiva da regra; registrar origem de decisões individuais e correções.
- O projeto usa `frontend → BFF → RPC → banco/RLS`, RPC `SECURITY INVOKER` por padrão e validação de identidade e entidade no servidor. Políticas de visibilidade de estudante e docente devem ser explicitadas e testadas antes de habilitar acesso.
- Evitar edição destrutiva de questionários depois de respostas: a migration local de criação/edição substitui perguntas e a estrutura histórica usa cascata para respostas; confirmar estado vigente e definir bloqueio ou versionamento antes de aplicar avaliações oficiais.
- A estrutura de avaliação deve permitir recálculo e demonstrar o resultado anterior quando há substituição ou correção. As decisões sobre congelamento, revisão de nota e questão e reprocessamento estão em [Revisão e reprocessamento](revisao_reprocessamento.md); publicação, reabertura e demais detalhes permanecem a decidir. Um número de versão isolado não preserva dados antigos.

## 6. Análise a realizar antes das tabelas

1. Validar os cenários com o usuário e o cliente, especialmente fórmula AIC, frequência, trabalho em equipe e critérios de DP. Selecionar o primeiro conjunto de operações suportadas; não prometer fórmulas arbitrárias.
2. Especificar granularidade de alvo, subgrupos, origem, múltiplos destinos, cálculo por aluno/componente, condições compostas, pendências, precedência, precisão, limites e fechamento. Definir se o mesmo conteúdo pode pertencer a mais de um grupo e como se evita dupla contagem.
3. Investigar grupos/turmas existentes, autoria e permissões de atividades em equipe, vínculo entre matrícula/ciclo/componente e fonte da frequência, inclusive compartilhamento de ciclos entre programas.
4. Auditar listagem e acesso direto do LMS, submissões, prazos, tentativas, permissões, reuso do questionário, versão e proteção de respostas. Planejar compatibilidade com consumidores existentes.
5. Propor nova modelagem de dados e testes com os cenários acima; definir RLS e constraints, políticas de versionamento, publicidade dos resultados e persistência/cache antes de criar migrations.
6. Definir cortes de entrega com o usuário: o alvo é atender aos cenários escolhidos; equipes, integrações e condições complexas exigem capacidades próprias e não estão implementadas.

**SQL anterior:** [20261211190000_avaliacao_estrutura_inicial.sql](20261211190000_avaliacao_estrutura_inicial.sql) reflete proposta superada (etapa com peso e resultado único). Foi retirado da esteira e preservado como referência; não aplicar sem revisão. Sua versão não constava no histórico remoto consultado em 15/12/2026.
