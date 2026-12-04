# Elyse sim: PLAN Phase 4 (Chapter 3: Rest/Jog, mitochondrion atom view, protein repair, athlete profile, limiting factor)

Status: for review, nothing built yet. Builds on PLAN_v1/v2, PLAN_PHASE2, PLAN_PHASE3, GDD §4 (scales 1, 5, 6), §5a, §6, §7 (athlete), §8 (rows 3.1 to 3.4-3.5), §11 step 7, §12 (last acceptance bullet).
Phase 3 (`ef99f2c`) is accepted. The reviewer's two release follow-ups (unlocked browser pass, replace-the-hash note) are done and go in the first commit with this plan; see §7.

## 0. What already exists (so we reuse it)
- `PhysiologyModel` (seeded, integer ticks, one standard test at Walk), `ConditionProfile` (`athlete` is already there: `rbc` 1.3, comparison-only), `TrialRunner`, `RangeBand`, `CompareModel`, `GuessModel` (athlete held back to 3.4, Purple tier only).
- Lesson features already named in `data/lessons.json`: 3.1 `rest_jog`, `cell_input_switches`; 3.2 `mitochondrion`, `atom_view`; 3.3 `protein_repair`; 3.4 `doctor_message_3_4`, `athlete_profile`; 3.5 `limiting_factor`.
- `data/messages.json` already holds the 3.4 Dr. Walker message ("Elyse has started treatment ... how world-class athletes release energy"); it is shown to everyone and names no result.
- `data/tissue.json` already has the three cells (brain, leg muscle, injured arm muscle, with demand values), the molecule list (water and carbon dioxide are `made_inside`) and the membrane gate.
- `TissueCellView`, `TissueGateView`, `ZoomNav` (and its C3 resolver `resolve(entry, patient, lesson, gate)`), the Body tab with its picker buttons, `ArtLib`, the three module adapters.
- Snapshot fields to build on: `measures`, `stages`, `rbc_factor`, `o2_per_cell`, `plasma_glucose`.

## 1. Rules carried over (unchanged)
- §5a guard: still no food queue, timer UI, sliders, Graph View, Modeling or Sorting tools. New controls are only what the GDD names for Chapter 3: a **Rest / Jog** two-button toggle, the cell **"remove an input"** switches, a **Regroup** stepper, and the puzzle's answer buttons. All 44 px, keyboard-reachable, no dragging.
- The model owns time (integer ticks); seeded RNG only, no `randomize()`. Views read snapshots.
- C3: Elyse-bound views draw the neutral healthy profile until the diagnosis is committed; condition profiles only in views flagged and labelled "Hypothetical". Chapter 3 follows the same resolver. The diagnosis safeguard (`CaseGate`, `ProgressStore`) is not touched.
- Wording: "energy release", never "energy transfer" or "energy stored in glucose". No ATP, ribosomes or glycolysis in student text (those belong to the teacher-enabled extension, which Phase 4 does not build). A test scans every new student-facing string for those words.
- CO₂ and water only ever appear **inside** cells as products; they never enter from outside (GDD 4b). Blood stays red. Molecule colours stay reserved (`docs/STYLE.md`).
- No emoji, no `OptionButton`; every new script must parse in the 4.7.2 adv lean template (the browser smoke test boots every Chapter 3 lesson). Check label overlap at 1180x500 and the 360 px Body frame for each new view; non-colour cues for every state.
- Every test prints "(expected total N)" and fails on mismatch. Tabs, type hints, `class_name`.

## 2. The one real design decision: an energy balance beside the model, not inside it
The standard test, the four lab measures, the healthy bands and all eleven suites must not move. So activity is **not** added to `PhysiologyModel`. A new pure class `EnergyBalance` (`scripts/model/energy_balance.gd`, no nodes) takes a profile, a seed and an activity, runs the existing standard test for the Walk numbers, and derives the rest. Numbers are in the same units as the lab measures (molecule groups), and 1 glucose pairs with 6 oxygen (GDD §5a).

