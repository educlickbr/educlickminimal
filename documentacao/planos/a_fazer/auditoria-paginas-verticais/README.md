# Auditoria vertical por página

## Objetivo

Fechar cada página como uma unidade verificável, percorrendo o contrato inteiro:

```text
página → componentes → composables → BFF → RPC → tabelas → RLS → testes
```

Cada página só será considerada concluída quando o código, o contrato remoto, a
componentização e o comportamento no navegador tiverem evidência registrada.

## Processo

1. Agente faz inventário local e remoto somente leitura.
2. Agente registra tabelas, momentos de leitura/escrita, identidade expandida,
   BFFs, RPCs, `search_path`, segurança, grants e RLS/helpers.
3. Revisor confere as evidências e corrige lacunas.
4. Só então o agente recebe autorização para implementar a fatia aprovada.
5. Revisor confere o diff e os contratos.
6. Playwright executa o teste de navegador; MCP valida o que precisa ser
   confirmado no banco.
7. A página é liberada para teste do usuário.

## Lições operacionais para as próximas páginas

- Um erro de teste e um erro da aplicação devem ser classificados separadamente:
  registrar rota, status, stack trace e screenshot antes de concluir.
- Um erro de infraestrutura também fica separado: `ECONNREFUSED` em
  `127.0.0.1:54322` significa que o stack local do Supabase/Docker não está
  iniciado; não é evidência de SQL inválido.
- A rodada de validação oficial deve incluir o setup de autenticação e os testes
  público/autenticado; `--no-deps` serve apenas para iteração rápida depois que
  os estados de autenticação já foram gerados.
- Falhas introduzidas durante a própria refatoração (por exemplo, import ausente
  em SSR) são erros reais do código, mesmo que tenham aparecido primeiro no
  Playwright. Corrigir, rodar typecheck e repetir a suíte completa.
- Testes com BFF mockado comprovam o contrato da tela; o relatório deve deixar
  explícito o que ainda depende de validação HTTP real nos domínios e no banco.
- Toda página só avança quando o resultado final está reproduzível sem código
  diagnóstico temporário e sem depender de um artefato de uma execução anterior.

## Regras

- `user_expandido` é a identidade de negócio; não substituir por `auth.users.id`.
- Nenhuma alteração remota no banco.
- Nenhuma remoção de RPC, tabela, policy, grant ou rota.
- Migrations, se necessárias, ficam locais e separadas por domínio.
- Agentes não editam dependências compartilhadas sem escopo explícito.
- P0 indica pré-condição de contrato, não vulnerabilidade confirmada.

## Primeiro lote

| Página | Fluxo | Relatório | Estado |
|---|---|---|---|
| `/auth/login` | acesso/identidade | [`01-auth-login.md`](./01-auth-login.md) | onboarding corrigido localmente; validação pós-signUp pendente |
| `/inscricao-edital/:id` | inscrição pública | [`02-inscricao-edital.md`](./02-inscricao-edital.md) | identidade corrigida localmente; teste integrado e callers externos pendentes |
| `/minhas_atividades` | LMS aluno | [`03-minhas-atividades.md`](./03-minhas-atividades.md) | inventário revisado; ownership pendente |
| `/academico_oferta` | acadêmico | [`04-academico-oferta.md`](./04-academico-oferta.md) | inventário revisado; entidade/identidade pendente |
| `/oferta` | catálogo/comercial | [`05-oferta.md`](./05-oferta.md) | implementação fechada; migrations aplicadas; validação real de domínios pendente |
| `/formularios` | configuração de formulários | [`07-formularios.md`](./07-formularios.md) | implementação local aplicada; migration não aplicada; teste funcional pendente |
| `/processos` | inscrições e avaliação acadêmica | [`08-processos.md`](./08-processos.md) | inventário inicial; contexto, BFF/RPC e componentização pendentes |

Revisão consolidada: [`06-revisao-primeiro-lote.md`](./06-revisao-primeiro-lote.md)

## Critérios de fechamento

- Todas as tabelas e colunas relevantes têm origem e uso documentados.
- Auditoria de identidade confirma `user_expandido`, auditoria e ownership.
- BFFs e RPCs têm assinatura, caller, segurança, `search_path` e grants
  conferidos.
- Policies/helpers cobrem os caminhos allow/deny relevantes.
- Página orquestra; componentes renderizam; composables concentram lógica.
- `npm run typecheck` passa.
- Playwright cobre o caminho principal e pelo menos um caminho de erro.
- O usuário recebe um roteiro curto para testar a página.
