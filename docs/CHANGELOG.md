# Registro de alterações

## v1.3 — Estilo Cartoon 3D, kit de personagens e pipeline visual (2026-12-01)
- **Estilo Cartoon 3D de animação** no jogo inteiro: sombreado suave, sombras lilás, brilho de borda, sem contorno.
- **Kit de peças** (`scripts/core/body_kit.gd`) e **especificação única** por personagem (`characters.gd`: rosto e proporções).
- Rosto de animação: olhos grandes com dois brilhos, sobrancelhas arqueadas, sorriso, bochechas; cabeça 22% maior.
- Cabelos refeitos (mechas, franja, maria-chiquinhas e espetos com malhas contínuas).
- Pipeline `tools/capturar.sh`: testes + capturas (personagens e corrida) + quadros antes/depois. Ver `docs/PIPELINE_VISUAL.md`.

## v1.2 — Personagens mais humanos (2026-12-01)
- Corpo remodelado em código (técnica procedural): quadril e tronco afunilados, ombros, cotovelos e joelhos arredondados.
- Rosto: olhos (Russ com olhos claros), sobrancelhas, nariz, boca, queixo e orelhas.
- Mãos fechadas na manopla, punhos da jaqueta, tênis com sola e cadarço, mochila arredondada com alças.
- Tronco, braços, coxas e canelas viram malhas contínuas geradas em código (cintura, peito, bíceps, panturrilha), sem emendas.
- Olhos menores com pálpebra, íris, pupila e brilho; bochechas rosadas.
- `tools/capture_riders.gd`: gera capturas dos 4 ciclistas para conferir o visual a cada mudança.

## v1.1 — Melhorias rápidas de visual (2026-12-01)
- Renderizador trocado de Mobile para Forward+ (melhores sombras e efeitos no Mac).
- Brilho (glow), contraste e saturação ajustados em todas as cenas, não só no protótipo v2.
- Oclusão de ambiente (SSAO): cantos e encontros com o chão ganham profundidade.
- Sombras: mapa 4096, filtro suave de alta qualidade, 4 faixas com transição e alcance de 80 m (120 m na qualidade Alta).
- Anti-aliasing: Baixa usa FXAA, Média 4x MSAA, Alta 8x MSAA.

## v1.0 — MVP (2026-11-09)
- Perfil de exportação para macOS (universal: Apple Silicon + Intel, assinatura ad-hoc local).
- Ícone do jogo, versão 1.0, tela de abertura escura; contador de FPS só na versão de desenvolvimento.
- Critérios de aceite documentados em `docs/ACEITE.md`.

## v0.7.1 — Ajustes de atributos pedidos (2026-11-09)
- Russ: pedalada normal a 30 km/h. Lucienne: aceleradores do chão a 50 km/h, esquinas a 25 km/h,
  pula 70% das rampas, erra menos (trocas de faixa a cada 10–16 s) e se cansa menos (−40% de gasto, +30% de recuperação).
- Mint: 3,2 s no chão após queda; mira 70% dos aceleradores.
- Todos os rivais: turbo a partir de 20 m de reta livre; 4 quedas permitidas (depois ficam fora da corrida).

## v0.7 — Personalidades de duelo (2026-11-09)
- Esbarrão leve só empurra; queda só com batida forte, conforme a resistência de cada um
  (Lucienne 28 km/h, Mint 20 — 28 contra o Russ —, Russ 14, jogador 20).
- Lucienne: a mais rápida na reta (43 km/h, turbo econômico), única que contorna poças, dificulta ultrapassagens.
- Mint: a melhor nas curvas, especialista em ultrapassar (troca de lado rápido, acelera para passar),
  desvia de barreiras com mais agilidade; fica 5% mais tempo no chão.
- Russ: aceleração 25% menor, equilibrado (28 km/h na curva, 40 na reta), impulso de rampa 10% maior,
  tenta derrubar todos, fecha ultrapassagens, cai com mais facilidade.
- Poças cobrem parte da rua (sempre há faixa seca). Poça nunca faz a IA frear, só mudar de faixa.
- Quadro de chegada mostra estatísticas do jogador (média, máxima, turbo, aceleradores, rampas, fora do asfalto).
- 126 testes automatizados.

## v0.6.2 — Linha de corrida da IA (2026-11-09)
- Rivais fazem a curva pela linha de corrida no asfalto (aberto → por dentro → aberto), freando bem menos;
  ninguém corta pela calçada (Russ não corta mais).
- Corrigido: rival que saía largo na última esquina passava fora do portal de chegada e não terminava a corrida.
  Portais aceitam a calçada (8 m do centro).
- Rivais podem trocar de faixa sobre poças (com risco de derrapar). Resolução 3D nativa mantida.

## v0.6.1 — Desempenho e rivais mais fortes (2026-11-09)
- Chamadas de desenho por quadro: 1.222 → 623 (elementos da pista e carros em poucas malhas,
  bicicletas fundidas, peças pequenas sem contorno/sombra). Objetivo: voltar aos 60 FPS.
- Rivais mais fortes por igual (curvas mais rápidas, frenagem menos antecipada, reação maior quando ficam para trás);
  ninguém muda de faixa ao acaso perto das esquinas (evita travar na barreira).

