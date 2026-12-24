# Relatório do piloto visual v2

Data 24/12/2026. Base `fa216a3853f476627a5bc2aa6a4f02eee9222522`; branch local `demo/visual-v2-pilot`. Godot Linux 4.8 estável, execução sem display gráfico. Nenhum push, serviço pago ou ativo externo novo.

| Requisito | Resultado | Evidência |
|---|---|---|
| Importação Godot | PASS | `godot --headless --editor --import --quit`, sem erros de importação |
| Sprint de 160 m | PASS | teste integrado: 25,15 s simulados, 1 chegada, 0 falhas, exit 0 |
| Contagem/progresso/final/reinício | PASS | teste `scripts/demo/test_sprint.gd`: HUD, posição, velocidade, câmera e controles restaurados |
| Dois modos do RiderVisual | PASS | teste pontual do agente: 240 poses por modo, posição dos tênis, queda/reinício e materiais PBR; visual normal preservado por flag opt-in |
| Regressão do MVP original | PASS | 135 OK / 0 falhas, exit 0 após mudanças; baseline antes de mudanças 134 OK / 1 falha de equilíbrio aleatório dos rivais (35,9 s) |
| Render gráfico dos shaders | NÃO VERIFICADO | ambiente sem display/GPU gráfica; Xorg dummy falhou ao iniciar |
| Identidade visual do Andrew-Mike | PARCIAL | silhueta, vestimenta e cores procedurais, rosto simplificado, sem revisão de render |
| Qualidade Linea GT | NÃO VERIFICADO | intenção de arte; depende do teste visual humano, não se afirma equivalência |
| FPS/1080p no Mac M4 | NÃO VERIFICADO | números de execução headless não são FPS gráfico; teste no Mac necessário |
| Humanoit/rig facial/cinemática final | FORA DO PILOTO | fase posterior, condicionada à aprovação visual, licenças de ativos e proporções infantis |

A suíte original também emitiu avisos de liberação de RIDs/objetos ao encerrar, tanto antes como depois das alterações; não foram corrigidos neste piloto. Não confundir os 25,15 s de tempo simulado com tempo de processamento ou desempenho gráfico.

### Como repetir

```bash
godot --headless --editor --import --quit
godot --headless --fixed-fps 60 --script res://scripts/demo/test_sprint.gd
GODOT=godot ./tests/run_tests.sh
```

### Consumo e agentes
- GPT-6.3 Astra High: geometria da BMX, materiais e silhueta do protagonista, sem traços fotorrealistas no rosto.
- GPT-6.3 Astra Medium: 160 m de cenário procedural PBR, HUD, chegada, integração e smoke test.
- Codex CLI: tentativa de sessão Medium não chegou a inicializar por limitação do sandbox; execução efetiva via agentes Astra disponíveis nesta sessão. Sem uso de modo persistente, sem compras. Tokens/cota: N/D (não medidos).
- Uma passagem de refinamento por módulo; preservar ativos de referência privados. Próxima etapa: abra no Godot do Mac e compare captura de gameplay e FPS com o objetivo. Não ampliar a cidade antes de aprovar.
