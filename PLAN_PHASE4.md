# Elyse sim: PLAN Phase 4 (Chapter 3: Rest/Jog, mitochondrion atom view, protein repair, athlete profile, limiting factor)

Status: approved by the reviewer with changes G, H, I, J, R and answers 1 to 5 (section 8 lists them; the text below already reflects them). Steps 1, 2 and 3 are built (sections 9 and 9a, 9b).
Builds on PLAN_v1/v2, PLAN_PHASE2, PLAN_PHASE3, GDD §4 (scales 1, 5, 6), §5a, §6, §7 (athlete), §8 (rows 3.1 to 3.4-3.5), §11 step 7, §12 (last acceptance bullet). Phase 3 (`ef99f2c`) is accepted.

## 0. What already exists (so we reuse it)
- `PhysiologyModel` (seeded, integer ticks, one standard test at Walk), `ConditionProfile` (`athlete` is already there: `rbc` 1.3, comparison-only), `TrialRunner`, `RangeBand`, `CompareModel`, `GuessModel` (athlete held back to 3.4, Purple tier only).
- Lesson features already named in `data/lessons.json`: 3.1 `rest_jog`, `cell_input_switches`; 3.2 `mitochondrion`, `atom_view`; 3.3 `protein_repair`; 3.4 `doctor_message_3_4`, `athlete_profile`; 3.5 `limiting_factor`.
- `data/messages.json` already holds the 3.4 Dr. Walker message ("Elyse has started treatment ... how world-class athletes release energy"); it is shown to everyone and names no result.
- `data/tissue.json` has the three cells (brain, leg muscle, injured arm muscle, with demand values), the molecule list (water and carbon dioxide are `made_inside`) and the membrane gate.
- `TissueCellView`, `TissueGateView`, `ZoomNav` (with its C3 resolver `resolve(entry, patient, lesson, gate)`), the Body tab with its picker buttons, `ArtLib`, the three module adapters.
- Snapshot fields to build on: `measures`, `stages`, `rbc_factor`, `o2_per_cell`, `plasma_glucose`, `waste_starch`.

## 1. Rules carried over (unchanged)
- §5a guard: still no food queue, timer UI, sliders, Graph View, Modeling or Sorting tools. New controls are only what the GDD names for Chapter 3: a **Rest / Jog** two-button toggle, the cell **"remove an input"** switches, a **Regroup** stepper, and the puzzle's answer buttons. All 44 px, keyboard-reachable, no dragging.
- The model owns time (integer ticks); seeded RNG only, no `randomize()`. Views read snapshots.
- C3: Elyse-bound views draw the neutral healthy profile until the diagnosis is committed; condition profiles only in views flagged and labelled "Hypothetical". The diagnosis safeguard (`CaseGate`, `ProgressStore`) is not touched.
- Wording: "energy release", never "energy transfer" or "energy stored in glucose". No ATP, ribosomes or glycolysis in student text (those belong to the teacher-enabled extension, which Phase 4 does not build). A test scans every new student-facing string for those words.
- CO₂ and water only ever appear **inside** cells as products; they never enter from outside (GDD 4b). Blood stays red. Molecule colours stay reserved (`docs/STYLE.md`).
- No emoji, no `OptionButton`; every new script must parse in the 4.7.2 adv lean template (the browser smoke test boots every Chapter 3 lesson). Label overlap checked at 1180x500 and the 360 px Body frame for each new view; non-colour cues for every state.
- Every test prints "(expected total N)" and fails on mismatch. Tabs, type hints, `class_name`.

## 2. The one real design decision: an energy balance beside the model, not inside it
The standard test, the four lab measures, the healthy bands and all eleven suites must not move. So activity is **not** added to `PhysiologyModel`. A pure class `EnergyBalance` (`scripts/model/energy_balance.gd`, no nodes) runs the existing standard test for the Walk numbers and derives the rest, in the same units as the lab measures (molecule groups), with 1 glucose pairing with 6 oxygen (GDD §5a).

