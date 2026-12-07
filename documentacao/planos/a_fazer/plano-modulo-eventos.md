# Plano — Módulo de Gerenciamento e Operação de Eventos (Show Control)

**Status:** 🔴 A fazer  
**Data:** 2026-12-03  
**Objetivo:** Construir um módulo completo de criação, escaleta, cronometragem ao vivo, exibição multi-tela, teleprompter (TP) com apoio de PDF/IA e controle de áudio para eventos, desenhado em **3 versões incrementais (V1 → V2 → V3)** e já desacoplado do Supabase para acompanhar a migração ao PostgreSQL monolítico.

---

## 1. Diretrizes Arquiteturais e Regras do Projeto

1. **Padrão Nuxt/EduClick:**
   - Página em `front_end/app/pages/eventos/` como orquestradora; lógica e fetch isolados em composables (`front_end/app/composables/eventos/`); componentes puramente visuais seguindo `.agents/skills/padrao-design-ui/SKILL.md`.
   - Toda comunicação com o banco via BFF (`front_end/server/api/eventos/`) → RPCs `SECURITY INVOKER` + RLS multientidade (`requireAuthenticatedEntity` + autoria via `user_expandido.id`).
2. **Desacoplamento da migração:**
   - **Não utilizar** Supabase Realtime, Supabase Storage nem Edge Functions neste módulo.
   - Mídias referenciadas via `global_arquivos` por meio de driver plugável (Cloudflare R2 hoje, ou Blob Storage local da VPS — S3 local / Disco + Nginx com `Range 206` — e opção de vídeo via conta **Bunny.net** acoplada à entidade após a migração monolítica), sem passar arquivos pesados pela RAM do BFF.
3. **Evolução sem retrabalho:**
   - Definir uma interface única de sincronia (`useEventSyncChannel`) que na **V1** usa `BroadcastChannel` (2º monitor local/HDMI) e na **V2** pluga SSE/WebSocket do Nitro + `LISTEN/NOTIFY` do Postgres monolítico.

---

## 2. Modelagem Conceitual de Dados (`evt_*`)

### 2.1 Tabelas Principais (V1)
- **`evt_evento`**: `id`, `id_entidade`, `titulo`, `descricao`, `data_inicio_prevista`, `status` (`rascunho`, `pronto`, `ao_vivo`, `encerrado`), `criado_por`, timestamps.
- **`evt_participante`**: `id`, `id_entidade`, `nome`, `titulo_cargo`, `bio`, `id_arquivo_foto` (FK `global_arquivos`), `id_user_expandido` (opcional), `criado_por`.
- **`evt_asset`**: `id`, `id_entidade`, `id_evento` (ou biblioteca reutilizável da entidade), `id_arquivo` (FK `global_arquivos`), `titulo`, `categoria` (`imagem`, `slide_pdf`, `video`, `audio`, `roteiro_pdf`), `duracao_seg`, `total_paginas`, `metadados` (`jsonb`).
- **`evt_etapa`**: `id`, `id_entidade`, `id_evento`, `ordem`, `titulo`, `tipo` (`entrada_publico`, `abertura`, `apresentacao`, `painel`, `transicao_segue`, `intervalo`, `encerramento`), `duracao_planejada_seg`, `roteiro_tp_html`, `observacoes_tecnicas`.
  - *Nota de domínio:* `transicao_segue` representa trocas de palco, entrada de mediador, setup técnico/buffer entre falas e entra normalmente no cálculo de duração total do evento.
- **`evt_etapa_participante`**: N:N ligando `evt_etapa` ↔ `evt_participante` + `papel` (`mediador`, `palestrante`, `painelista`, `tecnico`) e `ordem` (suporta 1, 2, 3+ participantes na mesma etapa).
- **`evt_etapa_asset`**: N:N ligando `evt_etapa` ↔ `evt_asset` + `papel_uso` (`slide_principal`, `fundo`, `audio`, `tp_fonte`), `pagina_inicial`, `ordem`.

