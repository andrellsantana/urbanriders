# Urban Riders — piloto visual v2 (24/12/2026)

Base: `main` fa216a3853f476627a5bc2aa6a4f02eee9222522. Branch local `demo/visual-v2-pilot`; preservar main, não publicar, não comprar serviços. Godot 4/GDScript tipado; Mac M4 16GB é alvo. Este é um piloto, não a v2 completa.

## Direção
- Referência de qualidade de ambiente: Linea GT (profundidade, PBR, luz cinematográfica, detalhes urbanos; NÃO copiar assets, mapa ou interface). Red City original: subúrbio anos 80, céu vermelho tempestuoso, casas baixas, calçadas, postes, cercas, árvores; realismo cinematográfico, não shader de contorno exagerado.
- Andrew-Mike Starr, 12 anos: rosto/cabelo do retrato autoral, corpo/figurino da caminhada; considerar SOMENTE Andrew-Mike na segunda imagem. Cabelo castanho ondulado, jaqueta azul-marinho com listras brancas, jeans dobrado, tênis brancos, mochila marrom, BMX vermelha. Vista de costas predominantemente. Não criar cópia de outras pessoas, marcas ou personagens, nem publicar referências. Lucienne (jeans e maria-chiquinhas), Russ (ruivo), Mint (negra, baixinha) — previstos para depois; não redesenhar todos agora.
- Humanoit candidato para fase posterior: export GLB, rig; verificar licença específica do asset, proporções de criança, não enviar dados a terceiros nem importar modelos sem autorização. Neste piloto aproveitar geometria existente e melhorar silhueta/material; se viável produzir mesh procedurais originais. Identificar claramente aproximação, não prometer fotorrealismo facial.
- Cinématica final futura com crianças frente a frente brincando e comemorando; separar do gameplay, acionada pelo evento de chegada, modelo-base compartilhado com LOD diferente. Não construir cinematica final nessa fatia, exceto pequeno feedback de chegada.

## Entrega pequena
Criar cena isolada `scenes/demo_visual_v2.tscn` (executar com Godot F6/Cmd+R) com 120–220 m, 1 curva ou trecho reto com chegada, câmera traseira, controles W/S/↓/A/D e R, HUD mínimo com progresso, tempo, feedback de término e reinício. Reutilizar BikeController, RiderVisual e CameraRig; não modificar física, IA ou regras de base. Melhorar um pequeno quarteirão por materiais PBR procedurais, iluminação, detalhes e silhueta do ciclista; prioridade à aparência REAL em câmera de gameplay. Sem recursos externos, sem música adicional. Manter cena original intacta; se editar compartilhado, alterações opt-in e testes de regressão. Meta 60 FPS 1080p no M4 a medir localmente; não fingir verificação de hardware. Usar materiais/mesh reutilizáveis, sombras sensatas e escopo limitado. Arte conceitual não é captura do jogo.

## Economia e checkpoints
Fase A: Medium, inventário e plano curto. Fase B: High para geometria/câmera/visual, no máximo uma rodada de refinamento após primeiro candidato. Fase C: Low/Medium para validação de build, testes, documentação e correções pontuais. Sem modo persistente irrestrito; sessão breve, parar no piloto funcional, evitar releitura de todos os arquivos. Executar tarefas determinísticas localmente. Registrar tempo/uso quando disponível, N/D se não medido. Nenhuma alteração na main, push ou compra. Priorizar resultado reproduzível.

## Critérios
Godot importa sem erros, smoke test headless e testes existentes; demo inicia e permite pedalar, completar mini-percurso e reiniciar, jogador com cores e silhueta coerentes; render real se ambiente permitir, sem declarar visual aprovado sem captura; documentação de execução. Preservar base; indicar o que falta para qualidade Linea GT/Humanoit. Não fazer ajustes fora do piloto.
