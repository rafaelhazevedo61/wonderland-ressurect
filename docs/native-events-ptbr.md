# Eventos e localização PT-BR

A tabela res://data/pt_br.json contém nomes por ID de NPC, falas por ID de Talk.dat e fallback por texto original. Prioridade: ID, texto, original. As duas traduções iniciais correspondem às capturas validadas pelo usuário. Novas traduções podem ser adicionadas sem editar arquivos legados.

O resolvedor é somente leitura. Condições desconhecidas não são consideradas satisfeitas. O modo debug permite prévia sem efeitos. O log inclui IDs e comandos não interpretados para investigação. Não há execução de recompensas, escolhas ou persistência de quests nesta etapa. O campo progress é reservado, ainda sem uso.

O marcador #swavNNN/#s é removido do texto e tratado como referência de áudio; a busca por WAV em sound/wav/audio/data é experimental e depende do layout local. Não foi validada em runtime.

Teste: conversar com Robinson e Macaquinho com prévia ativada, conferir nomes, traduções, avanço e ausência de comandos de som no texto. Verificar portais e bloqueio de movimento.