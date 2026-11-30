# Revisão do microbloco — `nxt_get_user_session_v2`

**Data:** 2026-11-25
**Status:** draft local aguardando revisão. Não aplicado no Supabase.
**Migration:** [`20261125120000_lote1_session_v2_aditivo.sql`](../../../../supabase/migrations/20261125120000_lote1_session_v2_aditivo.sql)

## 1. Escopo executado

Foi criada somente a nova função:

```text
public.nxt_get_user_session_v2(uuid)
```

Também foi alterado exclusivamente o caller de sessão em:

```text
front_end/server/api/me.ts
```

O caller agora usa `nxt_get_user_session_v2` e a RPC `nxt_get_user_session_v1` permanece intacta para consumidores externos.

Não foram alterados:

- `nxt_get_user_session_v1`;
- qualquer outra RPC legada;
- migrations existentes;
- RLS ou policies;
- `user_expandido.id`;
- outras rotas ou arquivos do frontend;
- README;
- banco remoto;
- commit ou push.

## 2. Contrato da v2

### Entrada

```text
p_auth_id uuid
```

### Identidade

A função executa a cadeia:

```text
auth.uid()
  -> public.user_expandido.id_user
  -> public.user_expandido.id
```

As regras de rejeição são:

- `auth.uid()` nulo: retorna `success: false`;
- `p_auth_id` nulo: retorna `success: false`;
- `p_auth_id` diferente de `auth.uid()`: retorna `success: false`;
- nenhum acesso a `auth.users` é feito;
- `user_expandido.id` é apenas resolvido e preservado como identidade de negócio.

### Retorno preservado

Em sucesso:

```json
{
  "success": true,
  "usuario": {
    "id": "user_expandido.id",
    "id_user": "auth.users.id",
    "email": "...",
    "nome_completo": "...",
    "criado_em": "..."
  },
  "entidades": [
    {
      "id": "...",
      "nome_entidade": "...",
      "tipo": "...",
      "url": "...",
      "branding": {
        "logo_aberto": "...",
        "logo_fechado": "...",
        "cor_principal": "...",
        "cor_secundaria": "..."
      },
      "produtos": [
        {
          "id": "...",
          "nome": "...",
          "slug": "...",
          "url_acesso": "...",
          "ativo": true
        }
      ]
    }
  ]
}
```

Em falha de identidade, mantém as mensagens do contrato local:

- `Não autorizado`;
- `Usuário não encontrado`.

## 3. Segurança e grants

A função nova usa:

- `SECURITY INVOKER`;
- `SET search_path = public, pg_temp`;
- tabelas qualificadas: `public.user_expandido`, `public.user_entidade_user`, `public.user_entidades`, `public.entidade_produto` e `public.produto`;
- funções JSON qualificadas em `pg_catalog`;
- nenhuma leitura direta de `auth.users`.

ACL exclusiva da v2:

- `REVOKE ALL` somente para `PUBLIC`, `anon` e `service_role`;
- `GRANT EXECUTE` somente para `authenticated`;
- nenhum grant/revoke na v1 ou em qualquer outra RPC.

## 4. Diff do caller

Alteração única em `front_end/server/api/me.ts`:

```diff
- "nxt_get_user_session_v1",
+ "nxt_get_user_session_v2",
```

O restante do fluxo do BFF permanece igual: os campos `usuario`, `entidades`, `produtos[]`, gate de produto, fallback local e sessão de permissões continuam sendo tratados pelo mesmo código.

Não foi alterado `database.types.ts`, porque a chamada existente usa `client.rpc as any` e o escopo determinou alteração exclusiva do caller em `me.ts`.

## 5. Dependências RLS

A v2 é `INVOKER`; portanto, a leitura depende do papel `authenticated` e das policies vigentes.

- `user_expandido`: precisa permitir a leitura do próprio registro correspondente a `auth.uid()`;
- `user_entidade_user`: precisa permitir os vínculos do `user_expandido.id` corrente;
- `user_entidades`: precisa permitir as entidades retornadas pela policy atual;
- `entidade_produto`: precisa permitir produtos para entidades vinculadas;
- `produto`: precisa permitir leitura para `authenticated`.

Nenhuma policy foi criada ou modificada. Se uma policy negar uma tabela, a v2 não bypassa a RLS; o resultado pode ser perfil ausente, entidades vazias ou `produtos[]` vazio.

## 6. Riscos e pré-condições

1. A existência e o contrato remoto de `nxt_get_user_session_v2(uuid)` não foram confirmados.
2. Antes de qualquer `db push`, uma consulta read-only deve confirmar que a assinatura v2 está ausente ou corresponde exatamente a este draft: nome, argumento `uuid`, retorno `jsonb`, security, corpo/contrato e ACL esperada.
3. Se já existir no banco uma definição externa divergente, não usar `CREATE OR REPLACE` nem aplicar esta migration sem nova revisão.
4. O BFF agora dependerá da v2; se a migration ainda não estiver aplicada no ambiente do BFF, `/api/me` poderá receber erro de RPC inexistente. O rollout deve aplicar a função antes de publicar o caller, ou manter a publicação coordenada.
5. Consumidores externos continuam usando a v1 e não devem ser migrados automaticamente.
6. Não foi realizado smoke test remoto em usuário autenticado, `auth.uid()` nulo, `p_auth_id` de terceiro, entidade sem produtos, entidade com produtos, `anon` ou `service_role`.

## 7. Validações locais

- contrato/corpo da v1 em `20261124100100_lote1_sessao_authenticated.sql` conferido;
- callers locais da v1 conferidos; somente `front_end/server/api/me.ts` foi migrado para a v2;
- assinatura nova preservada como `public.nxt_get_user_session_v2(uuid)`;
- busca estática confirmou que o corpo executável não consulta `auth.users`;
- busca estática confirmou ausência de referência à v1 no SQL novo;
- busca estática confirmou `SECURITY INVOKER`, `search_path = public, pg_temp` e grant somente para `authenticated` na v2;
- `npm run typecheck --prefix front_end`: aprovado (exit code 0);
- `git diff --check`: aprovado;
- nenhum acesso ou escrita remota;
- nenhum commit ou push.

## 8. Próximo passo após revisão

1. Executar `npm run typecheck` em `front_end`.
2. Executar `git diff --check`.
3. Consultar remotamente, somente em leitura, existência, assinatura, `proconfig`, security, ACL e dependências da v2.
4. Testar localmente o contrato JSON e os casos allow/deny da sessão.
5. Coordenar aplicação da função e publicação do caller, sem alterar a v1.
