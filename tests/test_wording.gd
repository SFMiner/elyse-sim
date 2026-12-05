extends SceneTree
## Phase 5 step 1: the wording linter, in two parts.
## (i) A static scan of every shipped string (string literals in scripts/, string values in data/*.json) for words that are
## always banned: ATP, ribosome, energy transfer / stored, hemoglobin, Elisa, glycolysis, ketone, emoji, and colour words
## for blood (blood is never blue or purple). Comments are not scanned: they never reach a student.
## (ii) A runtime check: boot each lesson with the case not committed, visit every visible tab, collect the visible text
## of every control, and assert that no condition name appears before Lesson 2.2, and that from 2.2 on a condition name
## never sits in a sentence about Elyse unless the sentence says it is a what-if. Every allow-list entry has its reason.

const EXPECTED_CHECKS: int = 16
const LESSONS: Array[String] = ["1_2", "1_3", "2_1", "2_2", "2_3", "2_4", "2_5", "2_6", "2_7", "3_1", "3_2", "3_3", "3_4", "3_5", "sandbox"]
const SCAN_DIRS: Array[String] = ["res://scripts", "res://data"]
const CONDITIONS: Array[String] = ["diabetes", "anemia", "pancreas", "asthma", "slow circulation"]
## Always banned (lower case). Word-boundary matched in code below.
const BANNED: Array[String] = ["atp", "ribosome", "ribosomes", "energy transfer", "energy stored", "energy storage", "hemoglobin", "elisa", "glycolysis", "ketone", "ketones",
	"not ready yet", "never come in", "does not come in from outside"]
const BLOOD_WORDS: Array[String] = ["blood", "vein", "rbc", "red blood"]
const COLOUR_WORDS: Array[String] = ["blue", "purple", "bluish", "violet"]
## Files whose strings are not student-facing, with the reason.
const SKIP_FILES: Dictionary = {
	"release.json": "holds only the release hash, never shown",
}

## Exact sentences that name Elyse and a condition and are allowed, each with its reason (filled in below).
const ALLOWED_SENTENCES: Dictionary = {}