Proposed rules (the reviewer is asked to approve the shape; Step 1 pins the numbers with tests):
- Activity factors: Rest 0.5, Walk 1.0 (used by the Lab Report test only), Jog 2.0. In data (`data/activity.json`), not in code.
- **Need** = factor x `NEED_WALK` (42, about what a healthy Walk test uses).
- **Fuel supply** (glucose reaching cells) scales with activity up to 2.5x of its Walk value: the heart and breath rise and stored fuel is released, but the meal and the enzymes set the ceiling.
- **Oxygen supply** (oxygen reaching cells, divided by 6 to be comparable to glucose) scales with activity only up to 1.5x of its Walk value, because the blood can carry only so much: the ceiling is the red-blood-cell count. This is the one place the athlete's extra red blood cells matter, and it comes straight from the existing `rbc` parameter.
- **Energy release** = min(need, fuel, oxygen / 6). **Limiter** = the input that binds: `food` (meal short), `enzymes` (fuel short because digestion is), `oxygen`, or `activity` (neither input short: the need sets the release).

Illustrative output from the current profile numbers (my own check outside the repo; Step 1 reproduces it from the real model, with seeds):

| Profile | Rest release / need | Walk | Jog | Jog limiter |
|---|---|---|---|---|
| Healthy | 96% | 96% | 80% | oxygen |
| Athlete (rbc 1.3) | 96% | 96% | 96% | fuel (meal) |
| Anemia | 61% | 61% | 46% | oxygen |
| Asthma | 67% | 67% | 50% | oxygen |
| Diabetes | 48% | 48% | 48% | fuel (cell entry) |
| Pancreas injury | 60% | 60% | 60% | fuel (enzymes) |

The story it tells: at Jog a healthy body runs short of oxygen first; the athlete's extra red blood cells fix exactly that. Healthy "96%" is the meal being about equal to the need at Walk (the 1:6 ratio makes healthy nearly balanced), so "needs met" is read as 90% or more.

## 3. Steps (each ends with: tests at expected totals, editor scan 0, browser smoke, Web Release pack check, commit, push, report to the reviewer)

### Step 1: EnergyBalance and data (no UI)
- `data/activity.json` (factors, `need_walk`, the two supply ceilings, the "needs met" threshold), `EnergyBalance` with `evaluate(profile_id, seed, activity)` returning need, fuel, oxygen, release, fraction, limiter, plus the two derived counts `co2_made` and `water_made` (each = 6 x release, from the 1 glucose + 6 O₂ -> 6 CO₂ + 6 H₂O balance).
- `AtomLedger` (`scripts/model/atom_ledger.gd`): the formulas as data (C₆H₁₂O₆, O₂, CO₂, H₂O) and atom counts before, during and after a regrouping.
- Tests (new `tests/test_energy.gd`): Walk numbers equal the standard-test measures (so nothing drifts); the table above reproduced within the seeded band for every profile and all three activities; limiter correct in each cell; no value negative or above its cap; determinism by seed; the glucose:oxygen ratio is 1:6 in the pairing; atoms conserved (C 6, H 12, O 18 before and after, per glucose, and scaled by `release`); CO₂ and water counts equal 6 x release; the old suites unchanged (their totals are re-run, not edited).

### Step 2: Rest / Jog, gauges and the cell "remove an input" switches (Lesson 3.1)
- **Activity panel** (`scripts/ui/activity_panel.gd`) in the Body tab, from `rest_jog`: two toggle buttons **Rest** and **Jog** (word "(selected)" plus a heavier border, not colour alone), a **Heart** gauge and a **Breath** gauge drawn as bars with a word ("Heart: resting / fast"), rising as the cells' uptake rises, and the cells' "energy release: x of need y" in words. The profile it shows comes from `ZoomNav`: Elyse-bound (neutral healthy before commit, diabetes after) or, with the same profile toggles Compare uses, a labelled hypothetical profile.
- **Cell input switches** (`cell_input_switches`): in `TissueCellView`, one toggle per input per cell ("Glucose", "Oxygen", "Amino acids": on/off). Switching glucose or oxygen **off** dims that cell's energy release; amino acids **off** does not (GDD §8, 3.1). Words say what happened ("Energy release: none", "Energy release: unchanged"), plus a drawn glow level. CO₂ and water are not shown to come from outside.
- Tests: toggling Rest/Jog changes gauges in the expected direction for all profiles; the Elyse-bound panel shows healthy before commit and diabetes after, never a condition name before the gate opens (leak scan); input-off rules (glucose off -> zero release, oxygen off -> zero, amino acids off -> release unchanged); no other buttons exist (§5a walk of the tree); keyboard order; overlap at both frame sizes.

