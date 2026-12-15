extends RefCounted
var translations: Dictionary = {}
var progress: Dictionary = {}
var unsupported: Array = []
func load_locale() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/pt_br.json"))
	if parsed is Dictionary:
		translations = parsed

func npc_name(id: int, original: String) -> String:
	return String(translations.get("npc_names",{}).get(str(id),original))

func translate(id: int, original: String) -> String:
	var by_id: Dictionary = translations.get("talk_ids",{})
	var by_text: Dictionary = translations.get("source_text",{})
	return String(by_id.get(str(id),by_text.get(original,original)))

func resolve(refs: Array, events: Dictionary, talk: RefCounted, preview: bool) -> Array[Dictionary]:
	unsupported.clear()
	for event_id in refs:
		for branch in events.get(event_id,[]):
			if not preview and (branch.kind != 1 or branch.condition != 0):
				unsupported.append({"event":event_id,"condition":branch.condition})
				continue
			var result: Array[Dictionary] = []
			for session in branch.sessions:
				var id := -1
				if session.ptr == 1 and session.d1 == 2:
					id = int(session.d2)
				elif session.ptr == 2 and session.d1 == 1:
					id = int(session.d3)
				else:
					unsupported.append({"event":event_id,"session":session})
					if not preview:
						break
				if id >= 0:
					var raw: String = talk.plain(id)
					if not raw.is_empty():
						var parsed := parse_markup(raw)
						parsed.text = translate(id,parsed.text)
						parsed.id = id
						parsed.event = event_id
						result.append(parsed)
			if not result.is_empty():
				return result
	return []

func parse_markup(raw: String) -> Dictionary:
	var sounds: Array[String] = []
	var regex := RegEx.new()
	regex.compile("#s(wav[0-9]+)/#s")
	for match in regex.search_all(raw):
		sounds.append(match.get_string(1))
	return {"text":regex.sub(raw,"",true).strip_edges(),"sounds":sounds}
