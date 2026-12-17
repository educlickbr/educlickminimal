# Plano — Pacotes de avaliação integrados ao LMS

> **Revisão de domínio em andamento:** este plano registra uma hipótese anterior de média e tabelas e não deve ser usado isoladamente para implementar. Os cenários e decisões mais recentes estão em [Análise de cenários avaliativos](analise_cenarios_avaliacao_lms.md). O [SQL anterior](20261211190000_avaliacao_estrutura_inicial.sql) foi retirado da esteira e mantido como referência; não deve ser aplicado sem revisão. Em 15/12/2026, sua versão não constava no histórico remoto consultado.

> **Decisão de condições:** a análise vinculada registra E/OU aninhados, estados atendido/não atendido/pendente e proposta de projeção de frequência. Dados pendentes só impedem a decisão quando forem necessários para resolver a expressão composta; frequência parcial não equivale automaticamente a insuficiência final.

> **Revisão e reprocessamento:** as decisões sobre congelamento de pesos, revisão de nota, pedidos do aluno e anulação de questão estão em [Revisão e reprocessamento](revisao_reprocessamento.md).

> **Segurança LMS — pré-requisito:** a verificação de 14/12/2026 confirmou acesso direto de uma conta de aluno de teste ao campo do gabarito. A identificação precisa da aplicação e a proteção das submissões também requerem correção. Ver [Segurança e contexto do LMS](seguranca_contexto_lms.md). Nenhuma dessas correções deve ser considerada aplicada até passar nos testes e ser confirmada no banco certo.

> **Direção atual do módulo:** pacote reutilizável; grupos com etapa acadêmica opcional; resultados por componente/ciclo/programa sem média geral obrigatória; soma, média e substituição sobre alvos definidos; E/OU com pendência; dependência condicional, revisão de notas e reprocessamento. Equipes e entrega coletiva exigem evolução do LMS. Os cenários mais recentes prevalecem sobre a hipótese de média única abaixo; o modelo físico ainda precisa ser redesenhado.

> **Pré-requisito de contexto do LMS:** antes de publicar o pacote para o aluno,
> aplicar as decisões de herança módulo → ciclo, conteúdo exclusivo de ciclo,
> navegação sem exposição do módulo administrativo e carregamento consistente
> descritas no [Plano de refatoração do contexto do aluno no LMS](../lms_refatoracao_contexto_ciclo_navegacao.md).
> A avaliação deve se ancorar no ciclo da matrícula e não depender de uma
> ocorrência de calendário para ser localizada.

**Status:** planejamento; nenhuma implementação ou aplicação de migration realizada.

**Objetivo:** permitir que a escola agrupe questionários já existentes, configure pesos e regras avaliativas e obtenha resultados por matrícula no contexto acadêmico correto.

## Decisões e limites do MVP

- O pacote organiza questionários do LMS e usa suas submissões e notas existentes. Criar perguntas, aplicar provas e corrigir continuam nos fluxos do LMS.
- Há grupos de avaliações, peso de cada grupo e peso das avaliações regulares dentro do grupo. Um pacote pode conter um único grupo e uma única avaliação.
- Avaliações regulares, substitutivas, recuperações e compensações usam questionários existentes. Seus efeitos e alvos são configuráveis dentre as operações previstas neste plano.
- Os itens podem ter escopos acadêmicos diferentes, como componente e ciclo, dentro do contexto do pacote. Respeitar a elegibilidade real da matrícula e a organização por programa e semestre; ciclo e semestre não são sinônimos.
- O MVP é numérico. Fichas de avaliação do professor sobre o aluno, conceitos qualitativos, rubricas e regras arbitrárias por linguagem de fórmulas ficam fora do escopo. Trabalhos práticos como filmes são exemplos pedagógicos: o vínculo neste MVP é a questionário; upload/atividade do LMS como instrumento avaliativo requer decisão e ampliação de escopo.
- A regra de cálculo precisa ser rastreável e configurável sem prometer qualquer combinação arbitrária ou pressupor que uma política de aprovação serve para todas as escolas.

## Referências e diagnóstico inicial

