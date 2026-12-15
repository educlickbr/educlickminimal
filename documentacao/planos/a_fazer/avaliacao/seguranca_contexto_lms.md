# LMS — Segurança e contexto para avaliação

**Status em 14/12/2026:** diagnóstico e testes; correções não concluídas nem aplicadas. O objetivo é viabilizar o módulo de avaliação sem perder contratos existentes. A migration `20261211190000_avaliacao_estrutura_inicial.sql` representa proposta superada e não deve ser aplicada sem revisão do estado remoto e da modelagem.

## Decisões de produto

- Professor pode consultar configurações de avaliações da entidade, inclusive de outros autores, para relacioná-las. Edição por autoria é proposta inicial; coordenação, substituição de docente e acesso a respostas individuais precisam de matriz explícita. Não conceder escrita em resultados apenas por permitir leitura da configuração.
- Estudante acessa suas matrículas e conteúdos conforme o contexto e responde suas provas. Não pode modificar configuração, nota, correção, autoria ou resultados administrativos. Gabaritos não são expostos pelo acesso direto antes da política de liberação definida.
- O mesmo questionário aplicado em cursos distintos pode ser respondido separadamente em cada contexto. Preservar separação mesmo quando o mesmo aluno possuir múltiplas matrículas; não presumir que conteúdo sozinho identifica a aplicação.
- Uma policy por operação por tabela é a direção preferencial, com helpers para lógica compartilhada e medição de desempenho. `SELECT`, `INSERT`, `UPDATE` e `DELETE` têm contratos distintos; `UPDATE` precisa proteger linha anterior e nova. RPC não substitui RLS quando o acesso direto é possível.

## Evidências e limitações

- Em 14/12/2026, projeto MCP conferido contra `supabase/.temp/project-ref` do EduClick. Uma primeira consulta REST com token expirado foi descartada como inconclusiva. Em seguida, um teste com login isolado, token não expirado, identidade acadêmica verificada e leitura de controle bem-sucedida obteve uma linha por `select=correta`; confirma exposição para a conta de aluno de teste, sem mostrar os valores. Não demonstra o alcance para todos os alunos ou avaliações.
- No banco consultado, as policies de estudante em `lms_pergunta` e `lms_resposta_possivel` usam papel e vínculo à entidade; não expressam individualmente elegibilidade por matrícula/ciclo. A RPC `lms_get_avaliacao_para_aluno` omite o campo `correta`, mas isso não protege o acesso direto à tabela.
- A RPC de iniciar exige matrícula própria, mas seleciona associação ativa por conteúdo e entidade com `LIMIT 1`, sem identificar a associação da aplicação escolhida. A de finalizar busca prazo por conteúdo, potencialmente abrangendo outras aplicações. A submissão histórica usa conteúdo + matrícula + tentativa e não registra inequivocamente associação operacional. Auditar listagem, detalhe, início, envio, anexo, retomada e progresso antes de modificar contrato.
- As policies de submissão permitem operações na própria matrícula; concessões de tabela a `authenticated` são amplas no banco consultado. Auditar privilégios efetivos por coluna, invariantes e possíveis alterações diretas de nota/status com sessão própria em ambiente seguro. Não inferir capacidade de escrita somente pelo grant: RLS e demais mecanismos também se aplicam.
- As RPCs administrativas e de correção automática usam `correta`. Revogar simplesmente a coluna pode quebrar edição docente, detalhe da entrega e autocorreção; os papéis da aplicação compartilham o papel PostgreSQL `authenticated`. A solução precisa proteger gabarito sem fornecer um oráculo de respostas, preservar edição e correção, e justificar qualquer `SECURITY DEFINER` autenticado e com `search_path` protegido.
- Uma tentativa de teste SQL `SET LOCAL ROLE authenticated` via MCP foi negada pelo banco; não houve alteração. Testes autenticados devem usar uma conta de teste por canal apropriado. Consultas de catálogo e o teste REST não substituem testes de cenários completos.

## Correção a especificar e implementar

1. Identificar a aplicação operacional desde a listagem e carregá-la até detalhe, início, persistência da submissão, envio, prazo, tentativas e consultas. Validar entidade, programa, matrícula e escopo no banco; bloquear ambiguidades sem escolher arbitrariamente. Estudar migração preservando submissões históricas, evitando backfill especulativo e regressões de consumidores.
2. Proteger o gabarito no acesso direto e manter opções de resposta visíveis na prova, gerenciamento docente e cálculo automático. Examinar separação de segredo e limites de privilégios; conferir todas as RPCs consumidoras e testes negativos. Não confiar somente em remoção do campo no JSON ou no desconhecimento do ID.
3. Garantir que o aluno escreva respostas/submissões próprias sem poder definir nota ou campos de correção diretamente, e que dados de outra matrícula/entidade estejam inacessíveis. Preservar correção docente e progresso; testar grants, RLS e RPC em conjunto.
4. Consolidar policies por operação quando viável; preservar o isolamento e os contratos, usar helpers adequados e executar medições com dados e papéis reais. Definir qual contexto de aluno e quais resultados o professor lê; não supor decisão de edição já fechada.
5. Atualizar documentação da página e contratos, rodar testes de banco/RLS e BFF, testes de regressão do LMS e Playwright autenticado. Não aplicar em banco remoto sem checar migrations locais, incluindo as não rastreadas e a migration de avaliação superada.

## Aceitação

- [ ] Conta de aluno não obtém `correta` por acesso direto; consegue ver alternativas sem gabarito e responder prova; docente autorizado continua criando e corrigindo e autoavaliação continua calculando.
- [ ] Aluno não consegue atualizar `nota_total`, comentário de correção, autoria ou situação diretamente e não consegue acessar respostas de outra matrícula.
- [ ] Mesmo questionário em dois programas: o aluno de ambos realiza uma tentativa independente em cada matrícula; prazos, resultados, tentativas e progresso respeitam a aplicação selecionada. Cobrir conteúdo repetido em escopos do mesmo programa, aplicação ambígua e legado.
- [ ] Outro usuário/entidade ou aplicação não atribuída não consegue iniciar, obter detalhe, enviar ou recuperar anexos; aluno elegível continua conseguindo cumprir o fluxo.
- [ ] Nenhuma resposta histórica é removida pela migração; testar reprocessamento e consistência transacional, permissões e regressão dos consumidores identificados.

## Playwright

`@playwright/test` 1.65.1 e Chromium estão instalados. Teste novo `front_end/tests/e2e/lms-gabarito.aluno.smoke.spec.ts` usa login isolado, leitura REST e não grava resposta. Traços, vídeo e screenshots estão desabilitados nesse teste porque ele usa sessão autenticada. O teste valida expiração, identidade e alternativa de controle antes de interpretar uma negativa; credenciais são fornecidas por ambiente e não são impressas. Após descartar sessão expirada, a execução com token novo **falhou no critério de segurança**, ao encontrar uma linha com gabarito visível; esse é o resultado esperado enquanto o problema persistir. Um resultado verde não substitui testes de todos os papéis e contextos.
