# Elyse: Inside the Human Body

Godot 4.7.2 web sim for the Amplify Metabolism unit. Design: `Elyse_GDD_v0.2.md`. Plan: `PLAN_v1.md`, `PLAN_v2.md`.

## Feature checklist
- [x] 1a Reuse audit (`docs/REUSE_AUDIT.md`)
- [x] 1b Patient shell: case file with Evidence Board, Journal and Lab Report tabs
- [x] 1b Lesson gating by lesson id (`data/lessons.json`), cumulative features
- [x] 1b Diagnosis hidden until Lesson 2.7 (PatientProfile; tests in `tests/test_case.gd`)
- [x] 1b Evidence sort for Lesson 1.3 by Higher/Lower buttons (keyboard only, no dragging)
- [x] 1b Journal: 30 generated day-tiles against the healthy-teen band
- [x] 1b Dr. Walker messages released at 2.2, 2.7, 3.4 (`data/messages.json`)
- [x] 1b Class settings from the page address (`lesson`, `mode`, `ext`, `hint`)
- [x] 1b Escape / Tab past the end leaves the game (SimKit `SkHost.leave_game`)
- [x] 1b Web export on the 4.7.2 adv lean template and browser smoke test
- [x] 1c PhysiologyModel, condition profiles, seeded trials, range bands, playback driver (`tests/test_model.gd`)
- [x] Art: placeholders in `assets/placeholder/`, `ArtLib`, release check, `docs/STYLE.md`, `ORGAN_ART_SPEC.md`, `ART_CREDITS.md`
- [x] Art: Elyse home-illustration pilot and molecule set (VectorCraft), molecule colours reserved
- [x] 1d Diagnosis safeguard: teacher release code plus earned progress (`CaseGate`, `ProgressStore`, `tests/test_gate.gd`, `docs/RELEASE_CODE.md`)
- [x] 1d follow-up: earned-progress test through the real 2.4 comparison view (`tests/test_compare.gd`)
- [x] 2.0 Windowed playthrough of the three Journey modules on 4.7.2 (`docs/REUSE_AUDIT.md` addendum)
- [x] 2.1 Digestive module: adapter, seeded token, Body tab from Lesson 2.2 (`tests/test_adapters.gd`, `docs/IMPORT_NOTES.md`)
- [x] 2.2 Respiratory module and adapter (seeded gas replay, reserved gas colours)
- [x] 2.3 Circulatory module and adapter (dark-red O2 ramp, `rbc_factor` / `o2_per_cell` in the snapshot)
- [x] 2.4 Tissue gates (villus, alveolus, membrane), three tissue cells, ZoomNav router, Body tab (`tests/test_gates.gd`)
- [x] Phase 2 milestone: all of the above, tests at expected totals
- [x] 3.1 Carried-over fixes: respiratory dotted outline, membrane caption, above-tolerance test (`PLAN_PHASE3.md`)
- [x] 3.2 EvidencePanel and the 2.4 comparison view in the Body tab (`tests/test_compare.gd`)
- [x] 3.3 Bottleneck view: first low pathway segment marked in what-if views; at 2.3 the Compare section is the five profile toggles only (`tests/test_bottleneck.gd`)
- [x] 3.4 Guess the profile (2.6): fixed seeded case lists per hint tier, athlete held back to 3.4 (`tests/test_guess.gd`)
- [x] 3.5 Lab Report release, rule-out grid, commit diagnosis (2.7): the grid never rules out a row, a wrong commit unlocks nothing (`tests/test_ruleout.gd`)
- [x] Phase 3 milestone: Compare, bottleneck view, guess-the-profile, Lab Report and rule-out grid, tests at expected totals
- [x] 4.1 EnergyBalance (need, available fuel and oxygen, release, limiter), `AtomLedger`, `data/activity.json` (`tests/test_energy.gd`)
- [x] 4.2 Rest/Jog tab, heart and breath gauges, cell input switches (3.1; `tests/test_activity.gd`)
- [x] 4.3 Mitochondrion atom view, Look inside from each cell, constant atom counter (3.2; `tests/test_atoms.gd`)
- [x] 4.4 Protein repair, Repair tab, typical-meal evaluation (3.3; `tests/test_repair.gd`)
- [x] 4.5 Athlete profile, case-closed line, limiting-factor puzzle (3.4 to 3.5; `tests/test_limiting.gd`)
- [x] Phase 4: Chapter 3 (Rest/Jog, mitochondrion, protein repair, athlete profile)
- [x] 5.1 Wording linter: static banned-word scan and a runtime scan of every tab in every lesson (`tests/test_wording.gd`)
- [x] 5.2 Small frames: FrameFit (0.85 CSS px floor), tab scroller, wrapped Journal and 3.5 labels, touch test (`tests/test_frame.gd`, `tests/web/touch_check.js`)
- [x] 5.3 Keyboard and page checks: Tab order, names and focus ring for every control (`tests/test_focus.gd`), axe-core on the page, bigger tab arrows, Body swipe, screen-reader report (`docs/A11Y_REPORT.md`; the announcer is Sean's decision)
- [x] 5.4 Motion audit and reduced motion (follows the browser setting), focus ring, editor picker, gate side names, colour checks: colour-vision simulation, contrast, reserved molecule colours (`tests/test_motion.gd`, `tests/test_colour.gd`)
- [x] 5.5 Performance numbers: size, boot, frame times (`tests/web/perf.js`, `PLAN_PHASE5.md` section 12)
- [x] 5.6 Curriculum table as tests (GDD section 8) and the diagnosis safeguard in all 15 lessons (`tests/test_curriculum.gd`)
- [x] 5.7 Art credits and font check (`docs/ART_CREDITS.md`), README and known limits
- [x] Phase 5: polish, accessibility and release checks

## Tests
- `pwsh tests/run_tests.ps1` runs every `tests/test_*.gd` headless.
- `bash tests/web/run_web_smoke.sh` exports, serves and drives the build in Chrome (needs Playwright; see the script).

## Known limits
- A student can edit the page address (`lesson=2_7`) to skip ahead. That is fine by design, for everything except Elyse's results, which also need the teacher's release code (`release=`) and, unless projection mode is on, earned progress.
- The "Run standard test for each profile" step is earned in the Body tab's Compare section from Lesson 2.4; before that only projection mode plus the right code opens the results.
- The release hash (`data/release.json`) and `data/case_elyse.json` ship readable inside the `.pck`. The gate stops guessing and casual skipping, not a determined reverse-engineer. The code is also visible to anyone with the hidden teachers-form address or a link that carries it.
- A wrong or missing code gives the same locked message, so a guess learns nothing.
- Organ art under `assets/placeholder/` (when added) is a placeholder and must not ship to students.
- Art licence: the author of the art is Sean; the licence is not chosen yet (`docs/ART_CREDITS.md`). The placeholder organ art is traced from New Visions Biology and is in this public repository; it is excluded from the release pack.
- Screen readers: no real screen reader has been used. The canvas announces little; `docs/A11Y_REPORT.md` has the measured limits and the optional announcer port (Sean's decision).
- Colour: checked by calculation (colour-vision simulation, contrast, greyscale), not by a person with colour-vision difference.
- Motion and contrast settings: reduced motion follows the browser's setting; there is no in-game switch. The shell's high-contrast toggle (SimKit) is not wired to this game, so the drawn views keep their own colours.
- Performance (desktop Chrome, software graphics, Web Release): 23.6 MB raw / 6.3 MB gzip, about 0.8 s to boot, 46 to 59 fps at 1x and 27 to 48 fps at 4x CPU slowdown. No Chromebook has been tested.
- Gate side names on a wide stage sit at the stage edges, far from the wall; left for the web check.
- Findings kept open for Sean (`PLAN_PHASE5.md` section 13): the 1.2 "follow-a-molecule", the 1.3 and 2.1 placement of the healthy cell check and the "what fits?" gate, and the optional slow-circulation contrast. Also open: the food token's own nutrient colours, an in-game reduced-motion switch, and low-processor mode.
