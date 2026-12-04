# Elyse sim: PLAN Phase 1d (diagnosis safeguard: release code plus earned progress)

For review before building. Sean's decision: "release code + earned progress". Recommended as a small phase ahead of Phase 2, because Phase 2 builds the membrane view and the Lab Report surfaces this must gate.

## 1. Facts checked
- **HashingContext works in the 4.7.2 adv lean template** (probe in Chrome): SHA-256 of "abc" came back `ba7816bf...15ad`, correct, and `String.sha256_text()` matches. **`Crypto` is stripped** ("not available when the mbedtls module is disabled"), so we use HashingContext/`sha256_text` only.
- **Registry:** sims-site SPEC §5 says the live registry is server-only (decided 2026-10-03); `SFMiner/game-sim-server` holds only the schema and a fixture registry, and that repo is **private** on GitHub. So the plain code is not exposed by the repo, if the fixture uses a placeholder. Two exposures remain, both inherent: the hidden `/games/elyse/teachers` form shows the value to anyone who has that address (SPEC: "out of sight, not secret"), and any link carrying `release=...` shows it in the iframe address to whoever opens that link. This `elyse-sim` repo is **public**, so it may hold only the hash. Decision needed from you or Sean: nothing blocks, but confirm that "teacher form address is not secret" is acceptable for this setting.
- Class-setting `choice` values: letters, digits, `_`, `-`, at most 32 characters (SPEC §5). So the code is 12 to 32 characters from that set.

## 2. Pieces
- `data/release.json`: `{"algo": "sha256", "prefix": "elyse-release|", "hash": "<hex>"}`. Check: `(prefix + code).sha256_text() == hash`. No plain value anywhere.
- `tools/make_release_code.py` (not exported; the presets exclude `tools/*`): generates 20 random characters with `secrets`, writes only the hash to `data/release.json`, prints the plain code once to the terminal for Sean to paste into the registry. Never writes the code to a file.
- `scripts/case/case_gate.gd` (`CaseGate`, RefCounted): `evaluate(lesson_id, release_code, progress, projection) -> {open: bool, reason: "ok"|"locked", missing: Array[String]}`.
  - No code, or a wrong code: `locked`, reason text is the same for both ("Elyse's results are released by your teacher."), so a wrong guess learns nothing.
  - Right code, projection mode: open, no progress check (fallback for lost save or switched device).
  - Right code, no projection: open only when progress is complete; otherwise `locked` with `missing` listing the steps in neutral wording, e.g. "Finish sorting the evidence (Lesson 1.3)", "Open all four possible-condition cards (Lesson 2.2): 2 of 4", "Run a standard test for each of the four profiles (Lesson 2.4): 3 of 4". No condition is named as an answer.
  - Applies to every lesson at or after 2_7 and to `sandbox`. Lessons before 2_7 never show the case results regardless of code (existing behaviour).
- `scripts/case/progress_store.gd` (`ProgressStore`): `user://progress.json` `{sort_done, conditions_opened: [ids], compare_runs: [profile ids]}`; methods `mark_sort_done()`, `mark_condition_opened(id)`, `mark_compare_run(profile)`, `is_complete()`, `missing()`. Loaded at boot, saved on every mark. On the web `user://` is per game in browser storage; clearing it or switching device loses progress (that is what the projection fallback is for).
- `LessonProfile`: reads URL `release` (validated against the character rule, stored as `release_code`); adds the `sandbox` lesson id (all generic features on, case results still gated).
- Hooks that record progress: evidence sort reaching correct order (existing `EvidenceBoard.is_sort_correct`); an "Open" button on each of the four 2.2 condition cards (new, keyboard reachable); each "Run standard test" in the 2.4 comparison view for the four hypothetical profiles (the view itself arrives with the standard-test phase; Phase 1d adds the recording call and a test through `TrialRunner`).

