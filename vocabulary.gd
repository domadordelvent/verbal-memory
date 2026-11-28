extends RefCounted

const PATH := "res://vocabulari.json"
const CLASSES := ["substantiu", "verb", "adjectiu"]

static func load_words() -> Array[Dictionary]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var words: Array[Dictionary] = []
	if not parsed is Array or parsed.size() < 300:
		return words
	var seen := {}
	var groups := {}
	var classes := {}
	for item in parsed:
		if not item is Dictionary:
			return []
		var word: Variant = item.get("paraula")
		var group: Variant = item.get("grup")
		var kind: Variant = item.get("classe")
		if not word is String or word.is_empty() or word.split(" ", false).size() != 1 or word != word.strip_edges():
			return []
		if not group is String or group.is_empty() or kind not in CLASSES or seen.has(word.to_lower()):
			return []
		seen[word.to_lower()] = true
		groups[group] = true
		classes[kind] = true
		words.append(item)
	return words if groups.size() >= 14 and classes.size() == CLASSES.size() else []
