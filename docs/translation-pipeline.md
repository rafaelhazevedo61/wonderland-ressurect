# Tradução PT-BR em lote

Na raiz do repositório, execute:

```powershell
& $godot --headless --path client --script res://scripts/native/export_translations.gd -- "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island" "$PWD\ptbr-export.json"
python tools/asset_pipeline/import_ptbr.py ptbr-export.json
```

Preencha os campos pt_br mantendo os IDs e original intactos. Depois execute o importador com --apply. O relatório conta traduções por ID, não fallbacks por texto. Não há tradução automática nesta etapa. Os comandos de áudio continuam sendo extraídos do original pelo motor de eventos. Não publique o dump bruto dos assets. Runtime ainda não validado.
