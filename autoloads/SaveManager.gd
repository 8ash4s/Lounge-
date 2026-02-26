## SaveManager.gd — Autoload
## Serializes / deserializes the full game state to JSON.
## All Autoloads implement serialize() and deserialize() for this system.
## Save files live in user://saves/save_<slot>.json
extends Node


const SAVE_DIR:  String = "user://saves/"
const SAVE_EXT:  String = ".json"
const MAX_SLOTS: int    = 3


# ── Signals ───────────────────────────────────────────────────────────────────
signal game_saved(slot: int)
signal game_loaded(slot: int)
signal save_failed(reason: String)


# ── Save ──────────────────────────────────────────────────────────────────────
func save(slot: int = 0) -> void:
	if slot < 0 or slot >= MAX_SLOTS:
		save_failed.emit("Invalid save slot %d." % slot)
		return

	_ensure_dir()
	var data: Dictionary = {
		"save_version":   1,
		"timestamp":      Time.get_datetime_string_from_system(),
		"GameState":      GameState.serialize(),
		"PlayerProfile":  PlayerProfile.serialize(),
		"TimeManager":    TimeManager.serialize(),
		"EconomyManager": EconomyManager.serialize(),
		"QuestManager":   QuestManager.serialize(),
	}

	var path: String = SAVE_DIR + "save_%d" % slot + SAVE_EXT
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		save_failed.emit("Could not open '%s' for writing." % path)
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	game_saved.emit(slot)


# ── Load ──────────────────────────────────────────────────────────────────────
func load_game(slot: int = 0) -> bool:
	var path: String = SAVE_DIR + "save_%d" % slot + SAVE_EXT
	if not FileAccess.file_exists(path):
		save_failed.emit("No save file in slot %d." % slot)
		return false

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var json:  JSON      = JSON.new()
	var err:   int       = json.parse(file.get_as_text())
	file.close()

	if err != OK:
		save_failed.emit("Corrupt save in slot %d." % slot)
		return false

	var data: Dictionary = json.get_data()
	GameState.deserialize(data.get("GameState",      {}))
	PlayerProfile.deserialize(data.get("PlayerProfile",  {}))
	TimeManager.deserialize(data.get("TimeManager",    {}))
	EconomyManager.deserialize(data.get("EconomyManager", {}))
	QuestManager.deserialize(data.get("QuestManager",   {}))

	game_loaded.emit(slot)
	SceneManager.travel_to(GameState.current_zone)
	return true


# ── Helpers ───────────────────────────────────────────────────────────────────
func save_exists(slot: int) -> bool:
	return FileAccess.file_exists(SAVE_DIR + "save_%d" % slot + SAVE_EXT)


func get_save_meta(slot: int) -> Dictionary:
	var path: String = SAVE_DIR + "save_%d" % slot + SAVE_EXT
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var json:  JSON      = JSON.new()
	json.parse(file.get_as_text())
	file.close()
	var data: Dictionary = json.get_data()
	return {
		"timestamp": data.get("timestamp", ""),
		"zone":      data.get("GameState", {}).get("current_zone", ""),
		"act":       data.get("GameState", {}).get("current_act",  0),
	}


func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)
