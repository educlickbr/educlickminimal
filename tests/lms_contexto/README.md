# Testes isolados de gabarito e contexto

Estes arquivos montam um esquema mínimo com dados fictícios. **Execute apenas em um PostgreSQL vazio e descartável**, nunca no banco do projeto: a fixture cria tabelas, funções e papéis com nomes de produção. O teste não substitui a verificação no Supabase com as policies e contas reais.

Com um PostgreSQL 15 descartável acessível por `psql`, execute os arquivos nesta ordem:

```sh
cat tests/lms_contexto/fixture.sql \
    tests/lms_contexto/fixture_contexto.sql \
    supabase/migrations/20261215190000_lms_gabarito_contexto.sql \
    tests/lms_contexto/validacao_seguranca.sql \
    tests/lms_contexto/validacao_contexto.sql \
    tests/lms_contexto/validacao_docente.sql \
    tests/lms_contexto/validacao_negativa.sql \
    tests/lms_contexto/validacao_legado.sql \
    tests/lms_contexto/validacao_programa.sql | psql "$CONEXAO_POSTGRES_DESCARTAVEL" -v ON_ERROR_STOP=1
```

As validações cobrem alternativas e gabarito, alteração direta de nota, início e entrega, correção automática, edição docente, duas aplicações, resposta inválida, legado sem vínculo e aplicação de outro programa.

Para validar a refatoração do contexto do aluno por ciclo, em outro banco descartável, execute:

```sh
cat tests/lms_contexto/fixture.sql \
    tests/lms_contexto/fixture_contexto.sql \
    tests/lms_contexto/refatoracao_fixture.sql \
    supabase/migrations/20261216150000_lms_aluno_contexto_ciclo.sql \
    tests/lms_contexto/validacao_refatoracao.sql | psql "$CONEXAO_POSTGRES_DESCARTAVEL" -v ON_ERROR_STOP=1
```

Esse cenário não cria `aca_curso_modulo`: verifica a estrutura derivada da matrícula/ciclos, a herança de conteúdo distribuído no módulo e o isolamento de conteúdo injetado em apenas um ciclo.

Para comparar o lote com a RPC individual, inicie outro banco descartável vazio e execute:

```sh
cat tests/lms_contexto/fixture.sql \
    tests/lms_contexto/fixture_contexto.sql \
    supabase/migrations/20261215190000_lms_gabarito_contexto.sql \
    tests/lms_contexto/validacao_lote_setup.sql \
    supabase/migrations/20261216110000_lms_conteudos_aluno_lote.sql \
    tests/lms_contexto/validacao_lote.sql | psql "$CONEXAO_POSTGRES_DESCARTAVEL" -v ON_ERROR_STOP=1
```

Esse teste compara o resultado dos escopos, incluindo distribuição e progresso, e verifica rejeição de entidade, matrícula e chaves inválidas. O papel `service_role` é criado apenas na fixture descartável.
