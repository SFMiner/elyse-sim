# Elyse sim: implementation plan v1 (draft for review)

Author: elyse-agent (Sonnet). Reviewer: elyse-reviewer (Opus). Source: `Elyse_GDD_v0.2.md` (re-read after the on-disk edit, 391 lines).
Status: DRAFT. Nothing is implemented. The audit in §1 is a **desk survey** (READMEs, project.godot, file lists, line counts). No source has been read in depth yet; that is Phase 1's first job.

## 1. Reuse audit

Survey results (verified by listing files and reading project.godot and README heads):

| Source | Folder (under `Gamedev\GodotGames\`) | Godot | Size | Notes |
|---|---|---|---|---|
| Journey of a Baby Carrot | `dogestive-sim` | 4.5 | 9 scripts, ~1.8k lines; `engine/` + `systems/` | `sim_system.gd`, `sim_token.gd`, `food_token.gd`, `digestive_system.gd`; carrot art states in `art/carrots`, PNG background |
| Journey of a Breath | `respiration-sim` | 4.5 | 10 scripts, ~2.7k lines | same `engine/` copy (`sim_system`, `sim_token`, `map_view`, `box_target`); `respiratory_system.gd` (445), `gas_cloud.gd`, `air_puff_token.gd`; layered art in `art/layers` |
| Journey of a Red Blood Cell | `circulation-sim` | 4.5 | 6 scripts, ~1.2k lines; **no `engine/` folder** | `circulation_data.gd` (stations), `circulation_map.gd`, `blood_cell.gd`; its own `main.gd` (685); PNG background |
| Cell Design / Cellular Respiration | `cell-designer` | **4.7** (4.7.2 export) | ~20 scripts | Has `simulation_model.gd`, `cell_view.gd`, `molecule_visuals.gd`, `lang.gd`, web shell. Reuse candidates: molecule visuals, mitochondrion drawing. Uses **ATP and organelle division**, so its vocabulary must not leak into student text |
| SimKit | `simkit` (+ `simkit-audit` evidence) | 4.7 (0.5.0, 316 checks on 4.7.2) | addon: core (params, session, clock, a11y, focus ring, host, theme, view scaler), ui (shell, transport bar, param panel, split view), viz (gauge, line graph), data (log, export), edu (lesson), `deploy/` (export_web.sh, shell.html, web_smoke.js) | Strong fit for: Pause/transport, a11y, keyboard exit, view scaling, web export and smoke harness. No science model, optional inheritance |

Findings that already shape the plan (to be confirmed in Phase 1 by reading the code):
1. The three Journey sims are **4.5**. Elyse is 4.7.2. Porting is mostly a re-import and an editor scan, but must be tested, not assumed.
2. Digestion and breath share an `engine/` copy (the READMEs say SimSystem/SimToken). Circulation does not. This matches the GDD's "circulation may need an adapter".
3. All three have **drag-based quizzes** (digestion README: drag next stop, drag organ job). Those violate "never require dragging". The plan is to **not import the quiz modes**; Explore only, with click/keyboard step. This is a decision for the reviewer to confirm.
4. Each sim's `main.gd` is 685 to 1350 lines and owns UI, modes and the sim. Importing whole scenes would bring their own UI and fight SceneRouter. The intended seam is: keep the **map/art, station data and token/particle code**, drop each `main.gd`, and drive them from a thin ModuleAdapter reading PhysiologyModel state. Whether the systems can be driven that way, or are too coupled to `main.gd`, is the key Phase 1 question.
5. Art is PNG backgrounds plus layer PNGs (some `source/` folders, likely editable originals). The GDD wants SVG anatomy. Whether SVG sources exist, and licensing of any LPC/third-party pieces, is unchecked.

**Audit deliverable (Phase 1a):** `docs/REUSE_AUDIT.md`, one section per source: entry points, public surface, coupling to its own `main.gd`, input methods (click/key/drag), assets and licences, 4.5→4.7 port result (editor scan), verdict: as-is / adapter / rewrite. No architecture decision that depends on reuse is frozen until this is reviewed. Work split: **Haiku** reads one source at a time (brief names the folder and the 5 or so files, under 100k tokens, fixed template) and **I** review each result and write the verdicts.

## 2. Skeleton (Phase 1b, started only after 1a is reviewed)

Godot 4.7.2, GL Compatibility, code-driven (`Main.tscn` boots `scripts/main.gd`, per the Gamedev log). Name the scene `Main.tscn` (capital M), not `main.tscn`.

```
elyse-sim/
  project.godot  export_presets.cfg  .gitignore  README.md (feature checklist)
  data/            lessons.json  conditions.json  case_elyse.json  messages.json  claims.json
  scripts/
    autoload/      game_state.gd (patient/lesson/evidence state + save)  router.gd (SceneRouter)
    model/         physiology_model.gd  condition_profile.gd  trial_runner.gd  range_band.gd
    case/          patient_profile.gd  evidence_board.gd  journal.gd  doctor_messages.gd
    lesson/        lesson_profile.gd  (gating queries, hint tier)
    ui/            case_file.gd  evidence_panel.gd  lab_report.gd  breadcrumb.gd  a11y helpers
    modules/       module_adapter.gd (base)  digestive_adapter.gd  respiratory_adapter.gd  circulation_adapter.gd
  addons/simkit/   (copied from simkit 0.5.0; only the folders used)
  tests/           test_model.gd  test_gating.gd  test_case.gd  run_tests.ps1  web/web_check.js
  web/shell.html   (from SimKit deploy)
```
Autoloads: only two, `GameState` and `Router`. Everything else is a plain class instantiated by them, so headless tests do not hit the autoload-by-name problem.

GDD §10 mapping: PatientProfile, PhysiologyModel, ConditionProfile, LessonProfile, EvidenceBoard, EvidencePanel, ModuleAdapter as classes; SceneRouter = `Router` autoload (zoom transitions, breadcrumb stack, Back/Home). Comparison state lives in `GameState`, not in views, so navigating views cannot lose it (§12 criterion 1).

**Data formats (JSON, inert data, never compiled as resources):**
- `lessons.json`: per lesson id (`1.1`…`3.5`): `views[]`, `controls[]`, `claims_visible[]`, `evidence_visible[]`, `messages_released[]`, `hint_tier`, `profiles_available[]`. Gating = pure functions `LessonProfile.allows(feature)`. Teacher selector sets the current lesson; sandbox = all on.
- `claims.json`: claim id, label, state (`open`/`supported`/`ruled_out`), unlocked by lesson. Starts with 3 claims; 4 condition claims unlock at 2.2.
- `case_elyse.json`: the five §7b evidence items (data amount, direction, healthy comparison), journal generators (band, mean, seed), the §7a case values 19/54/273/25. **Teacher-configurable:** overridable via a local JSON loaded at boot if present. Student text is my paraphrase, not curriculum wording.
- `messages.json`: Dr. Walker beats keyed to 2.2, 2.7, 3.4 (original wording).
- **Diagnosis protection:** the case values and the word "diabetes" in connection with Elyse live in `case_elyse.json` under a `locked_until: "2.7"` block. `PatientProfile.get_case_data()` returns nothing before 2.7. A test asserts that no UI string source before 2.7 contains the diagnosis (see §6).

## 3. PhysiologyModel

- Pure `RefCounted`, no nodes, no `delta`, no `Vector`. Fixed-step integer ticks (e.g. 200 ticks per standard test) so animation speed and frame rate cannot change outcomes. Views only read snapshots.
- State: `Dictionary[String, float]` per quantity (starch, protein, gut glucose/aa, blood glucose, plasma aa, O2 inhaled, O2 per breath, O2 on RBC, cell glucose/aa/O2, CO2, energy release, protein built, activity demand). Each has min/max clamp. Order of update is fixed.
- Pathway as ordered **segments** with `flow = min(supply, capacity) * profile_factor`, with each factor in `ConditionProfile`. The first segment where the count falls below the healthy band is what the bottleneck view reads. Segment order is data, so the bottleneck lookup is a scan, not special-case code.
- Seeds: `RandomNumberGenerator` with explicit `seed`, run-to-run variation as bounded multiplicative jitter (±~5% inside a clamp). Own RNG per trial, never the global.
- Standard test: fixed mixed meal at Walk, output the four §7a measures.
- **Tuning targets (to be verified by test, not asserted):** healthy bands from ~20 seeded trials; amino-acid healthy band about 50–75 so 54 counts as "nearly the same"; pancreas ≈ 20; asthma/anemia separate only on O₂/breath; diabetes/pancreas separate only on amino acids. "Matches healthy?" rule: value inside the band (± a stated tolerance). Elyse's 19/54/273/25 must come out glucose-only. If the model cannot hit the guide's numbers naturally, the **case data stays authored** (case values are data) and the model only needs to be consistent with them. I flag this as open question Q1.
- **Tests (`test_model.gd`, headless `extends SceneTree`, run under timeout):** (a) same seed twice gives identical results, compared exactly; (b) different seeds differ but stay in band; (c) frame/step-rate independence: run with different `visual_step` settings, same outputs; (d) bounds never violated across 200 seeds; (e) every profile's §7a pattern; (f) bottleneck segment per condition; (g) pass count equals expected total. Determinism claim is for the **model only**; the GDD's Godot-sim non-determinism note applies to Area2D/signal-order, which the model avoids by design.

## 4. Phases (acceptance tied to GDD §12 / §11)

| Phase | Content (GDD §11) | Acceptance | Who |
|---|---|---|---|
| 1a | Audit (step 1) | `docs/REUSE_AUDIT.md` reviewed; each source ported-or-not scan result recorded | Haiku reads sources; I write verdicts |
| 1b | Skeleton, shell, lesson gating, Evidence Board, Journal (step 2) | headless editor scan clean; gating and case tests pass; diagnosis-hidden test passes (§12 "early lessons do not disclose"); browser boot line; keyboard-only path to every control | I design; Sonnet builds UI parts; Haiku: JSON data entry, boilerplate tests |
| 2 | Three modules imported, standard controls (step 3) | §12 "existing illustrations remain functional with unified navigation" | Sonnet per module under my adapter spec |
| 3 | Pathways, tissue gates, three cells (step 4) | §12 trace O₂/glucose/aa to cells and CO₂ out; CO₂ and water only appear inside cells | I keep model and pathway logic; Sonnet draws |
| 4 | Conditions, seeded trials, bands, bottleneck (step 5) | §12 conditions/bottleneck, §7a pattern, seeds | I keep (model tuning) |
| 5 | Lab Report release, rule-out grid, comparison tools (step 6) | §12 19/54/273/25 reads glucose-only; 2.7 releases evidence | I keep; Sonnet UI |
| 6 | Chapter 3 (step 7) | §12 Chapter 3 criterion; "energy release" wording; ATP only behind extension toggle | Sonnet + me |
| 7 | A11y, export, consistency (step 8) | Chromebook-class frame test, curriculum wording scan, smoke test | Sonnet runs checks; I review |

Each phase's own plan goes to the reviewer before implementation. Haiku gets only narrow, file-named briefs, never the GDD or PDFs.

## 5. Web constraints
- 4.7.2 **adv** lean template (only profile built for 4.7.2), export with the 4.7.2 editor, single-threaded, GL Compatibility, `allow_hidpi` on, stretch `canvas_items` + `expand`.
- **Risk:** the lean template drops deprecated functions, `RegEx`, `Image.create` and others. Avoid them; browser smoke test must fail on any console `SCRIPT ERROR` and assert the boot line `elyse: boot ok`. If something is missing, fall back to the standard 4.7.2 template (as cell-designer did).
- No emoji anywhere (the molecule symbols are drawn; CO₂/O₂ use Unicode subscripts, to be **checked in the web font**, otherwise drawn). No text entry, external URLs, accounts, debug/admin modes.
- Frame about 1180×500 with small-frame fallback; Pause on anything that moves on its own over 5 s; timers extendable.
- Tab/Escape exit per sims-site SPEC §6, reusing SimKit's host and focus handling; `sims:leave-game` post. First Escape in fullscreen only exits fullscreen.
- A11y: never colour alone (shape + label per molecule; patterns on bands); no drag required (every drag has click/keyboard alternative, e.g. Evidence Board "higher/lower quality" via buttons); focus order; reduced motion.
- Smoke test: Playwright `channel: 'chrome'`, stub `speechSynthesis.speak`, free-port check, restart-then-check-command-line of any local server.
- `export_presets.cfg` `exclude_filter` and `.gitignore`: `*.pdf`, `*.png` scratch screenshots (curriculum art is not shipped; shipped art goes in `assets/` and is whitelisted via `include_filter`), `build/`, `*Name clash*`, `*Edit conflict*`. Private files live outside the project (names ship in the pck's UID cache).

## 6. Curriculum fidelity
- Original wording throughout; curriculum cards/readings are not copied. Teacher-configurable overrides.
- The patient is "Elyse" in game, in files and in tests; "Elisa" only appears in docs that cite the guide, never in shipped data.
- Diagnosis hidden: case results locked behind lesson 2.7; the "pre-2.7" UI strings are checked by a test that greps the string tables for the diagnosis; comparison profiles are labelled hypothetical; selecting a profile does not change the case.
- Wording linter test: bans "energy transfer", "energy stored", ATP, ribosome, "hemoglobin" (outside Chapter 4) and emoji in student string tables.
- The 7 h night is outside the generated band; 30 day-tiles generated deterministically from the case seed.

## 7. Risks and open questions
Q1. Does the model naturally reproduce 19/54/273/25 and the §7a table, or are case values authored? (Proposal: authored, model consistent.)
Q2. Drop the drag quizzes from imported modules? (Proposal: yes; Explore only.)
Q3. Is the lean-template profile enough, or do we need standard? (Test early in 1b with a stub.)
Q4. Are SVG/vector sources available for the three sims? PNG-only forces raster scaling at 1180×500 and DPR 1.5.
Q5. Slow-circulation profile in the MVP? (Proposal: build the parameter, hide the UI until the core is done.)
Q6. Blood glucose: model visuals only, with an optional teacher value. Fine?
Q7. `.git` does not exist yet: the folder is on Proton Drive-synced storage, and a `.git` inside a synced tree can corrupt; confirm the repo location is fine and `git status` is checked before every `git add`.
Q8. Commit/push authority: see message to the reviewer; I need Sean's own confirmation before any commit or push.
Risks: 4.5→4.7 port surprises; tight coupling of each `main.gd`; Proton Drive reverting edited files; headless frames vs clock in tests (wait on clock, not frames); tuning time for the model; three different art styles from three sims clashing, and "Visual style" is still open in §13.
