## PrologueScorer.gd
## Node attached to the prologue school scene.
## Every in-scene interaction that should affect a personality axis calls
## score(axis, amount) on this node.  At prologue end, finalize() derives
## which two students became friends (highest total interaction scores).
##
## STUDENT POOL (30 names — the top 2 by interaction score join the party).
## Scores accumulate through: class answers, dialogue choices, who the player
## approaches, tone of responses, solo vs. group play.
extends Node


# ── Signals ───────────────────────────────────────────────────────────────────
signal prologue_finalized(friend_one: String, friend_two: String)


# ── Student pool (30 names) ───────────────────────────────────────────────────
const STUDENT_POOL: Array[String] = [
	"Aiden", "Sable", "Revi", "Cass", "Theo", "Luma", "Oryn", "Vesper",
	"Zael", "Mira", "Cobalt", "Tess", "Fenn", "Lyric", "Rowan", "Seren",
	"Dax", "Petra", "Kael", "Nix", "Hale", "Zuri", "Crispin", "Ember",
	"Talon", "Sylvie", "Corvin", "Bram", "Indigo", "Wren",
]


# ── Interaction tracking ──────────────────────────────────────────────────────
# student_id → cumulative interaction score (quality + frequency + warmth).
var _student_scores: Dictionary = {}

# Track earliest interaction index per student for tie-breaking.
var _first_contact_index: Dictionary = {}
var _interaction_counter: int = 0


# ── Personality ───────────────────────────────────────────────────────────────
## Called by any prologue event that affects a personality axis.
## axis must be one of the 7 keys in PlayerProfile.personality.
## amount: positive (good answer, warm tone) or negative (ignored, terse).
func score(axis: String, amount: int) -> void:
	PlayerProfile.add_personality_score(axis, amount)


# ── Student interaction ───────────────────────────────────────────────────────
## Record that the player interacted with a named student.
## quality: 1 (glance / passing), 2 (conversation), 3 (deep / meaningful).
## warmth: -1 (cold/hostile), 0 (neutral), 1 (warm/supportive).
func interact_with(student_id: String, quality: int = 1, warmth: int = 0) -> void:
	if not student_id in _student_scores:
		_student_scores[student_id] = 0
		_first_contact_index[student_id] = _interaction_counter

	var points: int = quality + warmth
	_student_scores[student_id] += points
	_interaction_counter += 1

	# Mirror warmth into empathy / authority personality axes.
	if warmth > 0:
		score("empathy", 2)
		score("social", 1)
	elif warmth < 0:
		score("authority", 1)
	else:
		score("social", 1)


# ── Finalization ──────────────────────────────────────────────────────────────
## Called when the prologue ends (player enters the lunch area / Ithicar gate).
## Determines the two friends, registers them in PlayerProfile, then fires
## prologue_finalized so PowerDeriver can run.
func finalize() -> void:
	# Sort by score descending; ties broken by earliest interaction.
	var sorted_students: Array = _student_scores.keys()
	sorted_students.sort_custom(func(a: String, b: String) -> bool:
		var sa: int = _student_scores[a]
		var sb: int = _student_scores[b]
		if sa != sb:
			return sa > sb
		# Tie — earlier first contact wins.
		return _first_contact_index.get(a, 9999) < _first_contact_index.get(b, 9999)
	)

	var friend_one: String = sorted_students[0] if sorted_students.size() > 0 else "Aiden"
	var friend_two: String = sorted_students[1] if sorted_students.size() > 1 else "Sable"

	# Register in party: Boy is always index 0.
	PlayerProfile.add_party_member("boy")
	PlayerProfile.add_party_member(friend_one)
	PlayerProfile.add_party_member(friend_two)

	GameState.set_act(GameState.ACT_ITHICAR)
	prologue_finalized.emit(friend_one, friend_two)