### Step 3: Mitochondrion and the atom view (Lesson 3.2)
- **Mitochondrion view** (`scripts/ui/mitochondrion_view.gd`), reached from a cell by the existing zoom path (Scale 6). It shows one glucose and six oxygen entering and, via the **Regroup** stepper (Before / Regrouping / After, keyboard and click), the same atoms re-forming as six carbon dioxide and six water, with an **atom counter** that always reads the same totals (C 6, H 12, O 18) and a words line "Atoms before: 36. Atoms after: 36." An energy-release glow level (drawn level plus the word "energy released") appears only in the After state.
- **CO₂ follows out:** a "Where did the carbon dioxide go?" line and trail from the cell, into the blood, to the lungs and out with the breath, reusing the existing respiratory adapter's exhale and the circulatory CO₂ return if the adapters draw them; otherwise a labelled schematic trail (decided during the step by reading the adapters; the reviewer is told which).
- Tests: counter constant in all three states; before/after atom sets match `AtomLedger`; no water or CO₂ drawn outside a cell; forbidden-word scan (ATP, ribosome, glycolysis, "energy transfer", "energy stored"); the stepper is the only control; overlap at both sizes.

### Step 4: Protein building and repair (Lesson 3.3)
- **Repair rule** (in `EnergyBalance` or a small `RepairModel`): protein is built from amino acids **only while respiration is occurring**, at a rate set by amino acids available and by energy release. The injured arm cell has a repair progress per run (fixed number of steps, deterministic), drawn as a visibly mending tissue (art states: injured, mending, mended, plus a words line "Repair: 3 of 8").
- **Stall rule:** repair needs release of at least half the need (`repair_min_release`, in data). With the table above, diabetes (48%) stalls and the others (60% or more) mend, slower when lower. This is narrow (48% vs 50%); see question 2.
- Tests: no respiration (glucose or oxygen off) -> no protein built even with amino acids present; amino acids off -> no building even with energy; healthy mends in the expected steps; diabetes stalls at Walk and Jog; the "mends slower when energy is lower" ordering for anemia, asthma and pancreas; the threshold boundary pinned both sides; determinism.

