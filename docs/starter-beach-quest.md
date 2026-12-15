# Praia Inicial

Lote 01: 370 nomes e 38 falas por ID. A inspeção do Eve.emg do mapa 11016 encontrou referências reconhecidas 20042, 20048, 20052 e 31146, todas traduzidas; ID 1 não existe na tabela exportada. Outros comandos ainda não interpretados impedem afirmar cobertura integral.

Exportador por mapa: Godot headless --path client --script res://scripts/native/export_map_translations.gd -- <legacy root> 11016 <output JSON>. Inclui sessões não resolvidas.

Missão protótipo original do projeto, não reprodução da quest legada: desative a prévia debug, fale com Macaquinho, aceite, fale novamente, conclua e receba 100 bits locais uma única vez. Recusar não altera estado. Reiniciar o cliente preserva estado em user://starter_quest.json. Não recruta companheiro nem integra inventário/backend. Debug não altera progresso. Runtime não validado.
