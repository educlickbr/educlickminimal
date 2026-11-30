# Plano — Criar o `architecture:check`

**Status:** 🔴 A fazer

## Objetivo

Criar um guardrail automatizado para o EduClick, inspirado no
`/home/eikmeier/Documents/dev/nuxt/sped/scripts/architecture-check.mjs`, com
modo completo e modo incremental para arquivos alterados.

Comandos previstos:

```bash
npm run architecture:check
npm run architecture:check -- --changed
npm run architecture:check -- --json
npm run architecture:check -- --report-only
```

## Regras mínimas da primeira versão

- [ ] Reprovar `.from(...)` relacional nos BFFs, mantendo apenas exceções
  explicitamente justificadas.
- [ ] Reprovar chamadas RPC diretas no frontend, exceto autenticação do
  Supabase e exceções documentadas.
- [ ] Reprovar imports internos do pacote Supabase; usar `#supabase/server` no
  Nitro.
- [ ] Reprovar `getSession().user` em código server-side.
- [ ] Auditar `SECURITY DEFINER` sem `SET search_path = public, pg_temp`.
- [ ] Sinalizar `GRANT` explícito para `service_role`; o contrato do EduClick
  não considera esse papel como consumidor de RPC.
- [ ] Sinalizar qualquer `GRANT` para `anon` e policies públicas suspeitas em
  migrations; o contrato novo não aprova `anon` como consumidor de RPC.
- [ ] Sinalizar policies duplicadas na mesma migration.
- [ ] Sinalizar novas foreign keys sem índice evidente quando isso for possível
  por análise estática.
- [ ] Permitir diretiva local de exceção somente com justificativa próxima ao
  código e sem transformar a exceção em regra global.

## Implementação

- [ ] Criar `scripts/architecture-check.mjs` na raiz.
- [ ] Adicionar o script ao `package.json`.
- [ ] Definir diretórios ignorados (`node_modules`, `.nuxt`, `.output`, `dist`,
  `.git`) e escopo de arquivos.
- [ ] Implementar saída humana, `--json`, `--report-only` e `--changed`.
- [ ] Fazer o modo completo registrar a dívida existente sem mascará-la.
- [ ] Fazer `--changed` funcionar como gate antes/depois de uma feature.
- [ ] Documentar as regras e o uso em
  `documentacao/arquitetura/front_end.md` e
  `documentacao/arquitetura/banco_de_dados.md`.
- [ ] Rodar o check inicial e separar achados existentes de regressões novas.

## Critério de conclusão

- Os comandos acima executam na raiz sem depender de ferramenta externa além
  de Node/Git já usados pelo projeto.
- O modo `--changed` detecta uma violação inserida em arquivo alterado.
- O modo completo produz um inventário reproduzível da dívida atual.
- O CI ou o fluxo de desenvolvimento consegue usar o check como gate sem
  bloquear exceções históricas não relacionadas à alteração em andamento.

