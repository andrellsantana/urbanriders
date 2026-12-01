# Pipeline visual (inspirado no Claude of Tanks)

## Princípios
1. **Tudo é gerado em código.** Personagens, BMX e cenário são montados por script. Não há modelos 3D externos.
2. **Uma especificação por personagem.** `scripts/core/characters.gd` guarda cores, cabelo, rosto
   (`face`: tamanho dos olhos, nariz) e proporções (`body`: ombros, quadril, barriga, braços). Quem desenha
   um personagem lê só daqui.
3. **Um kit de peças compartilhado.** `scripts/core/body_kit.gd`: tronco, braço, mão, tênis, cabeça
   com rosto e cabelos. Novos personagens (figurantes, garagem) usam o mesmo kit.
4. **Toda mudança visual é conferida em imagem.** Nada é aprovado sem captura e comparação.

## Estilo visual
Padrão: **Cartoon 3D de animação** (`shaders/cartoon.gdshader`): sombreado suave, sombra lilás,
brilho de borda, sem contorno. A cabeça fica 22% maior (`RiderVisual.head_scale`).
Outros estilos disponíveis para teste: `lowpoly`, `quadrinhos`, `realista`
(`Toon.set_visual_style(...)`).

## Ferramentas
| Comando | O que faz |
|---|---|
| `./tools/capturar.sh [ref] [estilo]` | Testes, capturas da versão atual e da referência, e quadros antes/depois em `capturas/<data>/` |
| `godot -s res://tools/capture_riders.gd -- pasta [estilo]` | Os 4 ciclistas: frente, lado e closes do rosto |
| `godot -s res://tools/capture_game.gd -- pasta [estilo]` | A corrida de verdade: largada e dois momentos pedalando |
| `python3 tools/comparar.py capturas/<data>` | Monta os quadros ANTES/DEPOIS |

## Revisão independente ("crítico")
Como no jogo de tanques, quem faz a mudança não é quem aprova. Depois das capturas, um agente
separado, que não viu o trabalho ser feito, avalia as imagens (proporção, legibilidade, coerência
de estilo, defeitos) e dá uma nota de 0 a 10 por imagem. Abaixo de 8, a mudança volta para ajuste.
