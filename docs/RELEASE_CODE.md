# Release code for Elyse's results

Elyse's case results (Lab Report values, the diagnosis check, the membrane view for her case) open only when all of these hold:
1. The lesson is 2.7 or later, or `sandbox`.
2. The class link carries the right `release=<code>` (a teacher class setting).
3. Either `mode=projection` is on (teacher projecting; also the fallback for a lost save or a new device), or the student has earned it in this browser: sorted the evidence (1.3), opened all four condition cards (2.2), and run a standard test for each of the four profiles (2.4).

A missing code and a wrong code look the same to the student, and the locked message never names a condition.

## Decisions (Sean, relayed by the reviewer, 2026-12-04)
- "Out of sight, not secret" is acceptable for the `release` setting. The hidden teachers form (`/games/elyse/teachers`) and any class link carrying `release=` show the code to whoever has them. The yearly rotation below limits the damage.
- Skipping ahead with `lesson=` is fine for everything except Elyse's results.

## Known gap until the 2.4 comparison view exists
The comparison view with "Run standard test" arrives in a later phase. Until then the third earned step (a test for each profile) cannot be completed, so only projection mode plus the right code opens the results. This is expected. When the view is built, `GameState.record_compare_run(profile_id)` must be called after each test, and a test must drive the earned path through it.

## Yearly steps
1. `python tools/make_release_code.py` prints a new 20-character code once and writes only its hash to `data/release.json`. Copy the code from the terminal. Do not save it in any file in this repo (the repo is public).
2. In the live registry, set the single value of the Elyse `release` setting to that code. Back up the registry first, as the sims-site deployment doc says. `docs/registry_settings.json` shows the setting block with a `<SET_BY_SEAN>` placeholder.
3. Commit the new `data/release.json`.
4. Re-export with the Web Release preset, run `python tests/web/release_check.py build/release/index.pck` (0 placeholder paths, 0 code hits), then `import-game`.
5. Give teachers the new class link. Old links show the locked message.

The committed `data/release.json` was generated with the code thrown away, so until step 1 is done nothing opens in a release build.

## How it is checked
- `tests/test_gate.gd`: a matrix over lessons 2.7, 3.1, 3.5 and the sandbox against code, progress and projection cases; wrong code equals no code; step text never names a condition; Dr. Walker's 3.4 message still shows with the gate shut (it names no result); and a scan that hashes every code-shaped token in the repo against the stored hash.
- `tests/web/release_check.py <pck>` repeats the scan over the packed export.
- The browser smoke test checks the locked states only; the open states are covered by unit tests, because the smoke test must not know the real code.

## Limits
Everything the student's browser holds can be read by a determined person. This stops guessing and casual skipping.
