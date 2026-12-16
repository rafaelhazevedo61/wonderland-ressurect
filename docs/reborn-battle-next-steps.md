# PR 68 — Continuação da integração

PR 67: usuário validou visualmente a cena original após executar Godot --headless --editor --import. A preparação agora aceita --godot e --import-only para laboratório existente. Não redistribuir código recuperado.

## Pendências antes de marcar pronto
- [ ] Inspecionar dependências e eventos originais de batalha para integração na mesma janela, sem duplicar autoloads ou classes globais.
- [ ] Adaptar eventos locais de ataque, defesa, habilidades e encerramento usando animações existentes.
- [ ] Ler atributos reais de NPC e personagem; documentar fórmulas próprias provisórias, sem atribuí-las ao servidor original.
- [ ] Traduzir HUD e comandos PT-BR; nomes de itens em inglês.
- [ ] Retornar ao mapa preservando estado; manter fallback anterior.
- [ ] Testar importação automática e regressão visual, turnos e encerramento no Godot.

## Teste de importação
`python tools/prepare_reborn_battle.py gdre_export.zip --godot <executavel> --import-only`

O argumento ZIP não é lido no modo import-only. Não apagar o laboratório validado. A integração na mesma janela e resolução de turnos ainda não estão implementadas.