- [LMS](../../../paginas/lms.md), [Minhas Atividades](../../../paginas/minhas_atividades.md), [Portal docente](../../../paginas/portal-docente.md) e [LMS fase 2](../lms_fase_2.md).
- [Refatoração do contexto do aluno no LMS](../lms_refatoracao_contexto_ciclo_navegacao.md) — herança do módulo, conteúdo exclusivo do ciclo, visão simplificada do aluno, aulas sem calendário e estados de carregamento.
- Arquitetura: [briefing](../../../arquitetura/briefing_do_sistema.md), [banco](../../../arquitetura/banco_de_dados.md), [permissões](../../../arquitetura/permissoes.md), [servidor](../../../arquitetura/servidor_ssr_bff.md), [frontend](../../../arquitetura/front_end.md), [design](../../../arquitetura/design_system.md) e [desacoplamento](../../../arquitetura/guia_refatoracao_desacoplamento.md).
- Na revisão local, `lms_avaliacao` pertence a um conteúdo; o fluxo de aluno mantém submissão e nota por matrícula, conteúdo e tentativa. A correção docente registra nota por entrega; a correção automática soma os pontos das alternativas corretas. Conferir contratos atuais e estado remoto antes de implementar.
- O currículo operacional atual trabalha com programa e escopos, incluindo componente, ciclo e calendário: conferir a versão vigente em `20261005100000_fix_curriculo_operacional_por_escopo.sql` e posteriores. Identificar o semestre por sua relação acadêmica real, não por suposição de equivalência com ciclo.
- A rotina local `lms_upsert_avaliacao_completa` em `20260819100002_lms_fase23_avaliacao_avancada.sql` remove e recria perguntas. A FK de resposta para pergunta foi criada com `ON DELETE CASCADE`: verificar contratos vigentes e bloqueios antes de implementar; proteger respostas e resultados de questionários já utilizados, por bloqueio ou versionamento apropriado.

## Modelo funcional proposto

```text
Pacote (entidade + programa + semestre e demais vínculos aplicáveis)
├── Grupo Filmes / práticas — peso 2
│   ├── Questionário A — regular — peso 1 — escopo ciclo
│   └── Questionário B — regular — peso 2 — escopo ciclo
├── Grupo Teóricas — peso 1
│   ├── Questionário C — regular — peso 1 — componente X
│   └── Questionário D — regular — peso 1 — componente Y
├── Substitutiva — ligada a uma ou mais regulares elegíveis
├── Recuperação — ligada a um ou mais grupos ou ao resultado do pacote
└── Compensação — ligada a uma avaliação, grupo ou resultado do pacote
```

Os nomes são exemplos de organização. A configuração do grupo não implica que o conteúdo prático do filme esteja armazenado ou seja entregue pelo questionário.

### Pacote e aplicação

- Nome, descrição, entidade, programa, semestre e ciclos aplicáveis; validar relações, permissões e vigência. Um pacote pode ser associado a mais de um ciclo, mas cada aplicação do aluno continua sendo resolvida no ciclo da matrícula. O módulo pode ser a origem de herança do questionário, mas não substitui o ciclo como público da aplicação. Os escopos de cada item precisam ser compatíveis com o pacote e com a matrícula.
- Importar **referência**, não copiar perguntas, respostas ou nota. Definir explicitamente qual aplicação operacional e qual submissão pertencem ao pacote, inclusive ao reutilizar o mesmo questionário em outra oferta ou semestre. Não misturar dados nem gerar submissões duplicadas.
- Identificar cada item, sua função, grupo, peso quando regular, escopo, questionário, aplicação e regra de escolha de tentativa. Diferenciar conteúdo herdado do módulo de conteúdo injetado apenas no ciclo. Não pressupor que o vínculo ao pacote, por si só, publique conteúdo ao aluno.
- Permitir rascunho, validação e publicação/ativação do pacote; impedir referências inválidas, pesos negativos, somas sem denominador e alvos incompatíveis. Preservar histórico quando houver submissões ou resultados; definir bloqueio/versionamento antes de permitir alterações relevantes.

### Pesos e cálculo base

