extends RefCounted

const PATH := "user://high_scores.cfg"
var entries: Array = []
var config := ConfigFile.new()

func _init() -> void:
	if config.load(PATH) == OK:
		var saved: Variant = config.get_value("scores", "top_three", [])
		if saved is Array:
			for row in saved:
				if row is Dictionary and row.get("score") is int and row.get("difficulty") is String:
					entries.append(row)

func record(points: int, difficulty: String) -> Error:
	if points <= 0:
		return OK
	var updated := entries.duplicate()
	updated.append({"score": points, "difficulty": difficulty})
	updated.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	updated.resize(mini(3, updated.size()))
	config.set_value("scores", "top_three", updated)
	var error := config.save(PATH)
	if error == OK:
		entries = updated
	return error
