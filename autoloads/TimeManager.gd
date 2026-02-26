## TimeManager.gd — Autoload
## Drives the in-game clock and enforces skill/event time gates.
##
## One full day cycle = DAY_LENGTH_SECONDS real seconds (default 20 min).
## time_of_day is a normalized float 0.0–1.0 (0.0 = midnight, 0.25 = 06:00).
## game_days increments each time time_of_day wraps past 1.0.
##
## TIME GATES: any system can register a minimum game_days requirement
## for a skill or story event; is_time_gate_open() checks it on demand.
##
## SIGNALS OUT → WorldEnvironment (sky/lighting), UI clock, skill tree gate checks.
## PAUSE/RESUME → called by dialogue system, cutscenes, menus.
extends Node


# ── Config ────────────────────────────────────────────────────────────────────
const DAY_LENGTH_SECONDS: float = 1200.0   # 20 real minutes = 1 in-game day
const HOURS_PER_DAY:      int   = 24
const GAME_START_TIME:    float = 0.25     # start at 06:00 (morning of day 0)


# ── Signals ───────────────────────────────────────────────────────────────────
signal day_changed(day: int)
signal hour_changed(hour: int)           # fires once per in-game hour
signal time_updated(normalized: float)  # fires every frame — for smooth sky shader


# ── State ─────────────────────────────────────────────────────────────────────
var game_days:   int   = 0
var time_of_day: float = GAME_START_TIME   # 0.0–1.0
var is_paused:   bool  = false
var _last_hour:  int   = -1


# ── Time gate registry ─────────────────────────────────────────────────────────
# Maps an ID string → minimum game_days required before the gate is open.
# Examples:
#   "t2_tree_open"          → 10   (T2 skill tree released after 10 days)
#   "third_friend_appears"  → 25   (story event gated behind elapsed time)
var _time_gates: Dictionary = {}


# ── _process ──────────────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	if is_paused:
		return

	time_of_day += delta / DAY_LENGTH_SECONDS

	if time_of_day >= 1.0:
		time_of_day -= 1.0
		game_days += 1
		day_changed.emit(game_days)

	var current_hour: int = get_hour()
	if current_hour != _last_hour:
		_last_hour = current_hour
		hour_changed.emit(current_hour)

	time_updated.emit(time_of_day)


# ── Time helpers ──────────────────────────────────────────────────────────────
func get_hour() -> int:
	return int(time_of_day * HOURS_PER_DAY)


func get_minute() -> int:
	return int(time_of_day * HOURS_PER_DAY * 60.0) % 60


## Returns true between 06:00 and 19:59.
func is_daytime() -> bool:
	var h: int = get_hour()
	return h >= 6 and h < 20


## Human-readable clock string for UI/debug: "Day 3  14:23"
func get_time_string() -> String:
	return "Day %d  %02d:%02d" % [game_days, get_hour(), get_minute()]


## Total elapsed in-game hours since start (for fine-grained gate checks).
func get_total_hours() -> float:
	return (float(game_days) + time_of_day) * float(HOURS_PER_DAY)


# ── Time gates ────────────────────────────────────────────────────────────────
## Register a minimum day count before id is considered open.
## Call this during zone loading or system _ready().
func register_time_gate(id: String, required_days: int) -> void:
	_time_gates[id] = required_days


## Returns true if no gate is registered for id, or the day requirement is met.
func is_time_gate_open(id: String) -> bool:
	if not id in _time_gates:
		return true
	return game_days >= _time_gates[id]


## Days remaining until a gate opens (0 if already open).
func days_until_gate(id: String) -> int:
	if is_time_gate_open(id):
		return 0
	return _time_gates[id] - game_days


# ── Pause / Resume ────────────────────────────────────────────────────────────
## Freeze the clock (dialogue, cutscenes, pause menu).
func pause_time() -> void:
	is_paused = true


## Resume the clock.
func resume_time() -> void:
	is_paused = false


# ── Serialization ─────────────────────────────────────────────────────────────
func serialize() -> Dictionary:
	return {
		"game_days":   game_days,
		"time_of_day": time_of_day,
		"_time_gates": _time_gates.duplicate(),
	}


func deserialize(data: Dictionary) -> void:
	game_days   = data.get("game_days",   0)
	time_of_day = data.get("time_of_day", GAME_START_TIME)
	_time_gates = data.get("_time_gates", {})
	_last_hour  = -1   # force hour_changed signal on next frame