Rules (approved; reviewer change G applied):
- Activity factors (in `data/activity.json`): Rest 0.5, Walk 1.0 (also the Lab Report test), Jog 2.0.
- **Need** = factor x `need_walk` (42).
- **Available** fuel and oxygen are what the body can supply, not scaled down at Rest: at Rest = Walk; at Jog = Walk x the ceilings (fuel 2.5, oxygen 1.5; oxygen is also capped by the red-blood-cell count, which is already inside the Walk number).
- Cells take what they need: **release** = min(need, available fuel, available oxygen / 6). The **gauges follow uptake** (= release), as GDD 3.1 words it.
- **Limiter** = what binds. `activity` when neither input is short (the need sets the release); `oxygen`; or, when fuel binds, the first short stage of the fuel pathway: `enzymes` (eaten but not broken down), `delivery` (broken down but not in the blood), `cell_entry` (in the blood but not entering cells, the diabetes case), else `food` (the meal itself).

Re-derived release / need on the seed span 1000 to 1019 (`tests/test_energy.gd` pins each cell):

| Profile | Rest | Walk | Jog | Limiter at Jog |
|---|---|---|---|---|
| Healthy | 100% | 89 to 100% | 78 to 83% | oxygen |
| Athlete (rbc 1.3) | 100% | 89 to 100% | 100% | activity (needs met) |
| Anemia | 100% | 59 to 63% | 45 to 47% | oxygen |
| Asthma | 100% | 67% | 50% | oxygen |
| Diabetes | 89 to 100% | 45 to 52% | 56 to 65% | cell entry |
| Pancreas injury | 100% | 55 to 64% | 69 to 80% | enzymes |

At Rest the need binds for healthy, athlete, anemia, asthma and pancreas, so `Activity` is a reachable answer; diabetes is on the edge (fuel 19.7 against a need of 21). At Walk, healthy and athlete sit at 89 to 100% (the meal is about the size of the need), so that cell is marginal and no puzzle card uses it. The story: at Jog a healthy body runs short of oxygen first, and the athlete's extra red blood cells fix exactly that.

## 3. Steps (each ends with: tests at expected totals, editor scan 0, browser smoke, Web Release pack check, commit, push, report to the reviewer)

### Step 1: EnergyBalance and data (no UI) - built, see section 9
- `data/activity.json`, `EnergyBalance.evaluate(profile, seed, activity, meal)` returning need, available fuel, available oxygen, release, fraction, limiter, `needs_met`, the fuel-stage readings (`food_eaten`, `food_broken_down`, `fuel_in_blood`, `fuel_in_cells`) and `co2_made` / `water_made` (each 6 x release). `AtomLedger` holds the formulas and atom counts. Tests in `tests/test_energy.gd`.

### Step 2: Rest / Jog, gauges and the cell "remove an input" switches (Lesson 3.1)
- **Activity panel** (`scripts/ui/activity_panel.gd`), from `rest_jog`, with a **Patient-side button that jumps to it** so GDD Scale 1 keeps its entry point (answer 4). Where it lives was decided by the overlap test (see section 9): a **fifth tab, "Rest / Jog"**.
  - Two toggle buttons **Rest** and **Jog** (word "(selected)" plus a heavier border), a **Heart** gauge and a **Breath** gauge drawn as bars with a word ("resting" / "fast") that follow uptake (= release), and "energy release: x of need y" in words.
  - Profile shown (change J): Elyse-bound before commit = neutral healthy; **after commit = diabetes, labelled "Elyse's record at diagnosis"** (not "now"), so the 3.4 "treatment has started" line does not contradict a panel showing untreated numbers as current. Or a labelled hypothetical profile chosen with the same toggles Compare uses.
