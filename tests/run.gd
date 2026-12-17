extends SceneTree

const State = preload("res://game_state.gd")
const Vocabulary = preload("res://vocabulary.gd")
const Scene = preload("res://main.tscn")
const FontData = preload("res://fonts/DejaVuSans.ttf")
const SAMPLES := "à è é í ï ò ó ú ü ç l·l À È É Í Ï Ò Ó Ú Ü Ç L·L qüestió intel·ligència memòria raïm braç col·laboració"

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)

func complete_round(game: State, time_us: int) -> void:
	game.options_shown(time_us)
	for index in game.sequence.size():
		var outcome := game.choose(game.options.find(game.sequence[index]), time_us + (index + 1) * 100000)
		var expected := State.Selection.CORRECT if index == game.sequence.size() - 1 else State.Selection.CONTINUE
		check(outcome == expected, "Incorrect recall outcome")

func run() -> void:
	var words := Vocabulary.load_words()
	if words.size() < 300:
		printerr("Invalid vocabulary")
		quit(1)
		return
	for glyph in SAMPLES:
		check(FontData.has_char(glyph.unicode_at(0)), "Missing glyph: " + glyph)
	check(JSON.parse_string(JSON.stringify({"mostra": SAMPLES})).mostra == SAMPLES, "UTF-8 round trip")
	var game := State.new(words)
	var similarity_failures := 0
	for level in State.LEVELS.size():
		game.start(level, 0)
		check(game.sequence_length == State.RANGES[level].x, "Wrong initial length")
		for round_index in 100:
			game.next_round()
			check(game.options.size() == game.sequence.size() + level + 2, "Wrong option count")
			var counts := {}
			for word in game.options:
				for other in counts:
					if word.to_lower().similarity(other.to_lower()) >= 0.65:
						similarity_failures += 1
				counts[word] = true
			check(counts.size() == game.options.size(), "Duplicate word")
			check(game.choose(0, 0) == State.Selection.IGNORED, "Options accepted before presentation")
			complete_round(game, 1000000)
			var expected: int = mini(State.RANGES[level].x + floori((round_index + 1) / 3.0), State.RANGES[level].y)
			check(game.sequence_length == expected, "Progression changed at wrong step")
		check(game.results.correct == 100 and game.score() == 1000 and game.max_length == State.RANGES[level].y, "Unlimited rounds or score failed")
	check(similarity_failures == 0, "Similar words escaped filtering")
	game.start(2, 1000000)
	game.next_round()
	complete_round(game, 12000000)
	game.next_round()
	game.options_shown(24000000)
	var first := game.options.find(game.sequence[0])
	check(game.choose(first, 24200000) == State.Selection.CONTINUE, "Correct first word rejected")
	check(game.choose(first, 24300000) == State.Selection.IGNORED, "Repeated selection accepted")
	var wrong := game.options.find(game.sequence[2])
	check(game.choose(wrong, 24500000) == State.Selection.INCORRECT, "An original word in the wrong order was accepted")
	check(game.choose(0, 24600000) == State.Selection.IGNORED and game.streak == 0, "Round was still active after an error")
	game.next_round()
	game.options_shown(30000000)
	check(game.choose(game.options.find(game.sequence[0]), 30200000) == State.Selection.CONTINUE, "Partial sequence rejected")
	check(game.finish(31000000), "Session export failed")
	var path := game.results.last_path
	var row: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(row.game == "verbal_memory" and row.game_id == row.game, "Wrong ID")
	check(row.datetime == row.timestamp_utc and row.datetime.ends_with("Z"), "Wrong UTC timestamp")
	check(row.score == 10 and row.accuracy == 50 and row.correct == 1 and row.incorrect == 1, "Wrong exported score or counts")
	check(row.metrics == {"total": 2.0, "mean_ms": 600.0, "stddev_ms": 100.0, "max_sequence_length": 7.0, "duration_ms": 30000.0}, "Wrong response time, round count or duration")
	check(row.settings == {"difficulty": "Avançat", "presentation_seconds": 1.5}, "Wrong difficulty or presentation time")
	check(game.finish(34000000) and game.results.last_path == path, "Duplicate export")
	game.start(0, 0)
	check(game.finish(1000000) and game.results.last_path == path, "Empty session exported")

	var view = Scene.instantiate()
	root.add_child(view)
	check(view.phase == view.Phase.MENU and not view.start.disabled, "Start menu missing")
	view.cover.launch.pressed.emit()
	check(view.phase == view.Phase.STIMULUS and not view.buttons[0].visible, "Choices revealed during stimulus")
	view.advance.timeout.emit()
	view.advance.timeout.emit()
	view.advance.timeout.emit()
	await process_frame
	await process_frame
	check(view.target.text == "Recorda l’ordre" and view.game.options_us > 0 and view.buttons[0].visible, "Recall never became visible")
	for word in view.game.sequence:
		view.buttons[view.game.options.find(word)].pressed.emit()
	check(view.phase == view.Phase.FEEDBACK and view.game.score() == 10 and view.target.text == "Correcte!", "Correct UI feedback failed")
	check(view.audio.player.stream == view.audio.correct_sound, "Correct effect not selected")
	await create_timer(1.45).timeout
	check(view.phase == view.Phase.STIMULUS, "Automatic advance failed")
	view.difficulty.select(2)
	view.difficulty.item_selected.emit(2)
	check(view.phase == view.Phase.MENU and view.rankings.text.contains("10 (Fàcil)"), "Level switch or leaderboard failed")
	await process_frame
	await process_frame
	check(view.advance.is_stopped(), "An interrupted presentation timer was restarted")
	view.cover.launch.pressed.emit()
	check(view.game.sequence.size() == 7, "Advanced selection failed")
	for index in 7:
		view.advance.timeout.emit()
	await process_frame
	await process_frame
	var wrong_button: int = (view.game.options.find(view.game.sequence[0]) + 1) % view.game.options.size()
	view.buttons[wrong_button].pressed.emit()
	check(view.phase == view.Phase.FEEDBACK and view.target.text == "Incorrecte", "Incorrect UI feedback failed")
	check(view.audio.player.stream == view.audio.wrong_sound, "Wrong effect not selected")
	view.sound_toggle.pressed.emit()
	check(view.audio.muted and not view.audio.player.playing, "Mute failed")
	view.restart.pressed.emit()
	check(view.phase == view.Phase.MENU and view.game.results.finished and view.game.results.incorrect == 1, "Restart did not end and save a session")
	await create_timer(0.3).timeout
	print("Comprovacions de Memòria verbal. Errors: ", failures)
	quit(0 if failures == 0 else 1)
