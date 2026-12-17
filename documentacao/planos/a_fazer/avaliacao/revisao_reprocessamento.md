# Avaliação — Revisão, reprocessamento e histórico

**Situação:** decisões de produto para detalhamento; nada aqui afirma implementação, publicação de migration ou funcionamento atual. Referência de domínio: [Análise de cenários](analise_cenarios_avaliacao_lms.md). O plano geral contém hipóteses anteriores e continua sob revisão.

## Configuração e histórico

- Antes de iniciar a aplicação aos alunos, a escola pode configurar grupos, pesos e regras. Na primeira versão, após a avaliação entrar em andamento, **não permitir mudança de pesos e regras** daquela aplicação. Definir o evento exato que caracteriza início e como criar uma configuração para futuras aplicações sem modificar a em andamento.
- Isso não impede correções justificadas de nota ou da pontuação de questões descritas abaixo. Não tratar essa exceção como autorização genérica para alterar pesos entre grupos.
- Preservar regras efetivamente usadas, questionário, pontuação, gabarito e respostas originais, versões/revisões, decisões, resultados anteriores e posteriores, fonte, autor, data e motivo. Número de versão sozinho não preserva o histórico. Não excluir nem recriar respostas silenciosamente.
- Definir visibilidade e publicação das revisões; resultados já publicados precisam manter histórico e não ser sobrescritos silenciosamente. Decidir fluxo de aprovação/reabertura para alteração de resultado fechado.

## Revisão individual de nota

- O responsável autorizado pode corrigir uma nota por iniciativa própria; registrar valor anterior, novo, justificativa, autoria, data e repercussões. A nota revisada e seu motivo devem ser disponibilizados ao aluno conforme a política de publicação a definir.
- O aluno pode solicitar revisão e informar o motivo. O responsável pode **não aceitar a solicitação para análise**, justificando; ou aceitá-la e, após análise, **manter** ou **alterar** a nota, explicando a decisão. Os três desfechos são distintos e o aluno deve ver o motivo.
- Definir quem recebe e decide, prazo, quantidade de pedidos, eventual encaminhamento à coordenação após recusa, notificações e publicação. Encaminhamento não foi decidido; não presumir que exista.
- Solicitação, aceite, análise e eventual alteração são eventos rastreáveis; a recusa ou manutenção não implica alteração de nota. Reprocessar dependências quando a nota mudar, preservando o histórico.

## Questão com erro e anulação

Questão mal escrita ou com outro problema pode exigir revisão geral de uma prova já respondida. Antes de aplicar, responsável autorizado informa questão, motivo e medida, simula o impacto nos alunos afetados e registra a decisão. Preservar o texto original, alternativas, gabarito, respostas, pontuações e correções anteriores, além dos novos critérios e resultados. A alteração da questão para usos futuros e a correção da aplicação histórica precisam ser tratadas explicitamente.

As três formas consideradas para o início são:

1. **Redistribuir a pontuação** da questão anulada entre as questões válidas. A escola define como distribuir e o sistema mostra as novas pontuações; soma e limites devem ser validados.
2. **Conceder a pontuação da questão a todos os alunos abrangidos**, conforme o escopo e tratamento de tentativas que forem definidos.
3. **Retirar a questão e recalcular proporcionalmente** a pontuação obtida nas válidas para a escala da prova; definir precisão, arredondamento e tratamento de denominador zero.

Redistribuir pontos proporcionalmente aos pesos originais pode produzir o mesmo resultado numérico do recálculo proporcional; redistribuição igual ou manual pode produzir outro. Definir as modalidades efetivamente suportadas, sem apresentá-las como diferentes quando o cálculo for igual. Não calcular média automática em dissertativas ainda não corrigidas.

**Fora do escopo inicial:** comparar automaticamente a nota original com a recalculada e manter a maior. O histórico da nota anterior continua obrigatório; a decisão de permitir revisão individual permanece distinta dessa política automática.

### Exemplos de aceitação

- Prova de 10 pontos: quatro questões, Q1=2, Q2=2, Q3=2, Q4=4. Aluno acertou Q1 e Q2; errou Q3 e Q4, nota original 4. Anular Q4, concedendo seus 4 pontos a todos: resultado **8**.
- Mesmos dados, retirar Q4 e recalcular proporcionalmente: aluno obteve 4 de 6 pontos válidos; `(4/6) × 10 = 6,666…`, exibido como **6,67** se arredondamento para duas casas ocorrer ao final.
- Mesmos dados, redistribuir igualmente os 4 pontos de Q4 entre Q1, Q2 e Q3: cada uma vale `2 + 4/3`; aluno acertou duas, resultado **6,666…**, ou **6,67** com o mesmo arredondamento. A igualdade com o exemplo proporcional decorre dos pesos iguais, não é uma regra geral.
- Com pontuações válidas Q1=1, Q2=3 e Q3=2, nota da anulada 4, aluno acertou apenas Q1: redistribuição igual gera `1 + 4/3 = 2,333…`; recálculo proporcional gera `(1/6) × 10 = 1,666…`. A escola precisa entender qual método escolheu.
- Testar todos os alunos afetados, situações não entregues, múltiplas tentativas, questões obrigatórias ou dissertativas pendentes, resultado publicado, correção já revisada, aplicação concorrente e reprocessamento idempotente. Definir explicitamente o público atingido e não presumir que todas as tentativas recebam o mesmo tratamento sem política.

## Reprocessamento e dependências

- Ao revisar nota ou questão, recalcular os resultados, condições e publicações dependentes, por matrícula, aplicação e versão afetadas; no caso de questão, abranger os alunos/tentativas compreendidos na decisão. Não recalcular indiscriminadamente todas as avaliações do sistema.
- Ao alterar frequência ou sua fonte no Diário/calendário, invalidar ou reprocessar os resultados e condições dependentes, considerando escopo e atualidade da projeção; regras E/OU e pendências estão na [análise de cenários](analise_cenarios_avaliacao_lms.md).
- Apurar impacto antes de publicar: nota anterior e nova, condições de DP e atividades afetadas, autor, motivo, data e versão. Garantir que o cálculo reflita a versão efetiva e seja reproduzível; definir quando a mudança passa a valer e como tratar recálculo concorrente ou falho.
- Atividade já iniciada ou entregue nunca pode desaparecer nem ser descartada silenciosamente por mudança de elegibilidade. Preservar dados e sinalizar o impacto para responsável autorizado; definir resolução e comunicação ao aluno.
- Validar em banco, RPC/BFF, interface e permissões: professor e aluno corretos, isolamento por entidade e matrícula, proteção de dados, trilha de auditoria, simulação sem escrita oficial, reaplicação idempotente e preservação do histórico.

## Dependências e limites atuais

O LMS local guarda respostas e notas de submissão, mas as migrations históricas indicam substituição de perguntas no salvamento e exclusão em cascata de respostas. Confirmar o estado efetivo e proteger respostas antes de habilitar revisão em avaliações respondidas. Correção por questão, revisão do aluno, simulação global e propagação de notas ainda precisam de diagnóstico e implementação; não são afirmadas como prontas.

O [SQL anterior de avaliação](20261211190000_avaliacao_estrutura_inicial.sql) está fora da esteira como referência e continua superado. Sua versão não constava no histórico remoto consultado em 15/12/2026; não deve ser aplicado sem revisão.
