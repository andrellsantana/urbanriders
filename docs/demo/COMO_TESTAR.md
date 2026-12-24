# Urban Riders — Sprint Red City (piloto v2)

**Cópia de trabalho privada**, baseada no commit `fa216a3853f476627a5bc2aa6a4f02eee9222522` do Urban Riders. Não substitui a versão principal, não foi enviada ao GitHub.

## Jogar no Mac

1. Extraia o ZIP em uma pasta. Instale/abra Godot 4 (edição padrão, não .NET), se ainda não estiver instalado.
2. Execute `Jogar-Demo.command` na pasta `urbanriders` (ou, na Godot, importe `project.godot`, abra `scenes/demo_visual_v2.tscn` e pressione Cmd+R/F6).
3. W / ↑: pedalar; S: acelerar; ↓ / Espaço: frear; A/D ou ←/→: virar; R: reiniciar. O demo é um sprint individual de 160 metros.
4. A cena `scenes/main.tscn` continua sendo a versão original do jogo, acessível normalmente.

Se o macOS bloquear o script, prefira abrir a cena dentro da Godot. O pacote é o projeto executável pelo editor, não um binário .app compilado e assinado.

## Validação sugerida no M4

- Confira aparência de costas de Andrew-Mike, contato de pés e pedais, quadro vermelho e mochila.
- Complete o trecho, teste curvas, freio e reinício; observe se a chegada informa o tempo.
- Meça FPS usando o monitor de desempenho do Godot, inicialmente 1600×900 e 1920×1080. Compare com a cena original sob mesmas opções. Meta proposta 60 FPS, não certificação.
- Examine sombras, reflexos e iluminação (não apenas uma imagem estática). Envie captura e FPS ao Codex antes de expandir a cidade.

## Continuação em Codex

Abra a pasta `urbanriders` no Codex. O briefing em `docs/demo/CODEX-BRIEF.md` reúne as decisões, limites e critérios. As duas referências autorais, quando presente a pasta `referencias_privadas` ao lado da pasta do jogo, são somente para consulta artística; não copiar para assets/runtime nem enviar a repositório público.

Primeiro execute a cena piloto sem alterar nada. Se precisar refinar, trabalhe em tarefa pequena e com aprovação visual. Mantenha arquivos locais e o projeto original preservados. Se o usuário não autorizar serviço pago ou envio de imagens, não fazê-lo. O Humanoit permanece candidato, não dependência do jogo.