- **Cell input switches** (`cell_input_switches`): in `TissueCellView`, one toggle per input per cell ("Glucose", "Oxygen", "Amino acids": on/off). Glucose or oxygen **off** dims that cell's energy release; amino acids **off** does not (GDD §8, 3.1). Words say what happened ("Energy release: none" / "unchanged"), plus a drawn glow level. CO₂ and water never shown coming from outside.
- Tests: Rest/Jog changes gauges in the expected direction for all profiles; Elyse-bound panel healthy before commit, diabetes and "record at diagnosis" after; leak scan like the 2.7 text (no condition name next to Elyse's numbers before the gate opens, none in the record label); input-off rules; no other buttons (§5a walk of the tree); keyboard order; overlap at both frame sizes.

### Step 3: Mitochondrion and the atom view (Lesson 3.2)
- **Mitochondrion view** (`scripts/ui/mitochondrion_view.gd`), reached from a cell by the existing zoom path (Scale 6). One glucose and six oxygen enter; the **Regroup** stepper (Before / Regrouping / After, keyboard and click) shows the same atoms re-forming as six carbon dioxide and six water; an **atom counter** always reads the same totals (C 6, H 12, O 18; "Atoms before: 36. Atoms after: 36."). An energy-release glow (drawn level plus the words "energy released") appears only in the After state.
- **CO₂ follows out:** cell -> blood -> lungs -> out with the breath, reusing the respiratory adapter's exhale and the circulatory CO₂ return if the adapters draw them; otherwise a labelled schematic trail (answer 5). Either way the breath out is not drawn or worded as only CO₂ (GDD §6: some O₂ is exhaled too). The reviewer is told which way I went.
- Tests: counter constant in all three states; before/after atom sets match `AtomLedger`; no water or CO₂ drawn outside a cell; forbidden-word scan (ATP, ribosome, glycolysis, "energy transfer", "energy stored"); the exhale wording does not say CO₂ only; the stepper is the only control; overlap at both sizes.

### Step 4: Protein building and repair (Lesson 3.3)
- **Repair rule**: protein is built from amino acids **only while respiration is occurring**, at a rate set by amino acids available and by energy release. The injured arm cell has a deterministic repair progress (fixed number of steps), drawn as a visibly mending tissue (injured, mending, mended) with a words line "Repair: 3 of 8".
- **Hard stall** below `repair_min_release` = **0.55** of need (answer 2), evaluated at the standard **Walk** activity only; the repair view has no Rest/Jog.
- **Ruling (reviewer): repair uses the typical, jitter-free meal, no seed.** The reason is the meal jitter (starch varies by up to 8% between seeds), which leaves only a 3.1-point gap between the seeded diabetes and pancreas ranges. Anything in the repair view that shows energy comes from the same typical-meal evaluation and says "typical meal"; a test checks it agrees with what Rest/Jog shows for the same profile on that meal. Rest/Jog and the puzzle keep their seeded trials. The margin problem as found while building Step 1: release / need at Walk, per seed list, is diabetes 0.444 to 0.519 and pancreas 0.550 to 0.643. Diabetes is 3.1 points or more below the threshold on every list, but pancreas touches it (0.550 on seeds 201 to 208), so the "at least 3 points each side" margin does not hold with seeded jitter. The gap between the two profiles is only 3.1 points wide in total (0.519 to 0.550), so no threshold can give 3 points on both sides across all seeds. Accepted fix: evaluate repair on a **typical meal** (the model's jitter-free base, no seed), which gives diabetes 0.482 and pancreas 0.598, margins of 6.8 and 4.8 points around 0.55. Repair would then be deterministic without a seed, and nothing else changes.
- Tests: no respiration -> no protein built even with amino acids present; amino acids off -> no building even with energy; healthy mends in the expected steps; diabetes stalls; anemia, asthma and pancreas mend, slower when lower; the margin pinned on every seed list in use with at least 3 points each side (or the typical-meal numbers, if approved); determinism.

### Step 5: Athlete profile, the 3.4 message, "find the limiting factor" (Lessons 3.4 and 3.5) and the Phase 4 milestone
- **Athlete profile:** selectable (a labelled hypothetical profile) in the Activity panel and the Compare toggles from `athlete_profile` (3.4); unreachable before 3.4 (test, matching `GuessModel`). The Dr. Walker 3.4 message already exists. Add a neutral **"Case closed: Elyse has started treatment."** to the Evidence Board **from 3.4 on, whether or not the diagnosis was committed** (answer 3). The athlete assignment lands on the Activity panel set to the athlete profile.
- **Find the limiting factor** (`scripts/ui/limiting_factor_panel.gd`, 3.5): a fixed, seeded list of scenario cards, each a profile + activity (+ an optional "small meal" factor, set by the card, not the player). The four answer buttons are **Food**, **Oxygen**, **Enzymes**, **Activity**; **Check** compares with `EnergyBalance`'s limiter; a wrong answer gives a neutral nudge naming which number to look at, no penalty, retry, no score ladder. A fresh session starts at card 0 and walks the list in order.
  - **Evidence on each card (change H):** need, available fuel, available oxygen, release, **and food eaten and how much of it was broken down (and fuel reaching the blood)**. So Food (little eaten, all broken down) and Enzymes (the usual meal eaten, little broken down) can each be read off the card. Test: every card's answer is decidable from what the card shows, and no two cards with the same visible pattern have different answers.
  - **Diabetes stays out (change I):** `cell_entry` and `delivery` are limiter values no card may carry, and no diabetes or slow-circulation card exists. Test: every card's limiter is one of the four answers' limiters; none is `cell_entry` or `delivery`.
  - Card margins: a card is used only where its limiter holds on every seed of the list with at least 15% separation between the binding input and the next. Example cards: healthy at Jog -> Oxygen; healthy at Walk after a small meal -> Food; pancreas at Walk -> Enzymes; athlete at Rest -> Activity; athlete at Jog -> Activity.
- Tests: every card's designed answer equals `EnergyBalance`'s limiter on all seeds; determinism and order; no Elyse data reachable in the puzzle; the four answers are the only controls; athlete cards absent before 3.4; leak scan; keyboard flow.
- **Phase 4 milestone:** all of the above; README ticks the Phase 4 line; extend `web_smoke.js` to boot each of `lesson=3_1` to `3_5` and assert a new boot line `elyse: chapter3 ok ...` with no console errors and Escape still leaving once.

## 4. Test and release checks (every step)
`pwsh tests/run_tests.ps1` (11 existing suites at their totals plus the new ones), editor scan 0 errors, `bash tests/web/run_web_smoke.sh`, "Web Release" pack check (`release_check.py`: 0 placeholder paths, 0 code hits, 0 `tools/` files), screenshots at 1180x500 and the 360 px frame for each new view with labels checked. New suites, each with an expected total printed: `test_energy` (Step 1), then `test_activity`, `test_atoms`, `test_repair`, `test_limiting`.

## 5. Order and risk
1 -> 2 -> 3 -> 4 -> 5; Step 1 first because every later view reads `EnergyBalance`.
Risks: (a) the repair margin above; (b) the Jog 2.0 and the 2.5x / 1.5x ceilings are tuning, not curriculum numbers (approved as such); (c) mitochondrion art is new (VectorCraft, placeholder-first, as in earlier phases); (d) the Body tab picker row is already full at 360 px, so Chapter 3 may need a second row or a fifth tab, which the overlap test decides.

## 6. Out of scope
Chapter 4 (Jordan Jones extension, altitude), the teacher-enabled ATP / ribosome / glycolysis layer, anything in §5a.

## 8. Reviewer approval and changes (folded in above)
- **Answers:** 1 separate `EnergyBalance`, Jog 2.0 and the ceilings fine. 2 hard stall at 0.55, Walk only, pin every profile at least 3 points from the threshold, report any seed that breaks it (done, Step 4 above). 3 neutral "Case closed" from 3.4 on. 4 Body tab plus a Patient-side jump button. 5 labelled schematic trail is fine if it shows cell -> blood -> lungs -> out and does not imply the breath out is only CO₂; say which way.
- **G** supply is what is available, not scaled at Rest (done: section 2, tested). **H** cards show food eaten and broken down. **I** keep diabetes out of the puzzle, tested. **J** Elyse's Activity view neutral before commit, "record at diagnosis" after, leak-scanned. **R** factor the scrub in `web_smoke.js` into a function and add a node unit check with a fake code on the normal (SKIP) path (done, section 9).

## 9. Step 1 as built
- `data/activity.json`, `scripts/model/energy_balance.gd`, `scripts/model/atom_ledger.gd`, `tests/test_energy.gd` (76 checks): Walk numbers equal the standard test for all seven profiles, Rest equals Walk availability, Jog is Walk x the ceilings, release never exceeds need, fuel or oxygen; the limiter and release / need of every table cell on all 20 seeds; the need binding at Rest for healthy and athlete; healthy short of oxygen at Jog while the athlete meets its need; determinism; CO₂ and water = 6 x release; the fuel-stage readings telling food, enzymes, cell entry and delivery apart; C6 H12 O18 and 36 atoms before and after.
- `tests/web/web_smoke.js`: `scrubWith(code, text)` and a node check with a fake code (the code inside an address, raw and repeated, percent-encoded, text without it unchanged, and an empty code left alone: 5 checks), run on every smoke run including the SKIP path.

## 9a. Step 2 as built
- **Where the panel lives: a fifth tab, not the Body picker.** Adding a "Rest / Jog" picker button made the Body tab's picker row wider than the frame, which pushed the whole Body view past 1180 px and cut the right side off every view (seen in a browser screenshot). A second picker row would cost the views about 30 px of height, and the cell view with its switches needs nearly all of the 364 px frame. So the panel is the fifth tab "Rest / Jog" (`scripts/ui/activity_tab.gd`, the node is named `RestJog` because a node name cannot hold a slash). The Patient-side button on the Evidence Board opens it (`GameState.view_requested("activity")`, routed by `CaseShell`). A test pins that the Body tab still fits 1180 px wide.
- `ActivityModel` (pure): Rest or Jog, whose body (Elyse or a labelled what-if profile; the athlete only from 3.4), one fixed seeded trial (seed 201), gauges = release / 84 with words (heart: resting, quicker, fast; breath: slow, deeper, fast). Heart and breath carry the same value because glucose and oxygen are used in a fixed 1:6 pairing; each has its own words.
- `ActivityPanel`: two toggle groups (whose body, Rest / Jog), both with "(selected)" in the button text, a drawn heart gauge and breath gauge with quarter marks and a word each, "Energy release: x of y needed (z%)", and a "Showing: ..." line. Elyse is neutral healthy until the commit, then "Showing: Elyse's record at diagnosis (before treatment)." (change J). A what-if body reads "Hypothetical: Diabetes (a what-if body, not Elyse)."
- Cell switches (`CellInputs`, `TissueCellView.enable_switches`, from `cell_input_switches`): glucose or oxygen off -> "Energy release: none. Glucose is off." and the cell draws an empty energy bar and "Nothing is made inside."; amino acids off -> "Energy release: unchanged. Amino acids are not used for energy release." The 3.1 cell view is slightly tighter (rows 24 px, panel 186 px) so it fits the 364 px frame.
- `tests/test_activity.gd` (75 checks), the smoke test boots lesson 3.1 (tab and switches built, a switch turns off, no errors, Escape once), and the game prints `elyse: chapter3 ok activity=yes` / `switches=yes` / `cell switch <cell> <input> <on|off>`.

## 9b. Step 3 as built
- **Reached from a cell:** a "Look inside" button (44 px) beside each cell's About button, from `mitochondrion` (Lesson 3.2). It opens the view by the existing zoom path (`ZoomNav` target `mitochondrion`, refused before 3.2), so the crumb reads "Body > Tissue cells > Mitochondrion" and Back returns to the cells. The view is titled with the cell that was chosen and opens at Before.
- **`AtomLayout`** (pure): the 36 atoms with a start and an end position, so the SAME atoms regroup: the six carbons of glucose become the carbons of six carbon dioxide, each O2 molecule's two atoms become one carbon dioxide's oxygens, and glucose's six oxygens and twelve hydrogens become six water. Tests: 36 atoms, C 6, H 12, O 18, group formulas equal `AtomLedger.FORMULAS`, no overlaps before or after, all inside the box, every atom moves.
- **`MitochondrionView`**: Before / Regrouping / After toggle buttons (one group, "(selected)" in the text) and Next step. Atoms are circles with their letter inside (no colour dependence), a faint box around each molecule. The counter is worked out from the layout and reads "Atoms before: 36. Atoms after: 36. Carbon 6, hydrogen 12, oxygen 18, in every step." in all three steps. The energy bar and "Energy released" appear only in After. Water and carbon dioxide appear only after the regrouping, inside the mitochondrion.
- **Carbon dioxide's way out (answer 5): the labelled schematic trail**, not the adapters. The respiratory adapter does draw an exhale of carbon dioxide dots, but the circulatory adapter has no carbon dioxide return (its station captions only mention it), so there was nothing to follow end to end. The trail is Cell, Blood, Lungs, Out with the breath, shown in After with the note "Air breathed out also holds oxygen that was not used, so it is not only carbon dioxide." (a test pins that wording).
- **Two fixes found on the way:** (1) a long breadcrumb ("Body > Tissue cells > Mitochondrion", and the old "Body > Compare > Respiratory system") widened the Body tab's picker bar past 1180 px and cut off the last buttons. The picker text is now 14 px, the crumb has a fixed 300 px width and clips, and a test checks every possible crumb fits it and that the Body tab fits 1180 px. (2) The circulatory station caption for the body's capillaries said "It turns bluish-purple", against the GDD §6 rule that blood is never blue or purple; it now says "It turns dark red." (one line, `circulatory_data.gd`; the reviewer is told).
- `tests/test_atoms.gd` (64 checks); the smoke test boots lesson 3.2, presses Look inside and Next step twice, and the game logs `elyse: chapter3 ok mitochondrion=yes` and `elyse: mitochondrion step N`.

