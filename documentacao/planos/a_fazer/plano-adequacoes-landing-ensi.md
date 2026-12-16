# Plano — Adequações da Landing Page & AVA ENSI

**Origem:** [`_refererencia/ensi/Documento de Martin.docx`](../../../_refererencia/ensi/Documento%20de%20Martin.docx)  
**Documentação da rota:** [`documentacao/paginas/landing_page_ensi.md`](../../paginas/landing_page_ensi.md)  
**Referências canônicas:** [`design_system.md`](../../arquitetura/design_system.md) · [`front_end.md`](../../arquitetura/front_end.md)  
**Status:** Em andamento (Fases 1A, 1B e Dark Mode da Fase 2 concluídos — migrado para `.ed-shell`)

---

## Objetivo

Executar de forma faseada as adequações de conteúdo, contraste, tipografia, identidade visual, mídia e expansão institucional solicitadas pela ENSI para sua landing page pública (`components/landing/ensi/`) e, nos itens transversais (como logo em dark mode), avaliar extensão ao AVA.

---

## Fase 1A — Copy e Ajustes Diretos de Texto/Ícone *(Sem dependência externa)* — Concluída

Escopo que já possui definição fechada no documento de Martin:

- [x] **História & Propósito (`LandingSobre.vue`)**
  - [x] Remover as caixas/pills com as 7 profissões (elas permanecem apenas no texto corrido da história).
  - [x] Substituir `Formação Integrada Multidisciplinar` por `FORMAÇÃO INTERDISCIPLINAR e MULTIPROFISSIONAL`.
  - [x] Pilar 2 — título: substituir `Docentes Universitários` por `Docentes de excelência`.
  - [x] Pilar 2 — descrição: substituir por *"Corpo docente que integra excelência acadêmica, experiência prática e compromisso com a transformação da saúde."*.
  - [x] Ajustar capitalização (*sentence case*) nos títulos dos pilares (*Saúde integrada*, *Docentes de excelência*, *Produção científica*).
- [x] **Diferenciais (`LandingDiferenciais.vue`)**
  - [x] Título da seção: substituir `Por que profissionais escolhem a ENSI?` por `Excelência que transforma trajetórias profissionais.`.
  - [x] Card 1 — título: substituir `Corpo Docente de Elite` por `Corpo docente de excelência`.
  - [x] Card 1 — texto: substituir por *"Desenvolva-se ao lado de profissionais que são referência na assistência, na gestão, na formação e na formulação de políticas de saúde."*.
  - [x] Card 3 — título: substituir `Certificação Válida` por `Certificação ENSI`.
  - [x] Card 3 — texto: substituir por *"Certificados emitidos por uma instituição comprometida com a excelência e a qualificação dos profissionais da saúde."*.
  - [x] Retirar maiúsculas de palavras não iniciais nos demais cards (`Plataforma exclusiva`, `Suporte individualizado`).
- [x] **FAQ (`LandingDuvidas.vue`)**
  - [x] Em *"Quais são as formas de pagamento?"*, incluir **cartão** explicitamente na resposta principal.
- [x] **Contato (`LandingContato.vue`)**
  - [x] `Canais Oficiais de Atendimento`: exibir em caixa alta (`CANAIS OFICIAIS DE ATENDIMENTO`).
  - [x] Trocar o ícone de telefone (`ph:phone-bold`) pelo ícone do WhatsApp (`ph:whatsapp-logo-bold`).

---

## Fase 1B — Migração para Design System Editorial (`.ed-shell`), Contraste, Tipografia e Header — Concluída

Decisão de produto: migrar a landing ENSI para o mesmo padrão editorial (`.ed-shell` em `editorial.css`) da antiga landing EduClick e das telas internas/auth, garantindo continuidade visual com o AVA.

