# Release code for Elyse's results

Elyse's case results (Lab Report values, the diagnosis check, the membrane view for her case) open only when all of these hold:
1. The lesson is 2.7 or later, or `sandbox`.
2. The class link carries the right `release=<code>` (a teacher class setting).
3. Either `mode=projection` is on (teacher projecting; also the fallback for a lost save or a new device), or the student has earned it in this browser: sorted the evidence (1.3), opened all four condition cards (2.2), and run a standard test for each of the four profiles (2.4).

A missing code and a wrong code look the same to the student, and the locked message never names a condition.

## Decisions (Sean, relayed by the reviewer, 2026-12-04)
- "Out of sight, not secret" is acceptable for the `release` setting. The hidden teachers form (`/games/elyse/teachers`) and any class link carrying `release=` show the code to whoever has them. The yearly rotation below limits the damage.
- Skipping ahead with `lesson=` is fine for everything except Elyse's results.

## Earned progress is now reachable
The Body tab's Compare section (from Lesson 2.4) calls `GameState.record_compare_run(profile_id)` after each finished standard test, and `tests/test_compare.gd` drives that through the real view. So a student can earn the results without projection mode; projection mode plus the right code stays the fallback for a lost save or a new device.

## Yearly steps
1. `python tools/make_release_code.py` prints a new 20-character code once and writes only its hash to `data/release.json`. Copy the code from the terminal. Do not save it in any file in this repo (the repo is public).
2. In the live registry, set the single value of the Elyse `release` setting to that code. Back up the registry first, as the sims-site deployment doc says. `docs/registry_settings.json` shows the setting block with a `<SET_BY_SEAN>` placeholder.
3. Commit the new `data/release.json`.
4. Re-export with the Web Release preset, run `python tests/web/release_check.py build/release/index.pck` (0 placeholder paths, 0 code hits), then `import-game`.
5. Give teachers the new class link. Old links show the locked message.

## Before go-live: replace the committed hash (Sean, yourself)
`data/release.json` already carries a hash, made during development (commit c45ecc5). Whoever ran that step may have seen the code it was made from, and no agent transcript should hold the live one. **Before go-live, run `tools/make_release_code.py` yourself** (yearly step 1), commit the new `data/release.json`, and set the printed code in the registry. Until then treat the committed hash as a development value: do not put a class link with a real `release=` in front of students. If an agent knows the development code, it must not repeat it to anyone.

## How it is checked
- `tests/test_gate.gd`: a matrix over lessons 2.7, 3.1, 3.5 and the sandbox against code, progress and projection cases; wrong code equals no code; step text never names a condition; Dr. Walker's 3.4 message still shows with the gate shut (it names no result); and a scan that hashes every code-shaped token in the repo against the stored hash.
- `tests/web/release_check.py <pck>` repeats the scan over the packed export.
- The browser smoke test checks the locked states always. It checks the open states (Lab Report, wrong commit refused, diabetes commit accepted, Elyse's membrane view bound) only when you give it the code in `ELYSE_RELEASE_CODE`; see the next section. The unit tests cover the open states without the real code.

## Limits
Everything the student's browser holds can be read by a determined person. This stops guessing and casual skipping.

## Unlocked browser check (run once after step 1)
`tests/web/web_smoke.js` has an optional last pass. With `ELYSE_RELEASE_CODE` set, it opens `lesson=3_5&mode=projection&release=<code>`, opens the Lab Report, checks the grid, tries a wrong commit (refused), commits diabetes (accepted), and checks that Elyse's membrane view is bound with no console errors. Without the variable it prints `SKIP` and everything else runs as before. The code goes only into that page address in memory: it is never written to a file, a log or a screenshot name, and anything printed is scrubbed of it. The screenshots it saves (`shots/web-elyse-unlocked-*.png`) show Elyse's numbers, not the code; `shots/` is not committed.

Run it after the new `data/release.json` is saved (the export packs that file). In PowerShell 7, from the project folder:

```powershell
$secure = Read-Host "Release code" -AsSecureString
$env:ELYSE_RELEASE_CODE = [System.Net.NetworkCredential]::new("", $secure).Password
bash tests/web/run_web_smoke.sh
Remove-Item Env:ELYSE_RELEASE_CODE
```

`ALL BROWSER CHECKS PASSED` at the end means the open path works with the real code. If the first unlocked line fails ("the case opens with the real code"), the code and `data/release.json` do not match. The click positions in the script were measured at the 1180x500 frame; if the layout moves, update the constants at the top of the file.