- Em cada grupo, média ponderada das notas aplicáveis das avaliações regulares: `soma(nota normalizada × peso do item) / soma(pesos dos itens aplicáveis)`.
- Resultado base do pacote: `soma(resultado do grupo × peso do grupo) / soma(pesos dos grupos aplicáveis)`.
- Pesos são relativos, sem exigir soma 100. Pesos positivos para itens e grupos participantes; validar grupos vazios e incompatibilidades antes da publicação.
- Definir escala mínima/máxima do pacote, escala de origem por questionário, normalização explícita e validação dos limites; não presumir que toda prova vale 10. Definir precisão e momento do arredondamento na configuração ou como padrão documentado antes da implementação.
- Não tratar sem entrega, em andamento, pendente de correção ou ausência como nota zero automaticamente. Resultado incompleto deve identificar o que falta; eventual parcial precisa deixar claro o denominador usado e não ser apresentado como resultado final. Regras de ausência/zero exigem configuração explícita.
- Quando houver múltiplas tentativas, configurar critério de seleção (por exemplo, última finalizada ou maior nota corrigida); impedir que tentativa sem nota substitua silenciosamente resultado válido. Confirmar políticas disponíveis antes de fechar o contrato.

### Regras especiais

- **Substitutiva:** escolher uma ou mais avaliações regulares elegíveis e definir se a aplicação escolhe uma delas ou se o responsável define o alvo para cada aluno. Uma submissão substitui somente os alvos autorizados pela regra; registrar escolha e condição de elegibilidade, como ausência, sem inferir ausência a partir de nota ausente. Definir desempate e evitar que uma mesma nota substitua várias provas sem configuração expressa.
- **Recuperação:** selecionar um ou mais grupos ou o resultado global e escolher operação: substituir resultado anterior, combinar por média configurada ou manter o maior entre anterior e recuperação. Definir escala, peso da combinação, elegibilidade e tratamento quando não realizada. Para múltiplos grupos, explicitar se a nota atua sobre cada grupo ou sobre o agregado selecionado; não inventar distribuição.
- **Compensação:** escolher alvo (avaliação regular, grupo ou pacote), configurar conversão da nota do questionário em acréscimo, limite máximo do acréscimo e teto do resultado, ambos configuráveis. Ex.: questionário 0–10 com limite de 1 ponto pode converter 5 em +0,5; outra escola pode configurar outro limite. Não acrescentar a nota bruta sem conversão definida.
- Regras especiais não entram como avaliações regulares adicionais por padrão. Para regras sobrepostas ou encadeadas, definir e apresentar ordem de aplicação, prioridade e conflitos; rejeitar ciclos e configurações ambíguas. Proposta de ordem a validar: substituição → médias dos grupos → recuperação no alvo → compensação no alvo → resultado superior; alvos em níveis distintos exigem cálculo ordenado e testes específicos.
- Exibir memória de cálculo por aluno: fonte, tentativa, nota original, normalização, substituição, pesos, operações, limites e resultado. Recalcular quando uma nota for corrigida ou alterada; preservar a versão das regras e registrar autoria/data das alterações e decisões individuais.

### Exemplo de aceite numérico

Na escala 0–10, grupo prático peso 2: notas 6 e 9, pesos 1 e 2 → média 8. Grupo teórico peso 1: notas 8 e 4, pesos iguais → média 6. Resultado base `(8×2 + 6×1)/3 = 7,333…`. Se uma substitutiva válida substituir a nota 4 por 7, a média teórica vira 7,5 e a base vira `7,833…`. Se a compensação do pacote for +0,5, resultado `8,333…`, antes do arredondamento configurado e respeitado o teto. Recuperação só entra se sua regra e seu alvo forem configurados.

## Integração, telas e segurança

- Planejar interface de gestão no contexto acadêmico/LMS: listar pacotes por programa e semestre, criar grupos, importar questionários, editar pesos/escopos, configurar regras e visualizar/validar memória de cálculo. Reusar componentes, composables e contratos compartilhados após auditoria obrigatória.
- Manter aplicação e correção existentes; avaliar se o pacote deve aparecer como conjunto e se a média ficará visível em Minhas Atividades. **Pendente de decisão de produto**; não interpretar este plano como autorização para publicar resultados automaticamente.
- Restringir criação, edição, publicação e consulta por entidade, papel e contexto acadêmico. Aluno acessa somente dados autorizados da própria matrícula; conferir professor responsável versus criador do conteúdo, sem ampliar permissões implicitamente. Revisar também RLS e exposição de gabarito.
- Manter fronteira `frontend → BFF → RPC → banco/RLS`, identidade resolvida no servidor e RPC `SECURITY INVOKER` por padrão; exceções só quando justificadas e protegidas conforme arquitetura. Garantir validação dos alvos também no banco.
- Modelagem lógica sugerida: pacote/versionamento, grupos, itens/referências às aplicações, regras e alvos, escolhas individuais e resultados/memória de cálculo por matrícula. Nomes e estratégia de persistência são propostas, não esquema aprovado; avaliar cálculo sob demanda versus persistência com invalidação confiável.

