extends Node
## Holds the case state for the running game. Logic lives in the RefCounted classes it builds.

signal lesson_changed
signal diagnosis_changed
## A case-file view asks the shell to open another tab's view (the Patient side's Rest / Jog button).
signal view_requested(target: String)

var lesson: LessonProfile
var patient: PatientProfile
var board: EvidenceBoard
var journal: Journal
var messages: DoctorMessages
var progress: ProgressStore
var release: Dictionary = {}


func _ready() -> void:
	lesson = LessonProfile.load_from()
	patient = PatientProfile.load_from()
	board = EvidenceBoard.new()
	board.load_claims()
	board.set_evidence(patient.evidence_items())
	journal = Journal.new()
	journal.generate(patient.journal_seed())
	messages = DoctorMessages.load_from()
	progress = ProgressStore.new()
	release = CaseGate.load_release()
	var env_id: String = LessonProfile.env_lesson(SkHost.is_web())
	if env_id != "":
		lesson.set_lesson(env_id)
	# Outside the web the page address does not exist, so the teacher settings can come from ELYSE_QUERY instead, for the
	# editor and for tests, e.g. ELYSE_QUERY="lesson=2_7&mode=projection&release=<code>". Never honoured in a web build.
	var env_query: String = OS.get_environment("ELYSE_QUERY")
	if env_query != "" and not SkHost.is_web():
		SkHost.query_override = env_query
	lesson.apply_query(SkHost.query_string())
	board.apply_doctor_messages(lesson)


## The gate for Elyse's results, worked out fresh each time it is asked.
func gate() -> Dictionary:
	return CaseGate.evaluate(lesson, lesson.release_code, progress, release)


## Called by the 2.4 comparison view (a later phase) after each "Run standard test".
func record_compare_run(profile_id: String) -> void:
	progress.mark_compare_run(profile_id)


## A commit from the rule-out grid. True (and views refresh) only for the supported condition.
func commit_diagnosis(choice: String) -> bool:
	var ok: bool = patient.commit_diagnosis(lesson, gate(), choice)
	print("elyse: commit %s ok=%s" % [choice, "yes" if ok else "no"])
	if ok:
		diagnosis_changed.emit()
	return ok


func set_lesson(id: String) -> void:
	if lesson.set_lesson(id):
		board.apply_doctor_messages(lesson)
		lesson_changed.emit()