## 3. What the gate covers
Everything that shows Elyse's case results: `PatientProfile.lab_report()`, the rule-out grid filled with Elyse's data, `can_show_membrane_view` (now also requires gate open), `view_profile` returning the diabetes profile, the Dr. Walker 3.4 message, and any 3.x screen showing her results. Sandbox without the code shows every generic tool but nothing from `case_elyse.json`'s locked block. `PatientProfile` takes the gate result as an argument so the locked block stays unreachable in code, not just hidden in UI.

## 4. Tests (`tests/test_gate.gd`, fixture code and hash passed in; production hash untouched)
- Matrix over lessons {2_7, 3_1, 3_5, sandbox} × {no code, wrong code, right code with no progress, right code with partial progress, right code with full progress, projection plus right code, projection plus wrong code}: expected open only for full progress and for projection plus right code; locked cases return a non-empty `missing` only for right code without progress, listing only neutral step text.
- Missing-step text never contains `diabetes`, `anemia`, `pancreas`, `asthma` or "Elyse has".
- Wrong code and no code return identical results (no oracle).
- Lessons before 2_7 are locked even with the right code and full progress.
- `LessonProfile` rejects a malformed `release` value.
- **The plain code is nowhere:** one test tokenizes every text file in the repo (all folders except `.godot/`, `build/`, `.git/`) for runs of `[A-Za-z0-9_-]{12,32}`, hashes each with the production prefix, and compares to `data/release.json`: any match fails. `tests/web/release_check.py` does the same over the bytes of the built `.pck`. This proves the real code is absent without the tests needing to know it.
- ProgressStore: round trip through `user://`, completeness, and recording idempotence.

## 5. Documents
- `docs/registry_settings.json`: adds `{"key": "release", "kind": "choice", "label": "Release code for Elyse's results", "values": ["<SET_BY_SEAN>"]}` and `sandbox` in the `lesson` values.
- `docs/RELEASE_CODE.md`: the yearly steps: run `tools/make_release_code.py`; paste the printed code into the live registry as the single value of `release` (back up the registry first, per sims-site deployment doc); commit the new `data/release.json`; re-export with the Web Release preset; `import-game`; give teachers the new link. Old links then show the locked message.
- README limits: the hash and the case JSON are inside the `.pck`, so this stops guessing and casual skipping, not a determined reverse-engineer; skipping ahead via `lesson=` remains accepted for everything except Elyse's results.

## 6. Acceptance
Editor scan clean; all tests at their expected totals including the new gate matrix and the plain-code scan; release export checks pass (0 placeholder paths, plain code absent); browser smoke test adds: `lesson=2_7` without a code, and with a wrong code, shows the locked message. The open paths (right code, projection) are covered by unit tests, because the production export holds only the real hash and the smoke test must not know the real code. Milestone commit and push together with `PLAN_PHASE2.md`.

## 7. Review decisions (2026-12-04) and build notes
- Approved as designed. Sean's decision recorded: "teacher form address is not secret" is acceptable for `release`, with yearly rotation (`docs/RELEASE_CODE.md`).
- Respiratory overlay changed to deep violet `#4B2E83`; oxygen keeps `#0072B2` (`docs/STYLE.md`).
- **Known gap, not a bug:** the 2.4 comparison "Run standard test" view arrives in a later phase, so the third earned step cannot be completed yet. Until then only projection plus the right code opens the case. `GameState.record_compare_run` is in place; add a test through the real view when it exists (README checklist).
- **Dr. Walker 3.4 message:** shown to every student at 3.4 and later, with or without the case, because its text names no result and 3.x must not strand a student whose device has no progress. Test: `tests/test_gate.gd`. The 2.7 message is also shown regardless; the Lab Report tab shows the locked text until the gate opens.
- Built: `CaseGate.evaluate(lesson, code, progress, release)` takes the lesson and the release data rather than a bare id, so the tests can pass a fixture hash. Initial `data/release.json` holds the hash of a thrown-away code. Open buttons on the four condition cards record progress; the Lab Report tab lists the neutral missing steps only for a right code.
- The one-off 404 seen in the earlier smoke run was `favicon.ico` (the page asks for it and the harness has none).