### 2.2 Estado de Execução ao Vivo e Expansões Futuras
- **`evt_execucao_estado`** (V1/V2): `id_evento` (PK), `id_etapa_atual`, `status` (`parado`, `rodando`, `pausado`), `started_at_epoch_ms`, `accumulated_elapsed_ms`, `saldo_tempo_acumulado_ms`, `telas_estado` (`jsonb`: asset/slide/TP exibido por tela), `atualizado_em`.
  - *Regra do cronômetro:* persistir apenas transições de estado (play, pause, avançar etapa); nunca gravar "tick" a cada 1 segundo no banco.
- **Extensão V2 (`evt_tela`):** cadastro de telas nomeadas por evento (`telao_principal`, `monitor_palco`, `lobby`) para roteamento independente em rede.
- **Extensão V3 (`evt_audio_pista` / `evt_audio_cue`):** cues com `in_ms`, `out_ms`, `loop`, `loop_start_ms`, `loop_end_ms`, `volume`, `eq_json` e agrupamento em sub-pistas para disparo simultâneo.

---

## 3. Fases de Entrega

### V1 — MVP Funcional: Escaleta + Operação de Tempo/Slides + TP com PDF/IA (Foco Inicial)

#### 3.1 Infra de Upload e Entrega de Mídia no R2
- [ ] Criar endpoint BFF para geração de **Presigned PUT URL** usando `@aws-sdk/s3-request-presigner` (já presente em `front_end/package.json`), permitindo upload direto do navegador para o R2 sem carregar vídeos/áudios pesados na RAM do servidor (evoluindo o fluxo atual de `front_end/server/api/r2/upload.post.ts`).
- [ ] Atualizar `workers/src/index.ts` para tratar cabeçalho HTTP `Range` (`206 Partial Content`, `Content-Range`, `Accept-Ranges: bytes`), garantindo seek instantâneo em vídeos e áudios maiores.

#### 3.2 Cadastros e Editor de Escaleta (Pré-produção)
- [ ] Criar módulo de abas/páginas em `/eventos`:
  - **Eventos** (lista e criação/edição);
  - **Participantes** (cadastro reutilizável de palestrantes, mediadores e convidados);
  - **Assets / Recursos** (upload direto R2 com preview e detecção de duração/páginas no front antes de salvar metadados).
- [ ] Implementar **Editor de Escaleta** dentro do evento:
  - Criar e reordenar etapas (incluindo `entrada_publico` e `transicao_segue` / buffer de palco);
  - Associar 1..N participantes com papel em cada etapa;
  - Associar múltiplos assets por etapa;
  - **Cálculo automático de cronograma:** soma das durações planejadas + transições, exibindo duração total do evento e horário previsto de início/término de cada etapa.

#### 3.3 Modal / Console de Operação ao Vivo + 2º Monitor (`BroadcastChannel`)
- [ ] Criar tela/modal de **Operação ao Vivo** e rota limpa de exibição **`/eventos/[id]/tela`** (sem menu/chrome para projetar em 2º monitor HDMI em fullscreen).
- [ ] Implementar motor de cronômetro baseado em timestamps (`started_at_epoch_ms` + `accumulated_elapsed_ms`):
  - Contagem regressiva da etapa atual (`entrada_publico`, fala do mediador, painel, etc.);
  - Alerta visual progressivo (normal → atenção nos últimos minutos → estourado em vermelho);
  - Botão **Próxima Etapa** mesmo antes do fim, calculando automaticamente o **saldo de tempo (ganho ou atraso acumulado)** e re-projetando o horário de encerramento do evento.
- [ ] Implementar **disparo simples de mídia** na V1:
  - Envio imediato de **Imagem**, **PDF/Slide** (renderizado no telão com `pdfjs-dist` e troca rápida por página) ou **Vídeo** para a tela via `BroadcastChannel`;
  - Player de áudio simples via `<audio>` (Play/Pause/Stop/Volume por faixa associada à etapa).

#### 3.4 Teleprompter (TP) com Importação de PDF via IA
- [ ] Criar rota BFF `/api/eventos/tp-gerar.post.ts` integrando API de IA (ex.: `@google/genai` com suporte nativo a PDF, respeitando tamanho/páginas):
  - Enviar PDF vinculado (ou texto colado) com escolha de modo: **"Fiel ao documento"** (limpeza de quebras/cabeçalhos/rodapés) ou **"Adaptado para fala ao vivo"**;
  - Retornar texto formatado com marcações visuais (`[PAUSA]`, **ênfases**, tags de participante) + estimativa de tempo de leitura.