## v0.6 — Bairro vivo e equilíbrio (2026-11-09)
- Aceleradores no chão (44 km/h sem gastar energia), rampas com impulso no pouso, obstáculos com passagem lateral.
- Trânsito nos dois sentidos (desvia dos carros estacionados e buzina), pedestres atravessando (alguns distraídos).
- Cão a ¾ da corrida: late, atravessa na frente dos 3 primeiros e persegue o último (susto = pedalada forte grátis).
- Relâmpagos que iluminam céu e cidade, trovões mais frequentes; asfalto mais cinza.
- Som de cada pedalada e corrente mais audível; buzina, latido, impulso.
- IA desvia de obstáculos, carros, pedestres e cão; mira aceleradores e rampas.
- Equilíbrio: mesma base de energia para todos, habilidades diferentes (Mint curvas/aceleradores,
  Lucienne retas a 42 km/h, Russ rampas/encostões), forma variável por corrida e reação de quem fica para trás.
  Em 6 corridas simuladas: Mint 3 vitórias, Russ 2, Lucienne 1 (e 3 segundos lugares).
- Corrigido: queda curta qualquer ativava o impulso de rampa.
- 117 testes automatizados.

## v0.5 — Fase 5: sons, efeitos e menus (2026-11-09)
- 14 sons sintetizados por código (sem recursos externos): pneus, corrente, catraca livre, freio, vento,
  queda, encostão, poça, bipes, largada, checkpoint, fanfarra, derrota e trovões distantes.
- Sons posicionais para cada ciclista (você ouve os rivais se aproximando).
- Efeitos: poeira e folhas nas quedas, respingos nas poças, folhas de outono caindo, tremor de câmera,
  linhas de velocidade no turbo.
- Menu inicial, pausa no Esc (antes saía do jogo) e configurações (qualidade, sombras, tela cheia, volume).
- 105 testes automatizados.

## v0.4.1 — Correções após o teste da Fase 4 (2026-11-09)
- Energia justa e visível: pedalar gasta pouco e não recupera; só o pedal solto recupera.
  Seta "recuperando" no HUD e aviso na primeira vez que a energia fica baixa. Penalidade só abaixo de 25%.
- Rivais soltam o pedal visivelmente para recuperar, ficam "cansados" (pedalada pesada, corpo curvado)
  e mostram o estado sobre o nome.
- Pelotão equilibrado (rivais entre 3:13 e 3:19): Lucienne hesita menos e acelera mais nas retas;
  Mint varia o ritmo entre corridas; corrigidos sprint final e "zona morta" de energia da IA.
- Russ persegue o jogador: espera, fecha, empurra, devolve ultrapassagens e corta esquinas; provocações visíveis.
- Empurrões limitados (antes podiam acumular velocidade extra).
- 89 testes automatizados.

## v0.4 — Fase 4: adversários e regras (2026-11-09)
- Lucienne, Russ e Mint controlados por IA, com a mesma física do jogador e visual provisório próprio
  (cores, cabelo — maria-chiquinhas, espetado, black puff —, bicicleta, altura).
- Personalidades configuráveis em `resources/ai_*.tres`; ultrapassagens; Russ fecha e empurra.
- Contato entre ciclistas (empurrão / queda), grid de largada 2×2, nomes sobre os rivais.
- Classificação ao vivo, rivais no minimapa, quadro final com posições e tempos.
- Recuperação automática da IA (sem bloqueios permanentes); ciclistas que chegam viram "fantasmas".
- Energia recalibrada: pedalada normal sustentável (recupera abaixo de 60%); turbo é o recurso a administrar.
- 84 testes automatizados (corrida completa com 4 ciclistas: Mint 3:20, Russ 3:37, Lucienne 3:38).

## v0.3 — Fase 3: bairro de Red City (2026-11-09)
- Bairro residencial do interior americano: grade de ruas, ~280 casas baixas (varanda, garagem, chaminé,
  janelas acesas), gramados, calçadas, entradas de carro, árvores de outono, arbustos, cercas, caixas de correio,
  picapes estacionadas, postes com fios, 2 praças, cinturão de árvores, caixa d'água e placa de Red City.
- Circuito de 1.470 m com 12 checkpoints + largada/chegada, contagem regressiva, cronômetro, recorde,
  aviso de contramão, seta para o próximo checkpoint e minimapa giratório.
- Barreiras fecham as ruas fora da rota; poças de baixa aderência em pontos do circuito.
- Malhas agrupadas para desempenho (~90 malhas para todo o cenário).
- Pista de testes da física preservada em `scenes/test_track.tscn`.
- 70 testes automatizados (incluindo uma volta completa com piloto automático: 4:03 sem turbo).

## v0.1 — Protótipo Fase 1–2 (2026-11-08)
- Projeto Godot 4 (renderizador Mobile), estrutura de pastas e documentação.
- Controlador da bicicleta com física híbrida: aceleração progressiva, inércia, resistência do ar e de
  rolamento, freio progressivo, rampas, curvas com equilíbrio assistido, inclinação até 30°.
- Aderência por piso (asfalto, grama, asfalto molhado) com derrapagem e queda.
- Energia (resistência física) com consumo, recuperação, cansaço e perda de desempenho.
- Quedas (colisão forte, perda de controle, aterrissagem), recuperação em 2,5 s, 3 corações.
- Modelo provisório do Andrew-Mike na BMX com pedalada animada (IK), rodas, guidão, inclinação e queda.
- Câmera de costas mostrando o ciclista inteiro, suavizada, sem atravessar paredes (SpringArm3D).
- HUD: retrato, corações, energia, velocidade, turbo, piso, mensagens, FPS, ajuda de controles.
- Pista de testes: avenida com prédios e postes, slalom, rampa, zonas de piso, praça, placa e caixa d'água de Red City.
- Shaders: Cel Shading, contorno de quadrinho, céu vermelho tempestuoso com relâmpagos.
- 41 testes automatizados (unidade + integração), todos passando na Godot 4.3 (headless, Linux).

**Não verificado ainda:** desempenho real (FPS) no Mac M4 e sensação de controle — dependem do seu teste.
