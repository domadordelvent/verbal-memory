extends Control

const Vocabulary = preload("res://vocabulary.gd")
const State = preload("res://game_state.gd")
const Visuals = preload("res://visuals.gd")
const HighScores = preload("res://high_scores.gd")

enum Phase { MENU, STIMULUS, RECALL, FEEDBACK }

@onready var content = $Centre/Contingut
@onready var difficulty: OptionButton = content.get_node("Controls/Dificultat")
@onready var start: Button = content.get_node("Controls/Comença")
@onready var restart: Button = content.get_node("Controls/Reinici")
@onready var sound_toggle: Button = content.get_node("Controls/Silenci")
@onready var target: Label = content.get_node("Pregunta/Paraula")
@onready var counters: Label = content.get_node("Comptadors")
@onready var feedback: Label = content.get_node("Retorn")
@onready var rankings: Label = content.get_node("Marques")
@onready var download: Button = content.get_node("BaixaResultats")
@onready var space: CenterContainer = content.get_node("Espai")
@onready var buttons: Array[Node] = space.get_node("Respostes").get_children()
@onready var audio = $So
@onready var advance: Timer = $Avanç

var game: State
var high_scores := HighScores.new()
var phase := Phase.MENU
var generation := 0
var stimulus_index := 0

const Presentation = preload("res://presentation/panel.gd")
var cover := Presentation.new()

const UI = preload("res://play/kit.gd")
var scoreboard: Control
var sequence_bar: Control

func _ready() -> void:
	Visuals.apply(self)
	content.get_node("Pregunta").add_theme_stylebox_override("panel", Visuals.box("223340", "526779"))
	for level in State.LEVELS:
		difficulty.add_icon_item(Presentation.LEVEL, level)
	difficulty.select(0)
	Presentation.decorate(difficulty)
	restart.icon = Presentation.ARROW
	download.icon = preload("res://presentation/arrow.svg")
	for index in buttons.size():
		buttons[index].pressed.connect(_choose.bind(index))
	difficulty.item_selected.connect(_reset)
	start.pressed.connect(_start_session)
	restart.pressed.connect(func(): _reset(difficulty.selected))
	sound_toggle.pressed.connect(_toggle_sound)
	advance.timeout.connect(_on_advance)
	var words := Vocabulary.load_words()
	if words.is_empty():
		target.text = "Vocabulari no disponible"
		feedback.text = "No s’han pogut carregar les paraules."
		start.disabled = true
		restart.disabled = true
		difficulty.disabled = true
		return
	game = State.new(words)
	if OS.has_feature("web"):
		game.results.session_saved.connect(download.show)
		download.pressed.connect(_download_results)
	_build_workspace()
	get_tree().auto_accept_quit = false
	_show_menu()
	cover.setup(self, "Memòria verbal", "Memoritza les paraules a mesura que apareixen. Després, selecciona-les en el mateix ordre.", ["Llegeix","Memoritza","Ordena"], _begin, State.LEVELS, true)
	$Centre.hide()

func _begin():
	difficulty.select(cover.selector.selected)
	_start_session()

func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST or game == null:
		return
	_stop_round()
	if _finish_session():
		get_tree().quit()
	else:
		_show_menu()

func _reset(_level: int) -> void:
	_stop_round()
	_finish_session()
	_show_menu()
	$Centre.hide()
	cover.selector.select(difficulty.selected)
	_update_rankings()
	cover.best_scores = rankings.text
	cover.summary(game.results.correct,game.results.incorrect,game.score(),game.mean_ms)

func _stop_round() -> void:
	generation += 1
	advance.stop()
	phase = Phase.MENU
	game.options_us = -1

func _show_menu() -> void:
	space.hide()
	start.disabled = false
	start.show()
	target.text = "A punt"
	feedback.text = "Prem «Començar» quan estiguis a punt."
	for button in buttons:
		button.hide()
	_update_counters(0, 0, 0)
	_update_rankings()

func _start_session() -> void:
	if phase != Phase.MENU:
		return
	cover.close()
	$Centre.show()
	game.start(difficulty.selected, Time.get_ticks_usec())
	start.disabled = true
	start.hide()
	_begin_round()

func _begin_round() -> void:
	space.show()
	game.next_round()
	phase = Phase.STIMULUS
	stimulus_index = 0
	for button in buttons:
		button.hide()
	_show_stimulus()

func _show_stimulus() -> void:
	UI.clear_feedback(feedback)
	space.hide()
	target.get_parent().custom_minimum_size.y = 320
	target.get_parent().queue_redraw()
	UI.rail(sequence_bar,stimulus_index+1,game.sequence.size(),"Memorització")
	target.text = game.sequence[stimulus_index]
	feedback.text = "Memoritza la paraula %d de %d." % [stimulus_index + 1, game.sequence.size()]
	var expected := generation
	await _after_draw()
	if expected == generation:
		advance.start(State.SECONDS_PER_WORD)

func _after_draw() -> void:
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw

func _on_advance() -> void:
	if phase == Phase.FEEDBACK:
		_begin_round()
	elif phase == Phase.STIMULUS:
		stimulus_index += 1
		if stimulus_index < game.sequence.size():
			_show_stimulus()
		else:
			_show_options()