- [ ] Integrar editor **Tiptap** (já instalado no projeto) na etapa para revisão manual do texto do TP antes do evento.
- [ ] Implementar **Player de Teleprompter** (na tela de controle e no modo Monitor de Palco):
  - Scroll contínuo usando `requestAnimationFrame` + acumulador float + CSS `transform: translate3d(...)` (evitando engasgos de arredondamento de `scrollTop`);
  - Controles ao vivo: Play/Pause (`Espaço`), velocidade (`↑`/`↓`, slider, referência WPM), direção (subindo ou de cima para baixo), espelhamento (`scaleX`/`scaleY`), tamanho de fonte, largura de leitura e linha guia;
  - Exibição combinada opcional no Monitor de Palco: **TP rodando + barra discreta com o cronômetro regressivo da etapa**.

---

### V2 — Sincronização Multi-Tela em Rede (Pós-Migração Postgres Monolítico)

> Depende da conclusão da migração para Nitro persistente + PostgreSQL monolítico (`plano-migracao-postgres-monolitico.md`).

- [ ] Expandir modelagem para `evt_tela` (múltiplos monitores/telões nomeados por evento: Telão A, Telão B, Monitor Palco, Lobby).
- [ ] Criar canal em tempo real no Nitro via **SSE (`createEventStream`) ou WebSocket (`defineWebSocketHandler`)**, conectado a `LISTEN / NOTIFY` do Postgres para propagar mudanças de `evt_execucao_estado` pela rede local/internet.
- [ ] Implementar seletor na mesa de controle para direcionar assets específicos a monitores específicos (ex.: slide X no monitor 1, foto Y no monitor 2, TP + timer no palco).
- [ ] Implementar botão **"Preparar Evento Offline (Pré-cache)"** no navegador usando `Cache API` / `OPFS` para baixar mídias do R2 antes de abrir as portas, evitando travamentos por oscilação de Wi-Fi.

---

### V3 — Motor de Áudio "Live Play" + Cliente Desktop Tauri

- [ ] **Motor Web Audio API (`useLiveAudioEngine`):**
  - **Cues com pontos precisos:** `AudioBufferSourceNode.start(when, offset, duration)` para disparo instantâneo;
  - **Sub-pistas / Grupos de Cues:** agendamento simultâneo (`audioCtx.currentTime + 0.05`) para disparar 3+ cues em sincronia de sample;
  - **Loop contínuo com pontos de loop:** `loop = true`, `loopStart` e `loopEnd`;
  - **Mixer e EQ leve:** `GainNode` por pista (com rampas de fade-in/out e *ducking*) + cadeia `BiquadFilterNode` (3 bandas: Low/Mid/High) + `DynamicsCompressorNode` no master;
  - **Estratégia híbrida de RAM:** `AudioBuffer` em memória para cues/efeitos curtos e `HTMLMediaElement` conectado via `MediaElementAudioSourceNode` para trilhas longas.
- [ ] **App Desktop Tauri (Link para Desktop via Deep Link `educlick-live://`):**
  - Botão no painel web que abre o cliente Tauri passando o **JWT** da sessão;
  - O app desktop baixa automaticamente todas as mídias do evento no R2 para uma pasta local temporária no computador do operador e reproduz **100% do disco local** (sem streaming durante o show);
  - Suporte opcional a servidor WebSocket na rede local (LAN) dentro do próprio Tauri para alimentar os telões do auditório mesmo sem internet, além de atalhos globais/drivers de áudio dedicados.

---

## 4. Próximos Passos Imediatos (Para Iniciar a V1)

1. Desenhar e validar a migration `evt_*` (tabelas + RPCs `SECURITY INVOKER` + policies RLS multientidade).
2. Ajustar infraestrutura R2 (Presigned PUT URL no BFF + `Range` no Worker).
3. Construir o CRUD de Eventos / Participantes / Assets e o Editor de Escaleta com cálculo de duração total.
4. Entregar o Modal de Operação + Tela `/eventos/[id]/tela` (`BroadcastChannel`) + Teleprompter (PDF → IA → Tiptap → scroll GPU).