## Etapas de implementação

1. **Contratos e diagnóstico:** verificar código, migrations e banco efetivo; mapear semestre, matrícula, ciclo, componente e aplicação operacional; auditar autorização, isolamento e dependências; resolver proteção de perguntas e vínculo inequívoco de submissões.
2. **Especificação executável:** fechar decisões pendentes abaixo, operações permitidas, ordem, normalização, tratamento de ausências e tentativas, versão das regras e exemplos numéricos. Definir critérios de publicação e alterações após uso.
3. **Persistência e cálculo:** modelar pacote, grupos, itens, regras, alvos e histórico; criar migrations e RPCs com RLS; validar operações, sem editar migrations concorrentes ou assumir aplicação remota.
4. **Integração LMS:** vincular questionários e aplicações sem duplicar conteúdo; obter notas corretas por matrícula e oferta; preservar fluxo atual do aluno e correção. Tratar criação e edição de questionário já respondido com segurança.
5. **Gestão e resultados:** implementar interface de configuração e conferência de resultados, respeitando design system e contratos de reuso. Visão de aluno conforme decisão de produto.
6. **Validação e documentação:** executar testes abaixo, registrar comportamento e limites nas páginas correspondentes e conferir migrations e permissões. Validar ambiente e porta `3002` ou outra terminada em `2` antes de testes de interface.

## Testes e critérios de aceite

- [ ] Pacote com um grupo e um questionário; grupos múltiplos com pesos relativos e itens de escopos diferentes compatíveis.
- [ ] Exemplo numérico acima reproduzido, incluindo normalização, precisão, arredondamento, limites e mudança de nota.
- [ ] Substitutiva de alvo único e de múltiplos alvos elegíveis, seleção individual, ausência elegível e não elegível; evitar substituição indevida.
- [ ] Recuperação nos modos substituir, combinar e maior nota; um grupo, múltiplos grupos e pacote; resultado pendente e recuperação não realizada.
- [ ] Compensação em avaliação, grupo e pacote, com conversão e tetos distintos; ordem e conflito com recuperação; rejeição de ciclos.
- [ ] Pendente, ausência, zero explícito, múltiplas tentativas, prova não corrigida e resultado parcial/final sem contaminação de denominador.
- [ ] Reuso do mesmo questionário em semestres/programas diferentes sem cruzar resultados; aluno matriculado e não matriculado, escopo incompatível e item duplicado.
- [ ] Proteção de respostas já registradas ao editar questionário ou pacote; recalcular quando houver correção posterior e manter histórico e versão.
- [ ] RLS e BFF: entidade A não vê B; aluno só vê dados próprios autorizados; docente/gestor segundo papel e vínculo; nenhum gabarito exposto indevidamente.
- [ ] Fluxo existente do LMS: autoria, distribuição, publicação, tentativa, entrega e correção continuam funcionais; verificar visualização aprovada para aluno.
- [ ] Testes de banco e regras de cálculo, integração BFF/RPC/RLS, interface relevante e typecheck; relatar limitações de homologação e estado real de aplicação das migrations.

## Decisões pendentes antes da implementação

1. O aluno verá o pacote e a memória de cálculo, apenas o resultado publicado, ou os questionários individuais? Quando ocorre a publicação?
2. Como a substitutiva seleciona o alvo por aluno e como se registra ausência/condição elegível? Quais perfis podem fazer essa escolha?
3. Qual é a semântica desejada para recuperação de vários grupos: um agregado comum ou alteração de cada grupo? Como conflitos e múltiplas regras são ordenados?
4. Quais opções de tentativa, arredondamento, escala, aprovação e resultado parcial serão oferecidas inicialmente? Não confundir aprovação final com nota sem regra explícita.
5. Qual combinação exata de programa, semestre e ciclo determina o público, e como tratar componentes não cursados por determinada matrícula?
6. Como congelar/versionar questionários e regras após uso e o que acontece com resultados já divulgados quando uma correção muda?
7. Os exemplos de filmes exigem atividades/upload como instrumentos no MVP? A definição atual cobre somente questionários.