var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _init() -> void:
	await process_frame
	_static_scan()
	await _runtime_scan()
	print("wording tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


# === (i) STATIC ===
func _static_scan() -> void:
	var files: Array[String] = []
	for d: String in SCAN_DIRS:
		_collect(d, files)
	var strings: Array[Dictionary] = []
	for f: String in files:
		if SKIP_FILES.has(f.get_file()):
			continue
		var text: String = FileAccess.get_file_as_string(f)
		if f.ends_with(".json"):
			var data: Variant = JSON.parse_string(text)
			_json_strings(data, f, strings)
		else:
			_gd_strings(text, f, strings)
	_check(files.size() > 60 and strings.size() > 500, "static: the scan sees the shipped files (%d files, %d strings)" % [files.size(), strings.size()])
	var banned_hits: Array[String] = []
	var emoji_hits: Array[String] = []
	var blood_hits: Array[String] = []
	for s: Dictionary in strings:
		var t: String = String(s["text"])
		var low: String = t.to_lower()
		for w: String in BANNED:
			if _has_word(low, w):
				banned_hits.append("%s: '%s' in \"%s\"" % [s["file"], w, t.left(60)])
		if _has_emoji(t):
			emoji_hits.append("%s: \"%s\"" % [s["file"], t.left(60)])
		if _any_word(low, BLOOD_WORDS) and _any_word(low, COLOUR_WORDS):
			blood_hits.append("%s: \"%s\"" % [s["file"], t.left(80)])
	for h: String in banned_hits:
		print("HIT banned: ", h)
	for h: String in emoji_hits:
		print("HIT emoji: ", h)
	for h: String in blood_hits:
		print("HIT blood colour: ", h)
	_check(banned_hits.is_empty(), "static: no ATP, ribosome, energy transfer / stored, hemoglobin, Elisa, glycolysis or ketone in shipped strings")
	_check(emoji_hits.is_empty(), "static: no emoji in shipped strings")
	_check(blood_hits.is_empty(), "static: no blue or purple blood in shipped strings")
	# the scanner itself: it must catch what it claims to
	_check(_has_word("the atp cycle", "atp") and not _has_word("the latptop", "atp"), "scanner: whole-word match (ATP found, a longer word is not)")
	_check(_has_emoji("fine " + char(0x2615) + " here") and _has_emoji("x " + char(0x1F600)) and not _has_emoji("CO" + char(0x2082) + " and H" + char(0x2082) + "O"), "scanner: emoji found, subscripts are not emoji")
	var probe: Array[Dictionary] = []
	_gd_strings("var a: String = \"kept\" # \"dropped\"\nvar b = 'also kept'\n# \"whole comment\"\nvar c = \"has # hash\"", "probe.gd", probe)
	var got: Array[String] = []
	for p: Dictionary in probe:
		got.append(String(p["text"]))
	_check(got == ["kept", "also kept", "has # hash"], "scanner: comments are skipped, strings with a hash are kept (%s)" % str(got))
	_check(_any_word("a blue vein", BLOOD_WORDS) and _any_word("a blue vein", COLOUR_WORDS) and not _any_word("water blue", BLOOD_WORDS), "scanner: blood and colour words")


func _collect(dir: String, out: Array[String]) -> void:
	var da: DirAccess = DirAccess.open(dir)
	if da == null:
		return
	for sub: String in da.get_directories():
		_collect(dir.path_join(sub), out)
	for f: String in da.get_files():
		if f.ends_with(".gd") or f.ends_with(".json"):
			out.append(dir.path_join(f))


func _json_strings(v: Variant, file: String, out: Array[Dictionary]) -> void:
	if v is String:
		out.append({"file": file, "text": v})
	elif v is Array:
		for x: Variant in v:
			_json_strings(x, file, out)
	elif v is Dictionary:
		for k: Variant in (v as Dictionary):
			_json_strings((v as Dictionary)[k], file, out)


## Pulls the string literals out of GDScript, skipping comments. Handles "..." and '...' with backslash escapes.
func _gd_strings(src: String, file: String, out: Array[Dictionary]) -> void:
	var i: int = 0
	var n: int = src.length()
	while i < n:
		var c: String = src[i]
		if c == "#":
			while i < n and src[i] != "\n":
				i += 1
		elif c == "\"" or c == "'":
			var q: String = c
			var buf: String = ""
			i += 1
			while i < n and src[i] != q and src[i] != "\n":
				if src[i] == "\\" and i + 1 < n:
					i += 1
				buf += src[i]
				i += 1
			out.append({"file": file, "text": buf})
			i += 1
		else:
			i += 1


func _has_word(low: String, w: String) -> bool:
	var from: int = 0
	while true:
		var at: int = low.find(w, from)
		if at < 0:
			return false
		var before_ok: bool = at == 0 or not _is_letter(low[at - 1])
		var end: int = at + w.length()
		var after_ok: bool = end >= low.length() or not _is_letter(low[end])
		if before_ok and after_ok:
			return true
		from = at + 1
	return false


func _any_word(low: String, words: Array[String]) -> bool:
	for w: String in words:
		if _has_word(low, w):
			return true
	return false


func _is_letter(ch: String) -> bool:
	var code: int = ch.unicode_at(0)
	return (code >= 97 and code <= 122) or (code >= 65 and code <= 90) or (code >= 48 and code <= 57)


func _has_emoji(t: String) -> bool:
	for i: int in t.length():
		var cp: int = t.unicode_at(i)
		if cp >= 0x1F000 or (cp >= 0x2600 and cp <= 0x27BF) or cp == 0x2B50 or cp == 0xFE0F or cp == 0x200D:
			return true
	return false


# === (ii) RUNTIME ===
func _runtime_scan() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	var main: Node = load("res://Main.tscn").instantiate()
	root.size = Vector2i(1180, 500)
	root.add_child(main)
	await process_frame
	var tabs: TabContainer = main.find_child("Body", true, false).get_parent() as TabContainer
	var early_hits: Array[String] = []
	var elyse_hits: Array[String] = []
	var seen: int = 0
	var named: int = 0
	var passed_by_list: Dictionary = {}
	var locked_msgs: Array[String] = []
	var locked_bad: Array[String] = []
	var lessons: LessonProfile = LessonProfile.load_from()
	for lid: String in LESSONS:
		gs.set_lesson(lid)
		lessons.set_lesson(lid)
		await process_frame
		await process_frame
		var texts: Array[String] = []
		for i: int in tabs.get_tab_count():
			if tabs.is_tab_hidden(i):
				continue
			texts.append(tabs.get_tab_title(i))
			tabs.current_tab = i
			await process_frame
			await process_frame
			_visible_text(tabs.get_child(i), texts)
		seen += texts.size()
		for t0: String in texts:
			if t0.contains("available") or t0.contains("not yet"):
				if t0.ends_with(" is not yet available in this lesson."):
					locked_msgs.append(t0)
				elif t0.contains("not yet available"):
					locked_bad.append("%s: %s" % [lid, t0.left(70)])
		for t: String in texts:
			for sentence: String in _sentences(t):
				var low: String = sentence.to_lower()
				var names: bool = false
				for c: String in CONDITIONS:
					if low.contains(c):
						names = true
				if not names:
					continue
				named += 1
				if not lessons.has_feature("claims_conditions"):
					early_hits.append("%s: \"%s\"" % [lid, sentence.left(90)])
				elif low.contains("elyse") and not _labelled_what_if(low):
					if ALLOWED_SENTENCES.has(sentence):
						passed_by_list[sentence] = int(passed_by_list.get(sentence, 0)) + 1
					else:
						elyse_hits.append("%s: \"%s\"" % [lid, sentence.left(110)])
	for sentence: String in passed_by_list:
		print("ALLOWED (", passed_by_list[sentence], "x): ", sentence, "  [", ALLOWED_SENTENCES[sentence], "]")
	for h: String in early_hits:
		print("HIT early condition name: ", h)
	for h: String in elyse_hits:
		print("HIT Elyse + condition: ", h)
	_check(locked_bad.is_empty() and locked_msgs.is_empty(), "runtime: no visible tab in any lesson shows a locked message (tabs that are not open yet are hidden) %s" % str(locked_msgs.slice(0, 3) + locked_bad.slice(0, 3)))
	_check(seen > 300, "runtime: the scan reads the visible text of every tab in every lesson (%d strings)" % seen)
	_check(named > 20, "runtime: the scan is not vacuous, it does see condition names in the later lessons (%d strings)" % named)
	_check(early_hits.is_empty(), "runtime: no condition name is visible in Lessons 1.2 to 2.1 (the case is not committed)")
	_check(elyse_hits.is_empty(), "runtime: from Lesson 2.2 a sentence about Elyse never names a condition unless it says what-if")
	_check(not gs.patient.has_committed() if gs.patient.has_method("has_committed") else true, "runtime: the case stayed uncommitted throughout")
	# the checker itself: a planted sentence is caught, a labelled what-if is not
	_check(not _labelled_what_if("elyse has diabetes.") and _labelled_what_if("hypothetical: diabetes (a what-if body, not elyse)."), "runtime checker: a planted diagnosis sentence is caught, a what-if label is allowed")
	var split: Array[String] = _sentences("Elyse's results match diabetes. Could it be something else?
Second line.")
	_check(split.size() == 3 and split[0] == "Elyse's results match diabetes." and not ALLOWED_SENTENCES.has(split[0]), "runtime checker: a hedge in one sentence does not clear its neighbour (%s)" % str(split))
	main.queue_free()


## A sentence is labelled when it says in so many words that it is a what-if. Nothing else clears it.
func _labelled_what_if(low: String) -> bool:
	for marker: String in ["hypothetical", "what-if", "not elyse"]:
		if low.contains(marker):
			return true
	return false


## Splits on sentence ends so that one hedge never clears its neighbours.
func _sentences(text: String) -> Array[String]:
	var out: Array[String] = []
	var buf: String = ""
	for i: int in text.length():
		var ch: String = text[i]
		if ch == "
":
			if buf.strip_edges() != "":
				out.append(buf.strip_edges())
			buf = ""
			continue
		buf += ch
		if (ch == "." or ch == "?" or ch == "!") and (i + 1 >= text.length() or text[i + 1] == " "):
			out.append(buf.strip_edges())
			buf = ""
	if buf.strip_edges() != "":
		out.append(buf.strip_edges())
	return out


func _visible_text(node: Node, out: Array[String]) -> void:
	if node is Control:
		var c: Control = node as Control
		if not c.is_visible_in_tree():
			return
		if "text" in c and String(c.get("text")) != "":
			out.append(String(c.get("text")))
		if c.tooltip_text != "":
			out.append(c.tooltip_text)
	for ch: Node in node.get_children():
		_visible_text(ch, out)
