# Inventário e batalha nativos — análise PR 56

Fonte: gdre_export.zip fornecido pelo usuário, scripts recuperados do WLOReborn. Inspeção estática, sem execução. Não incorporar código ou assets do cliente de referência ao Git sem verificar permissões.

## Inventário
- `ui/windows/item_window.gd`: três formulários white/Form_RoleStatus_1.bmp, _2.bmp, _3.bmp; 50 células, 5 colunas, origem (192,74), passo 34, célula 33x33. Prévia do personagem, equipamentos, atributos, HP/SP/EXP, ouro; troca entre jogador e pet. Métodos de arrastar, ordenar, descartar e equipar.
- `item_cell.gd`: ícone 32x32, quantidade em (3,20), tooltip e interação. `footprint` em item_window usa width/height do catálogo; dimensões inválidas viram 1x1.
- `equip_rules.gd`: validações por nível, tipo, corpo, elemento e pet. `item_tooltip.gd`, `item_amount_window.gd` são módulos separados.
- `assets/assets.gd`: ícone numérico <icon>.bmp, primeiro pic/item.BMg, depois outras famílias item; skill icon em item2.BMg, icon_sk<ID>s.bmp.
- `ui/skin/skin.gd`: default/ e white/ resolvidos em menu/Skins; override absoluto do ambiente do autor não deve ser reproduzido. PicDecode e transparência RGB565 próxima de verde.

## Item.dat
Referência assets/dat_tables.gd, registros 451 bytes, sem cabeçalho no leitor. B=(byte XOR 154)-9 mod 256; W=(u16 LE XOR 61379)-9 mod 65536; SV=(u16 LE XOR 62644)-109 mod 65536, interpretado signed.
| Campo | Offset | Leitura |
|---|---:|---|
| Nome | 0/1 | comprimento 1..14; texto reverso |
| Tipo | 15 | B |
| ID | 16 | W |
| Ícone / grande | 18/20 | W |
| Arte por corpo | 22,24,26,28 | W |
| Tipos de atributo | 30,32 | W |
| Valores | 36,40 | SV |
| Rank / slot / efeito | 45/46/47 | B |
| Nível | 113 | B |
| Tipo equipamento | 122 | B |
| Descrição | 146/147 | comprimento e texto reverso, limite 254 |
| Largura / altura | 406/407 | B |

Campos adicionais existem (paletas, preços, flags, conjunto, skill, composição). Não assumir semântica dos tipos de atributo. Item.dat não estava disponível isoladamente para validar bytes nesta análise; validar contra arquivo local antes de integrar.

## Batalha
`battle/battle.tscn` é Control, referência 800x600. `battle_layout.gd` define quatro colunas e quatro linhas (2x4 por lado), coordenadas de pés:
| Linha | Esquerda 1 | Esquerda 2 | Direita 3 | Direita 4 |
|---|---|---|---|---|
| 1 | 185,329 | 255,329 | 565,329 | 635,329 |
| 2 | 160,392 | 230,392 | 590,392 | 660,392 |
| 3 | 135,455 | 205,455 | 615,455 | 685,455 |
| 4 | 110,518 | 180,518 | 640,518 | 710,518 |

Cenário: SceneData, ID 59000+bg, fallback 59081, words82, camadas 2,1,0, busca BMP/JPG. Validar offsets e composição no nosso renderer.
- battle.gd: ciclo de comandos, seleção de alvos, fila de eventos, animação, entrada/saída, espectadores, ações e resultados.
- battle_wheel.gd: menu circular, ataque, defesa, captura, fuga, item e skill. IDs de referência ataque 10001, defesa 60021, fuga 60041, captura 10008.
- fighter_view.gd, battle_motion.gd, battle_fx.gd: apresentação separada.
- battle_hud.gd: até quatro slots de HUD, HP/SP/EXP/ouro, pet e hotbar.
- net/protocol/battle.gd: eventos de início, combatentes, comandos, ações, atributos, resultado, recompensas e encerramento. battle.gd delega battle_command ao módulo actions e envia uso de item à conexão. Não é evidência de fórmulas de dano originais; servidor autoritativo deve ser implementado no nosso backend, sem depender do servidor de referência.

## Plano de implementação
1. PR57: leitor independente Item.dat com testes sintéticos e validação local; catálogo, ícones, grid 5x10, footprint, stacks, tooltip PT-BR, migração explícita do save protótipo.
2. PR58: slots, requisitos, prévia de personagem e arte por corpo, paleta e ordem de camadas; não confundir equipamento visual com atributo.
3. PR59: cena 800x600 escalável, fundo nativo, formação 16 posições, sprites, menu circular, seleção de alvo e HUD.
4. PR60: separar comando, resolução e apresentação; regras locais documentadas e posteriormente Java autoritativo. Não copiar protocolo nem presumir fórmulas originais.
5. PR61: encontros, recompensas e inventário integrados, moeda única.
6. PR62: companheiros, múltiplos combatentes e captura.

PR55 permanece como protótipo de teste até substituição. Nenhuma alteração de runtime neste PR. Critério: documentação rastreável aos scripts e limites explícitos; testes de jogo não aplicáveis.
