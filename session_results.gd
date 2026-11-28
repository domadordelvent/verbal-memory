extends RefCounted
## Adaptat de cognitive-results/godot/session_results.gd.
signal session_saved

var game_id: String
var directory: String
var correct := 0
var incorrect := 0
var finished := false
var pending: Array[Dictionary] = []
var last_error := ""
var last_path := ""
var error_dialog: ConfirmationDialog

func _init(identifier: String) -> void:
	game_id = identifier
	var base := OS.get_environment("COGNITIVE_RESULTS_DIR")
	if base.is_empty(): base = "user://cognitive-results"
	directory = base.path_join(game_id)

func reset() -> void:
	# Pending writes survive a new session and retain their original IDs/timestamps.
	retry_pending()
	correct = 0
	incorrect = 0
	finished = false

func round_finished(success: bool) -> void:
	if finished: return
	if success: correct += 1
	else: incorrect += 1

func finish_session(score: int, metrics: Dictionary, settings: Dictionary = {}) -> bool:
	if finished: return _save_pending()
	finished = true
	if correct + incorrect == 0: return _save_pending()
	return _enqueue(correct, incorrect, 100.0 * correct / (correct + incorrect), score, metrics, settings)

func _enqueue(right: int, wrong: int, accuracy: float, score: Variant, metrics: Dictionary, settings: Dictionary) -> bool:
	var timestamp := Time.get_datetime_string_from_system(true) + "Z"
	var entry := {
		"session_id": Crypto.new().generate_random_bytes(16).hex_encode(),
		"game": game_id,
		"datetime": timestamp,
		"game_id": game_id,
		"timestamp_utc": timestamp,
		"correct": right, "incorrect": wrong, "accuracy": accuracy,
		"score": score, "metrics": metrics.duplicate(true), "settings": settings.duplicate(true)
	}
	pending.append(entry)
	return _save_pending()

func _save_pending() -> bool:
	var saved := retry_pending()
	if not saved: _show_error.call_deferred()
	return saved

func retry_pending() -> bool:
	last_error = ""
	while not pending.is_empty():
		var entry: Dictionary = pending[0]
		var destination := directory.path_join(entry.session_id + ".json")
		var error := DirAccess.make_dir_recursive_absolute(directory)
		if error == OK:
			var file := FileAccess.open(destination + ".tmp", FileAccess.WRITE)
			if file == null:
				error = FileAccess.get_open_error()
			else:
				file.store_string(JSON.stringify(entry, "\t") + "\n")
				file.flush()
				error = file.get_error()
				file.close()
				if error == OK: error = DirAccess.rename_absolute(destination + ".tmp", destination)
		if error != OK:
			last_error = "No s’han pogut desar els resultats (codi %s) a %s. Torna-ho a provar abans de tancar el joc." % [error, ProjectSettings.globalize_path(directory)]
			push_warning(last_error)
			return false
		last_path = ProjectSettings.globalize_path(destination)
		print("Resultats desats a " + last_path)
		pending.pop_front()
		session_saved.emit()
	return true

func _show_error() -> void:
	if last_error.is_empty() or DisplayServer.get_name() == "headless": return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null: return
	if not is_instance_valid(error_dialog):
		error_dialog = ConfirmationDialog.new()
		error_dialog.title = "Error en desar els resultats"
		error_dialog.ok_button_text = "Torna a provar"
		error_dialog.cancel_button_text = "Tanca l’avís"
		error_dialog.confirmed.connect(func():
			if not retry_pending(): _show_error.call_deferred()
		)
		tree.root.add_child(error_dialog)
	error_dialog.dialog_text = last_error
	error_dialog.popup_centered(Vector2i(520, 180))
