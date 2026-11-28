extends RefCounted

const Results = preload("res://session_results.gd")
const GAME_ID := "verbal_memory"
const LEVELS := ["Fàcil", "Intermedi", "Avançat"]
const RANGES := [Vector2i(3, 4), Vector2i(5, 6), Vector2i(7, 9)]
const SECONDS_PER_WORD := 1.5
const WINS_PER_STEP := 3

enum Selection { IGNORED, CONTINUE, CORRECT, INCORRECT }

var results := Results.new(GAME_ID)
var groups := {}
var difficulty := 0
var sequence_length := 0
var streak := 0
var max_length := 0
var sequence := PackedStringArray()
var options := PackedStringArray()
var selected := PackedStringArray()
var started_us := -1
var options_us := -1
var mean_ms := 0.0
var squared_differences := 0.0

func _init(words: Array[Dictionary]) -> void:
	for entry in words:
		if not groups.has(entry.grup):
			groups[entry.grup] = PackedStringArray()
		var group: PackedStringArray = groups[entry.grup]
		group.append(entry.paraula)
		groups[entry.grup] = group

func start(level: int, now_us: int) -> void:
	results.reset()
	difficulty = level
	sequence_length = RANGES[level].x
	streak = 0
	max_length = 0
	started_us = now_us
	options_us = -1
	mean_ms = 0.0
	squared_differences = 0.0

func next_round() -> void:
	options_us = -1
	selected.clear()
	sequence.clear()
	var group_order := groups.keys()
	group_order.shuffle()
	var draws := PackedStringArray()
	var distractors := difficulty + 2
	var required := sequence_length + distractors
	var alternatives := PackedStringArray()
	for key in group_order:
		var group: PackedStringArray = groups[key]
		var word := group[randi_range(0, group.size() - 1)]
		if _resembles_draw(word, draws):
			alternatives.append(word)
			continue
		draws.append(word)
		if draws.size() == required:
			break
	if draws.size() < required:
		draws.append_array(alternatives.slice(0, required - draws.size()))
	sequence = draws.slice(0, sequence_length)
	var shuffled := Array(draws)
	shuffled.shuffle()
	options = PackedStringArray(shuffled)

func _resembles_draw(word: String, draws: PackedStringArray) -> bool:
	var normalized := word.to_lower()
	for drawn in draws:
		var other := drawn.to_lower()
		if maxf(normalized.similarity(other), other.similarity(normalized)) >= 0.65:
			return true
	return false

func options_shown(now_us: int) -> void:
	options_us = now_us

func choose(index: int, now_us: int) -> Selection:
	if options_us < 0 or results.finished or index < 0 or index >= options.size() or selected.has(options[index]):
		return Selection.IGNORED
	var matches := options[index] == sequence[selected.size()]
	selected.append(options[index])
	if matches and selected.size() < sequence.size():
		return Selection.CONTINUE

	var elapsed := maxf(0.0, (now_us - options_us) / 1000.0)
	options_us = -1
	results.round_finished(matches)
	var difference := elapsed - mean_ms
	mean_ms += difference / total()
	squared_differences += difference * (elapsed - mean_ms)
	if not matches:
		streak = 0
		return Selection.INCORRECT
	max_length = maxi(max_length, sequence.size())
	streak += 1
	if streak == WINS_PER_STEP:
		sequence_length = mini(sequence_length + 1, RANGES[difficulty].y)
		streak = 0
	return Selection.CORRECT

func total() -> int:
	return results.correct + results.incorrect

func score() -> int:
	return results.correct * 10

func finish(now_us: int) -> bool:
	return results.finish_session(score(), {
		"total": total(),
		"max_sequence_length": max_length,
		"mean_ms": mean_ms,
		"stddev_ms": sqrt(maxf(0.0, squared_differences / maxi(1, total()))),
		"duration_ms": maxf(0.0, (now_us - started_us) / 1000.0)
	}, {"difficulty": LEVELS[difficulty], "presentation_seconds": SECONDS_PER_WORD})
