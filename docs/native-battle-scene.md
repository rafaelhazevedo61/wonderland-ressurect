# Native battle scene — PR63

Preview uses original formation coordinates, map battle_bg byte and SceneData 131-byte records, decoded words at 82. Layer positions follow reference. Default scene 59081. Player uses current sprite frames; monkey NPC 17162 is a visual test opponent only. HP/SP full placeholders, command buttons except Flee are nonfunctional until turn engine. Flee/close returns to map; map input locked while visible. Original command-wheel art, area-specific backgrounds, actual enemy stats and battle animation remain pending. Validate layer counts, alignment, resizing, weapon visibility and return to map. Godot runtime not executed.

## Combined visual refinement
Borderless viewport-sized battle window; debug-only formation and diagnostics; thin HP/SP bars; frame-relative foot alignment; native wheel offsets and default/Btn_Battle_1..7.bmp from local legacy skin, with fallback buttons. HUD is provisional, no native hover/pressed states or transition animation. Validate original BMP layout and viewport positioning on Windows. Combat remains pending.
