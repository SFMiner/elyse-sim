# Elyse sim: PLAN Phase 5 (accessibility, small frames, export, curriculum consistency)

Status: approved by the reviewer with changes A to G and answers 1 to 4 (section 6 lists them; the steps below already reflect them). Nothing is built yet. Phases 1 to 4 are accepted (Phase 4 milestone `6f84111`, release hash `09ecfaf`).
Source: PLAN_v1 section 4 (its old "Phase 7", renumbered because Lab Report, rule-out grid and Chapter 3 were built earlier), section 5 (web constraints), section 6 (curriculum fidelity), GDD section 12 (last bullet), plus the open items below.

## 0. What is not in this phase
Chapter 4 (Jordan Jones, altitude, hemoglobin wording), the ATP / ribosome layer, the slow-circulation profile, new lessons or features, and the section 5a items (food queue, timer, Graph View). No model or tuning change. If a check below finds a model problem, it is reported, not fixed here.

## 1. Already true (so we do not redo it)
Keyboard exit (Tab/Escape, exactly one `sims:leave-game`, tested at 1.2, 2.2, 3.1, 3.5), seeded determinism, no emoji in drawn UI (`ArtLib`), no drag required (Higher/Lower buttons, toggle buttons), 44 px controls in the Chapter 3 panels, stretch `canvas_items` + `expand`, hidpi on, release-pack check (0 placeholders, 0 code, 0 `tools/`), 16 headless suites, a Chrome smoke test that boots every lesson.

## 2. Steps (each ends with all checks, a commit, and a report to the reviewer)

**5.1 Wording linter, in two parts (`tests/test_wording.gd` and a runtime check).**
(i) Static scan of shipped string tables (`data/*.json`, string constants in `scripts/ui` and `scripts/model`) for words that are always banned: ATP, ribosome, "energy transfer", "energy stored", "hemoglobin", emoji, "Elisa", glycolysis, ketone. Also blood colour words: "blue", "purple", "bluish" near blood, vein or RBC (blood is never blue or purple; the key says dark red = less oxygenated).
(ii) Runtime check: boot each lesson from 1.2 up with the case not committed, collect the visible text of every reachable control and tab, and assert no condition name appears outside a "Hypothetical"-labelled view or a lesson the GDD allows (Compare toggles, guess tiers, the 2.2 condition cards). Every allow-list entry is written in the test with its reason.
Fix whatever it finds. Output: a table of hits and fixes, and expected check counts.