Entregas concluídas:
- [x] Envolver o branch `isEnsi` em `front_end/app/pages/index.vue` com `.ed-shell` e `:data-ed-theme="themeAttr"`.
- [x] Migrar todos os componentes em `front_end/app/components/landing/ensi/` para tokens `--ed-*` (eliminando `text-secondary` amarelo em fundo claro e garantindo contraste WCAG nos modos Claro e Escuro).
- [x] Elevar escala tipográfica mínima (`.ed-label-sm`/`.ed-label-md`, corpo `14px–18px`, `.ed-font-headline`) e geometria nítida `2px`/`4px`.
- [x] Adotar header editorial sticky com links `/ SEÇÃO`, menu mobile drawer, alternador Claro/Escuro e CTA *Área do Aluno* sem quebra de linha.

---

## Fase 2 — Identidade Visual, Dark Mode e Mídia *(Depende de insumos da ENSI)*

Insumos necessários da ENSI:
- Nome ou arquivos (`.woff2` + licença web) da **fonte oficial da identidade de marketing**.
- Arquivo da **logo branca** (versão aberta e fechada) para uso em dark mode.
- **Ícones do site original** (SVG/PNG) para os cards de Accolades.
- **Fotos institucionais** (sala de aula, escada, eventos) com liberação de uso de imagem.

Entregas planejadas:
- [x] Suporte a **logo branca no dark mode** na landing ENSI (`filter: brightness(0) invert(1)` quando `store.isDark === true` no Header e Footer).
  - [ ] Avaliar posteriormente se evoluímos `empresa` / `branding` com `logo_aberto_dark` e `logo_fechado_dark` para todo o AVA (ou se a ENSI envia asset branco dedicado).
- [ ] Carregar e aplicar a fonte oficial da identidade de marketing no escopo da ENSI (incluindo destaque em *CANAIS OFICIAIS DE ATENDIMENTO* e títulos).
- [ ] Substituir os ícones genéricos dos Accolades pelos ícones do site original.
- [ ] Inserir imagens institucionais nas seções acordadas (Hero, Sobre, Cursos/sala de aula).

---

## Fase 3 — Expansão de Conteúdo, GEPENSI e LGPD *(Depende de conteúdo e decisões)*

Insumos necessários da ENSI:
- Texto completo da **História da ENSI**.
- Conteúdo, descrição e links do **GEPENSI**.
- Links externos e mídias para os **Accolades**:
  - *10 anos da ENSI*: link do vídeo *Happy ENSI* no YouTube + fotos da escada.
  - *+1.000 Alunos*: fotos da escada e alunos em destaque (com termo de uso de imagem).
  - *Produções científicas*: links para artigos/papers, participação em congressos e GEPENSI.
  - *+40 Cursos*: fotos de sala de aula.
- Texto jurídico de **Política de Privacidade / Termos de Uso (LGPD)** e validação sobre uso de imagem de alunos.

Entregas planejadas:
- [ ] Tornar os cards de **Accolades** (`LandingHero.vue`) clicáveis (links externos e/ou modal/galeria dedicada).
- [ ] Criar **espaço de destaque para o GEPENSI** na landing (e linkar a partir de Produções Científicas).
- [ ] Criar **página dedicada da História completa** (ou seção/modal expandido, conforme decisão de arquitetura de rotas públicas multi-tenant).
- [ ] Adicionar **Política de Privacidade / Termos de Uso (LGPD)** acessível pelo rodapé da landing e revisar aviso de cookies se houver telemetria.

---

## Decisões em Aberto

1. **Logo dark mode:** restrito à landing ENSI ou estrutural no banco (`empresa.logo_*_dark`) para todo o AVA?
2. **Direção visual:** manter a base atual de `components/landing/ensi/` com ajustes de contraste/tipografia ou aproximar do Design System Editorial usado na nova landing EduClick?
3. **Rotas públicas novas (`/historia`, `/gepensi`, `/privacidade`):** criar páginas dedicadas por tenant ou consolidar via seções/modais na própria landing?
