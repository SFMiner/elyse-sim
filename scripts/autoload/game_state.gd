extends Node
## Holds the case state for the running game. Logic lives in the RefCounted classes it builds.

signal lesson_changed

var lesson: LessonProfile
var patient: PatientProfile
var board: EvidenceBoard
var journal: Journal
var messages: DoctorMessages


func _ready() -> void:
	lesson = LessonProfile.load_from()
	patient = PatientProfile.load_from()
	board = EvidenceBoard.new()
	board.load_claims()
	board.set_evidence(patient.evidence_items())
	journal = Journal.new()
	journal.generate(patient.journal_seed())
	messages = DoctorMessages.load_from()
	var env_id: String = LessonProfile.env_lesson(SkHost.is_web())
	if env_id != "":
		lesson.set_lesson(env_id)
	lesson.apply_query(SkHost.query_string())
	board.apply_doctor_messages(lesson)


func set_lesson(id: String) -> void:
	if lesson.set_lesson(id):
		board.apply_doctor_messages(lesson)
		lesson_changed.emit()
