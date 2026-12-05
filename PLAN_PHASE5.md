# Elyse sim: PLAN Phase 5 (accessibility, small frames, export, curriculum consistency)

Status: DRAFT for the reviewer. Nothing in this plan is built. Phases 1 to 4 are accepted (Phase 4 milestone `6f84111`, release hash `09ecfaf`).
Source: PLAN_v1 section 4 (its old "Phase 7", renumbered because Lab Report, rule-out grid and Chapter 3 were built earlier), section 5 (web constraints), section 6 (curriculum fidelity), GDD section 12 (last bullet), plus the open items below.

## 0. What is not in this phase
Chapter 4 (Jordan Jones, altitude, hemoglobin wording), the ATP / ribosome layer, the slow-circulation profile, new lessons or features, and the section 5a items (food queue, timer, Graph View). No model or tuning change. If a check below finds a model problem, it is reported, not fixed here.

## 1. Already true (so we do not redo it)
Keyboard exit (Tab/Escape, exactly one `sims:leave-game`, tested at 1.2, 2.2, 3.1, 3.5), seeded determinism, no emoji in drawn UI (`ArtLib`), no drag required (Higher/Lower buttons, toggle buttons), 44 px controls in the Chapter 3 panels, stretch `canvas_items` + `expand`, hidpi on, release-pack check (0 placeholders, 0 code, 0 `tools/`), 16 headless suites, a Chrome smoke test that boots every lesson.

## 2. Steps (each ends with all checks, a commit, and a report to the reviewer)

**5.1 Wording and diagnosis linter (headless test, `tests/test_wording.gd`).**
Scan every student-facing string table (`data/*.json`, the string constants in `scripts/ui` and `scripts/model`) for: ATP, ribosome, "energy transfer", "energy stored", "hemoglobin", emoji, "Elisa", and the diagnosis words before 2.7 (the existing gate test covers the case data; this adds the UI strings). Also scan for "glycolysis" and "ketone" and any ban the GDD adds. Fix the strings it finds. Expected output: a table of hits and the fixes, plus a test with an expected check count.

**5.2 Small-frame layout (frame 1180x500 down to 360 px tall and phones).**
Measure, do not guess: windowed screenshots at 1180x500, 900x500, 700x420, 560x360, 360x640 and DPR 1.5 for each of the seven tabs (lessons 3.5 and the Body tab at 2.4 are the densest). Fix overflow and clipped text in the shell and the Chapter 3 panels using the pattern already in the Gamedev log (`content_scale_size` so the UI stays about 0.85 CSS px per base px; scrolling panels rather than shrinking text). No change to what the controls do. Evidence: a screenshot grid committed under `shots/` (excluded from the export) and a smoke-test assertion that no tab's content is wider than the frame.

**5.3 Keyboard, focus and screen-reader pass.**
Focus order and a visible focus ring on every tab and every Chapter 3 control; Tab never gets trapped (only leaves past the end); every control has an accessible name and description (Godot `accessibility_name` where 4.7.2 supports it on web; check it, and note what the lean template does with it). A headless test walks `focus_next` through each tab and counts the controls reached. Run axe on the page shell (reuse data-detectives `tests/web/axe_check.js`). What a screen reader on the canvas can announce is limited; I will report that honestly, including whether an `announcer` (data-detectives `announcer.gd`) is worth porting. That port is a decision for Sean, not part of this step unless approved.

**5.4 Motion, pause, timers, colour.**
Anything that moves on its own for over 5 s needs Pause (Rest / Jog gauges, repair, atom regroup, playback driver): audit each, add what is missing. Respect `prefers-reduced-motion` and the existing `reduced_motion` setting in every Chapter 3 animation (the adapters already accept it). Re-run the colour-blind and contrast check on the new Chapter 3 art and the limiting-factor grid (deuteranopia and protanopia simulation, luminance contrast, "never colour alone").

**5.5 Export and Chromebook-class check.**
Release export size and boot time on the lean 4.7.2 template; a throttled-CPU run in Chrome (4x slowdown) that measures frames per second on the three heaviest views (Body tab with the three modules, mitochondrion atom view, Rest / Jog). Report numbers; set a limit only if Sean names one. Re-run the release-pack check and the unlocked browser pass. I cannot test a real Chromebook: Sean checks in Chrome, and records which browser he used.

**5.6 Curriculum consistency read-through.**
Walk every lesson 1.2 to 3.5 in the browser against GDD section 8 (a table: lesson, feature promised, where it is built, test that covers it). Anything promised and missing, or built and unpromised, is listed for Sean. No silent additions.

**5.7 Carried-over housekeeping.**
Art authorship and licence statements (open since audit point 3: for the three reused modules and the new vector art), and `docs/ART_CREDITS.md`; the placeholder organ art must not ship (the pack check already asserts it); update README and the known-limits list; tick the Phase 5 line.

## 3. Checks per step
`pwsh tests/run_tests.ps1` (all suites at expected totals), the editor scan (0 errors), `bash tests/web/run_web_smoke.sh` (Git Bash, Chrome), the Web Release export and `release_check.py`. Commit and push only if all pass.

## 4. Decisions I need
1. Is Phase 5 this scope (a11y, small frames, export, consistency), or did you intend something else by "Phase 5" (for example Chapter 4)? The older numbering put Chapter 4 outside the MVP.
2. Screen reader support: report only, or port an announcer if the report shows a gap?
3. Is there a performance floor for Chromebooks (frames per second, load time), or do I just report numbers?
4. Who confirms art authorship and licence for 5.7?

## 5. Risks
The lean template may not expose Godot accessibility names on the web. Small-frame fixes touch many panels, so each gets its own screenshot before and after. The wording linter may flag text inside tests and docs, so it scans shipped tables only.
