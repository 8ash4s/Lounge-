## DialogueManager.gd
## Drives the silent-protagonist dialogue system.
## The boy never has written lines — he acts through CHOICES only.
## NPCs and party members speak.  The player picks from a list of responses
## that push the personality score and/or set consequence flags.
##
## Dialogue data is stored in JSON under res://resources/dialogue/<id>.json
## Format:
## {
##   "speaker": "NPC Name",        — empty string = player-choice node
##   "text": "...",                 — empty when speaker = ""
##   "choices": [                  — optional; only on player-choice nodes
##     {
##       "label": "Choice text",
##       "scores": { "empathy": 3 },        — personality deltas
##       "flag": "flag_name",               — optional consequence flag
##       "flag_value": "value",
##       "next": "node_id"
##     }
##   ],
##   "next": "node_id"             — for non-choice nodes
## }
extends Node


# ── Signals ───────────────────────────────────────────────────────────────────
signal dialogue_started(dialogue_id: String)
signal line_advanced(speaker: String, text: String)
signal choices_presented(choices: Array)    # Array of choice Dictionaries
signal choice_made(choice_index: int)
signal dialogue_ended(dialogue_id: String)


# ── State ─────────────────────────────────────────────────────────────────────
var _active_id:   String     = ""
var _nodes:       Dictionary = {}
var _current_key: String     = ""
var _in_dialogue: bool       = false


# ── Public API ────────────────────────────────────────────────────────────────
## Load and start a dialogue file from res://resources/dialogue/<dialogue_id>.json
func start(dialogue_id: String, start_node: String = "start") -> void:
	if _in_dialogue:
		push_warning("DialogueManager: already in dialogue '%s'." % _active_id)
		return

	var path: String = "res://resources/dialogue/%s.json" % dialogue_id
	if not FileAccess.file_exists(path):
		push_error("DialogueManager: dialogue file not found: %s" % path)
		return

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var json:  JSON      = JSON.new()
	var err:   int       = json.parse(file.get_as_text())
	file.close()

	if err != OK:
		push_error("DialogueManager: JSON parse error in '%s': %s" % [path, json.get_error_message()])
		return

	_nodes       = json.get_data()
	_active_id   = dialogue_id
	_current_key = start_node
	_in_dialogue = true
	TimeManager.pause_time()
	dialogue_started.emit(dialogue_id)
	_advance()


## Called by the UI to pick a choice when choices_presented is emitted.
func select_choice(index: int) -> void:
	if not _in_dialogue:
		return
	var node: Dictionary = _nodes.get(_current_key, {})
	var choices: Array   = node.get("choices", [])
	if index < 0 or index >= choices.size():
		push_error("DialogueManager: choice %d out of range." % index)
		return

	var choice: Dictionary = choices[index]
	choice_made.emit(index)

	# Apply personality scores.
	var scores: Dictionary = choice.get("scores", {})
	for axis: String in scores:
		PlayerProfile.add_personality_score(axis, scores[axis])

	# Apply consequence flag if present.
	if choice.has("flag") and choice.has("flag_value"):
		PlayerProfile.set_flag(choice["flag"], choice["flag_value"])

	_current_key = choice.get("next", "end")
	_advance()


## Advance through non-choice nodes.
func advance() -> void:
	if not _in_dialogue:
		return
	var node: Dictionary = _nodes.get(_current_key, {})
	if not node.get("choices", []).is_empty():
		return   # must use select_choice for choice nodes
	_current_key = node.get("next", "end")
	_advance()


# ── Internal ──────────────────────────────────────────────────────────────────
func _advance() -> void:
	if _current_key == "end" or not _current_key in _nodes:
		_end()
		return

	var node: Dictionary = _nodes[_current_key]
	var speaker: String  = node.get("speaker", "")
	var text:    String  = node.get("text",    "")
	var choices: Array   = node.get("choices", [])

	if not choices.is_empty():
		# Player-choice node — present options; do not auto-advance.
		choices_presented.emit(choices)
	else:
		line_advanced.emit(speaker, text)


func _end() -> void:
	_in_dialogue = false
	TimeManager.resume_time()
	var id: String = _active_id
	_active_id   = ""
	_nodes       = {}
	_current_key = ""
	dialogue_ended.emit(id)


func is_in_dialogue() -> bool:
	return _in_dialogue