func _show_options() -> void:
	phase = Phase.RECALL
	space.show()
	target.get_parent().custom_minimum_size.y = 82
	target.get_parent().queue_redraw()
	target.text = "Recorda l’ordre"
	_update_prompt()
	for index in buttons.size():
		var button: Button = buttons[index]
		button.visible = index < game.options.size()
		if button.visible:
			button.remove_theme_stylebox_override("disabled")
			button.text = game.options[index]
			button.disabled = false
	var expected := generation
	await _after_draw()
	if expected == generation:
		game.options_shown(Time.get_ticks_usec())

func _choose(index: int) -> void:
	if phase != Phase.RECALL:
		return
	var outcome := game.choose(index, Time.get_ticks_usec())
	if outcome == State.Selection.IGNORED:
		return
	var button: Button = buttons[index]
	button.disabled = true
	button.add_theme_stylebox_override("disabled", Visuals.box("245840", "6abc95"))
	if outcome == State.Selection.CONTINUE:
		_update_prompt()
		return
	phase = Phase.FEEDBACK
	UI.feedback(feedback,outcome == State.Selection.CORRECT)
	UI.rail(sequence_bar,game.selected.size(),game.sequence.size(),"Resultat")
	for option in buttons:
		option.disabled = true
	if outcome == State.Selection.CORRECT:
		target.text = "Correcte!"
		feedback.text = "Seqüència completa. +10 punts."
		audio.play_correct()
	else:
		target.text = "Incorrecte"
		feedback.text = "La paraula següent era «%s»." % game.sequence[game.selected.size() - 1]
		button.add_theme_stylebox_override("disabled", Visuals.box("6b363d", "db8b96"))
		audio.play_wrong()
	_update_counters(game.score(), game.results.correct, game.results.incorrect)
	advance.start(1.4)

func _update_prompt() -> void:
	UI.rail(sequence_bar,game.selected.size(),game.sequence.size(),"Recuperació")
	feedback.text = "Selecciona la paraula %d de %d." % [game.selected.size() + 1, game.sequence.size()]

func _finish_session() -> bool:
	if not game.results.finished and high_scores.record(game.score(), State.LEVELS[game.difficulty]) != OK:
		push_warning("No s’han pogut desar les millors puntuacions.")
	return game.finish(Time.get_ticks_usec())

func _update_counters(points: int, correct: int, incorrect: int) -> void:
	UI.metrics(scoreboard,[[UI.SCORE,"Punts",points],[UI.HIT,"Encerts",correct],[UI.MISS,"Errors",incorrect]])
	counters.text = "Puntuació  %d     ·     Encerts  %d     ·     Errors  %d" % [points, correct, incorrect]

func _update_rankings() -> void:
	var rows := PackedStringArray()
	for entry in high_scores.entries:
		rows.append("%d (%s)" % [entry.score, entry.difficulty])
	rankings.text = "   ·   ".join(rows) if not rows.is_empty() else "—"

func _toggle_sound() -> void:
	audio.set_muted(not audio.muted)
	sound_toggle.text = "So desactivat" if audio.muted else "So activat"

func _download_results() -> void:
	var path: String = game.results.last_path
	JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(path), path.get_file(), "application/json")

func _build_workspace():
	content.add_theme_constant_override("separation",12)
	var title: Label = content.get_node("Títol")
	title.hide()
	counters.hide()
	content.get_node("Classificació").hide()
	rankings.hide()
	content.move_child(content.get_node("Controls"),-1)
	content.get_node("Controls/Nivell").hide()
	content.get_node("Controls").custom_minimum_size.y = 46
	feedback.custom_minimum_size.y = 40
	feedback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI.header(content,title.text,"MEMÒRIA  /  SEQÜÈNCIES")
	scoreboard = UI.layer(content,62,1)
	sequence_bar = UI.layer(content,30,2)
	for b in buttons: UI.card(b)
	content.get_node("Instrucció").hide()
	space.custom_minimum_size.y = 0
	var deck: PanelContainer = content.get_node("Pregunta")
	deck.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	target.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	deck.draw.connect(_draw_deck)
	deck.resized.connect(deck.queue_redraw)
	for b in buttons:
		b.custom_minimum_size.y = 55
		b.draw.connect(_card_edge.bind(b))

func _card_edge(b: Button):
	b.draw_line(Vector2(15,8),Vector2(b.size.x-15,8),Color("506e83"),1)

func _draw_deck():
	var deck: PanelContainer = content.get_node("Pregunta")
	var w := deck.size.x
	var h := deck.size.y
	if phase != Phase.STIMULUS:
		deck.draw_style_box(UI.box(),Rect2(0,0,w,h))
		return
	# All cards have identical geometry, independent of the word and its position.
	for i in [2,1,0]:
		var inset: int = 18+i*19
		var face := Rect2(inset,20-i*10,w-2*inset,h-38)
		deck.draw_style_box(UI.box([Color("20394c"),Color("28465a"),UI.PANEL][i],Color("53748a"),20,5),face)
	deck.draw_texture_rect(UI.LOGO,Rect2(w/2-18,40,36,36),false,UI.MINT)
	deck.draw_line(Vector2(w/2-75,h-60),Vector2(w/2+75,h-60),UI.LINE,2)
	for i in game.sequence.size():
		var pos := Vector2(w/2+(i-(game.sequence.size()-1)/2.0)*20,h-42)
		deck.draw_circle(pos,4,UI.MINT if i<=stimulus_index else UI.LINE)