### Step 5: Athlete profile, the 3.4 message, "find the limiting factor" (Lessons 3.4 and 3.5) and the Phase 4 milestone
- **Athlete profile:** `athlete` becomes selectable (a labelled hypothetical profile) in the Activity panel and the Compare toggles from `athlete_profile` (3.4); it stays unreachable before 3.4 (test, matching `GuessModel`). The Dr. Walker 3.4 message already exists; add a one-line "Case closed: Elyse has started treatment." to the Evidence Board at 3.4 or later, wording neutral (names no condition or result) and shown whether or not the gate is open, as the message already is. The athlete assignment lands on the Activity panel set to the athlete profile.
- **Find the limiting factor** (`scripts/ui/limiting_factor_panel.gd`, `limiting_factor`, 3.5): a fixed, seeded list of scenario cards, each a profile + activity (+ an optional "small meal" factor, set by the card, not by the player). The player sees the cell numbers (need, fuel, oxygen, release) and presses one of four answer buttons: **Food**, **Oxygen**, **Enzymes**, **Activity**. **Check** compares with `EnergyBalance`'s limiter; a wrong answer gives a neutral nudge naming which number to look at, no penalty, retry, no score ladder. A fresh session starts at card 0 and walks the list in order (same rule as Guess).
  Example cards: healthy at Jog -> Oxygen; healthy at Jog after a small meal -> Food; the pancreas profile at Walk -> Enzymes; the athlete at Rest -> Activity (needs fully met, so the activity sets the release); the athlete at Jog -> Food (the athlete's oxygen is no longer the limit).
- Tests: every card's designed answer equals `EnergyBalance`'s limiter (the cards cannot drift from the model); determinism and order; no Elyse data reachable in the puzzle; the four answers are the only controls; athlete cards absent before 3.4; leak scan; keyboard flow.
- **Phase 4 milestone:** all of the above; README ticks the Phase 4 line; extend `web_smoke.js` to boot each of `lesson=3_1` to `3_5` and assert a new boot line `elyse: chapter3 ok ...` with no console errors and Escape still leaving once.

## 4. Test and release checks (every step)
`pwsh tests/run_tests.ps1` (11 existing suites at their totals plus the new ones), editor scan 0 errors, `bash tests/web/run_web_smoke.sh`, "Web Release" pack check (`release_check.py`, 0 placeholder paths, 0 code hits, 0 `tools/` files), screenshots at 1180x500 and the 360 px frame for each new view with labels checked. New suites, each with an expected total printed: `test_energy`, `test_activity`, `test_atoms`, `test_repair`, `test_limiting`.

## 5. Order and risk
1 -> 2 -> 3 -> 4 -> 5; Step 1 first because every later view reads `EnergyBalance`. Step 3 can move earlier if the reviewer prefers art first.
Risks: (a) the 48% vs 50% repair threshold is narrow, so a retune of diabetes would flip it (mitigation: the boundary test pins both sides, and the threshold lives in data); (b) the 1.5x oxygen ceiling and 2.5x fuel ceiling are my choices, not curriculum numbers, and exist only to make the athlete's advantage appear; (c) mitochondrion art is new (VectorCraft, placeholder-first, as in earlier phases); (d) the Body tab picker row is already full at 360 px, so Chapter 3 may need a second row or a fifth tab, which the overlap test will decide as in Phase 3.

## 6. Questions for the reviewer
1. §2: is a separate `EnergyBalance` (Walk numbers untouched) the right shape, and are Rest 0.5 / Jog 2.0, the 1.5x oxygen ceiling and the 2.5x fuel ceiling acceptable as tuning, given they exist to show why more red blood cells help?
2. Step 4: the GDD says the diabetes profile **stalls** repair. Do you want a hard stall below half the need (diabetes 48% stalls, anemia 61% only slows), or "slows a lot" with no threshold?
3. Step 5: is a neutral "Case closed" line on the Evidence Board at 3.4 or later acceptable whether or not the diagnosis was committed (it says only that treatment has started, as the Dr. Walker message does), or should it appear only after a commit?
4. Step 2: should the Rest/Jog panel live in the Body tab (a new picker button) or on the Patient side as the GDD's Scale 1 row says ("Patient: Rest/Jog toggle with heart and breath gauges")? I propose the Body tab, so the profile toggles and zoom paths are shared; the Patient tab would only link to it.
5. Step 3: if the adapters do not draw the CO₂ return and exhale, is a labelled schematic trail acceptable for the MVP?

## 7. Done before this plan (reviewer's two release follow-ups)
- `tests/web/web_smoke.js`: optional unlocked pass, reads `ELYSE_RELEASE_CODE` at run time, skips with a message when unset, scrubs the code from anything printed, never writes it to a file or a screenshot name. It opens the Lab Report, checks the grid, tries a wrong commit, commits diabetes, and checks Elyse's membrane view is bound, with no console errors. The game prints three new log lines for this (`lab report open`, `commit <id> ok=`, `membrane view for Elyse open`); they carry no code. I verified the pass end to end against a scratch export with a throwaway fixture hash (all checks passed), then deleted the scratch copy; I do not know the real or the development code and have not used either.
- `docs/RELEASE_CODE.md`: PowerShell 7 lines for Sean's one-time run, a "before go-live, run `tools/make_release_code.py` yourself" section saying the committed hash (c45ecc5) is a development value, and the stale "known gap until 2.4" section replaced (the 2.4 view and its earned-progress test exist).