**5.2 Small-frame layout and touch (frame 1180x500 down to 360 px tall and phones).**
Measure, do not guess: windowed screenshots at 1180x500, 900x500, 700x420, 560x360, 360x640 and DPR 1.5 for each of the seven tabs, plus the teacher controls (lesson selector, projection mode). Screenshots go in a folder with a `.gdignore` so Godot never imports them (an export filter alone leaves their names in the pack's UID cache). Fix overflow with `content_scale_size` (about 0.85 CSS px per base px) and scrolling panels, not smaller text. The smoke test asserts height as well as width, and that no Label is clipped. Touch (GDD section 11): a Playwright pass with `hasTouch` and `isMobile` at 360x640 that taps through one lesson per chapter and the 3.5 Check button.

**5.3 Keyboard, focus and screen-reader pass.**
Focus order and a visible focus ring on every tab and every Chapter 3 control; Tab never gets trapped (only leaves past the end); every control has an accessible name and description (Godot `accessibility_name` where 4.7.2 supports it on web; check it, and note what the lean template does with it). A headless test walks `focus_next` through each tab and counts the controls reached. Run axe on the page shell (reuse data-detectives `tests/web/axe_check.js`). What a screen reader on the canvas can announce is limited; I will report that honestly, including whether an `announcer` (data-detectives `announcer.gd`) is worth porting. That port is a decision for Sean, not part of this step unless approved.

**5.4 Motion, pause, colour.**
Audit what moves by itself for over 5 s (gauges, playback driver) and add Pause only there. Repair and the atom regroup are stepped by buttons, so the audit records that and adds no Pause. Respect `prefers-reduced-motion` and the `reduced_motion` setting in the Chapter 3 animations. Re-run the colour-blind and contrast check on the Chapter 3 art and the limiting-factor grid (deuteranopia and protanopia, luminance contrast, "never colour alone"). Add a check that molecule colours are used only for molecules (Sean's art-style rule).

**5.5 Export and Chromebook-class numbers.**
Release export size and boot time; a throttled-CPU run in Chrome (4x slowdown) measuring frames per second on the three heaviest views. Report numbers; set a limit only after Sean answers (decision 3). Run the locked smoke test and `release_check.py` only. The unlocked browser pass needs the real release code, which only Sean holds, so it stays on his list (`docs/RELEASE_CODE.md`); I never ask for the code or write it to a file. Sean checks a real Chromebook in Chrome and records the browser.

**5.6 Curriculum consistency read-through.**
Walk every lesson 1.2 to 3.5 in the browser against GDD section 8 (a table: lesson, feature promised, where it is built, test that covers it). The table also records the diagnosis safeguard: for each lesson, whether a diagnosis commit is possible with and without the release code plus earned progress. Skipping ahead to any lesson must not give the diagnosis. Anything promised and missing, or built and unpromised, is listed for Sean. No silent additions.

**5.7 Housekeeping.**
`docs/ART_CREDITS.md`: author of the art in the three Journey sims is Sean; licence "to be chosen by Sean" (I do not pick one). The organ art traced from New Visions Biology is placeholder only and never ships (the pack check covers it); Sean will draw the finals. Check whether the Comfortaa font from `circulatory-path.svg` (audit row C) reaches the pack, as a font file or as outlines; if it does, record its licence (SIL OFL). Update README and known limits; tick the Phase 5 line.

## 3. Checks per step
`pwsh tests/run_tests.ps1` (all suites at expected totals), the editor scan (0 errors), `bash tests/web/run_web_smoke.sh` (Git Bash, Chrome), the Web Release export and `release_check.py`. Commit and push only if all pass.

## 4. Decisions (answered)
1. Scope is right (GDD section 12 step 8). Chapter 4 stays out.
2. Screen reader (Sean answered): report, then he decides. 5.3 measures what a screen reader gets now and estimates the cost of porting the data-detectives announcer (files, hooks, lean-template risk), then stops.
3. Performance (Sean answered): no floor. 5.5 reports numbers only (fps for the three heavy views at 4x CPU slowdown, boot time, pack size). 5.5 is no longer held.
4. Art authorship: answered, see 5.7.

## 5. Risks
The lean template may not expose Godot accessibility names on the web. Small-frame fixes touch many panels, so each gets its own screenshot before and after. The wording linter may flag text inside tests and docs, so it scans shipped tables only.

## 6. Reviewer changes applied
A (no unlocked pass in 5.5), B (two-part linter, colour words), C (`.gdignore`, height, clipped labels, teacher controls), D (touch pass), E (Pause only where things move; molecule-colour check), F (safeguard in the 5.6 table), G (browser rule: Playwright headless is fine; if Claude in Chrome is ever used, ListAgents then BROWSER START / END). Order: 5.1 to 5.4, then 5.6 and 5.7; 5.5 measuring any time.

## 7. Step 5.1 follow-up and step 5.2 as built
- **5.1 fix (reviewer):** the runtime check now splits every text into sentences and judges each one. The bare modal markers are gone. A sentence that names Elyse and a condition passes only if it says in so many words that it is a what-if (`hypothetical`, `what-if`, `not elyse`) or is on `ALLOWED_SENTENCES`. That list is empty: with the case uncommitted, no such sentence is visible in any lesson, so nothing is let through. A planted "Elyse's results match diabetes. Could it be something else?" is caught (test checks it).
- **FrameFit (`scripts/ui/frame_fit.gd`):** sets the window's `content_scale_size` so the UI never goes below 0.85 CSS px per base px and the view is never narrower than 440 base px. At 1180x500 and in any window at least that big it does what stretch `expand` did, so nothing changes there. Pattern from evolution-simulator.
- **Tab scroller:** the tab area sits in a `ScrollContainer` (`TabScroller`); a tab wider or taller than the view scrolls, the exit button stays put. Tab nodes are still direct children of the `TabContainer`, so existing tests are unchanged.
- **Two layout fixes found by the screenshots:** Journal text labels now wrap (the tab needed 725 base px, now 30), and the Limiting factor evidence grid columns are 200 px (the tab needed over 440, now 424).
- **Tests:** `tests/test_frame.gd` (26 checks): scale maths, then five frame sizes of the sandbox lesson (every visible tab): the shell fits the view, and no visible Label is cut off by a clipping ancestor, width or height (the detector is itself tested on a planted case). Controls are never sized below their own minimum, so the only way text is cut off is a clipping ancestor; that is what is checked. `tests/web/touch_check.js`: 360x640 at DPR 2 with touch, one lesson per chapter (1.3 Journal, 2.4 Body, 3.5 tab arrows, Limiting tab, an answer, Check showing "Yes: Activity."), no console errors; it runs at the end of `run_web_smoke.sh`.
- **Screenshots:** `tests/web/frame_shots.js` writes every tab at 1180x500, 900x500, 700x420, 560x360, 360x640 (DPR 2) and 1180x500 at DPR 1.5 into `shots/frames/`. `shots/` is gitignored (public repo, and it carries a `.gdignore`), so the pictures stay local and are reproducible with that script.
- **Teacher controls:** there is no in-game lesson selector or projection toggle; both are class settings in the page address (`lesson=`, `mode=projection`), set on the sims site. They are exercised by the smoke test and the screenshots (`lesson=sandbox`), not drawn in the frame.
- **Known limits, for Sean:** (1) the Body tab still needs about 1116 base px, so on a phone it scrolls sideways (the three Journey modules are fixed-size art); (2) the tab-bar scroll arrows were about 18 CSS px; fixed in 5.3 (section 8); (3) the screenshots were taken in the sandbox lesson, where the Lab Report is locked, so the unlocked grid was checked in the headless test only at the sandbox's locked state.

## 8. Step 5.3 as built (keyboard, page checks, screen-reader report)
- **Reviewer follow-ups:** (1) `test_frame.gd` now also runs lesson 2.7 with the Lab Report open, through the gate-test seam (fixture hash, fixture code, injected progress; never a code): same fit and clipped-Label checks at the five sizes (37 checks). It scrolls sideways in a small frame (needs 1066 base px) and nothing is cut off. `frame_shots.js` adds a 2.7 set (projection mode with the open case) only when `ELYSE_RELEASE_CODE` is set, read from the environment and not written to any file name; I did not run that set because I do not have the code. (2) The tab-bar arrows are now 54 base px PNGs (`assets/ui/`, `tools/make_tab_arrows.py`, loaded by `ArtLib.ui` in `CaseShell._ready`, set as the `increment`/`decrement` icons); the engine accepted them. In a view narrower than 700 the tabs get 16 px extra padding so the arrows and tabs are 54 px tall. Cost: more arrow taps to reach a late tab (2.4 Body: 1, 3.5 Limiting: 5). (3) A one-finger sideways swipe did **not** scroll the Body tab at first: the picture area (`BodyView._holder` and the module adapters) swallowed the touch. They are now `MOUSE_FILTER_PASS`; a swipe that starts on the picture or the empty ground below it scrolls the tab (checked with real touch events in `touch_check.js`). A swipe that starts on a label or button still goes to that control.
- **Editor testing:** `ELYSE_QUERY` (outside the web only) feeds the page-address settings, so `lesson`, `mode=projection` and `release` can be tried from the Godot editor (Project Settings, Application > Run > Environment, or the shell) or a test. `ELYSE_LESSON` still works. It is not honoured in a web build.
- **`tests/test_focus.gd` (27 checks):** all 15 lessons, every visible tab, plus 2.7 and 3.5 with the Lab Report open: every focusable control (806 buttons) is named, reached by Tab from the tab bar, and the walk ends at Leave game (no trap); Tab on Leave game leaves once, Escape leaves once, Tab on the tab bar does not; the focus ring is at least 2 px and at least 3:1 against the button background. Two planted failures (an unnamed button, a Tab trap) are caught.
- **`tests/web/a11y_check.js`:** axe-core WCAG A/AA on the page shell (loading and running): 0 violations; the accessibility tree; the live regions work. Added to `run_web_smoke.sh`, whose `NODE_PATH` default pointed at a folder that does not exist (fixed; Playwright had been found elsewhere).
- **Screen-reader report:** `docs/A11Y_REPORT.md`. Measured: the tree holds the heading, the canvas name and two empty live regions; 0 controls inside the game; the game never calls `SkHost.announce`. The announcer porting estimate is in section 3 there. Stopped at the report, as agreed: Sean decides.
- **Not done in 5.3:** no real screen reader was used.

## 9. Step 5.4 as built so far (motion, reduced motion, focus ring, editor picker)
- **Audit (tests/test_motion.gd):** every lesson (15), every visible tab, every enabled button pressed in turn (231 presses over 72 tabs), then 8 simulated seconds with no input. Nothing may still be moving: no node processing every frame, no running Tween, Timer or animation. Result: only `FoodToken` was processing while idle; it now processes only while its particles live. Chapter 3 has no looping gauge, heartbeat or CO2 trail, so no Pause button is needed. The detector is itself tested.
- **Reduced motion (`Motion.reduced()`, reads the browser setting; no in-game setting):** map-view pulse draws as a still ring and the item stays marked; blood-cell pop skipped; food-token steps all run at once and the nutrient label stays up; pacing unchanged. Open item for Sean: an in-game setting (needs SkA11y).
- **Focus ring:** 3 px #FFD94A (`FocusTheme`, set on the window), at least 3:1 against the control and the panel behind it (tested).
- **Editor picker (`tools/dev_picker.gd`):** editor runs only (F5), not in exports; choose lesson, projection, extension, hint tier; F1 brings it back. Skipped when ELYSE_LESSON or ELYSE_QUERY is set, and when headless.
- Still to do in 5.4: colour-blind and contrast check on the Chapter 3 art and limiting grid; molecule colours used only for molecules.
