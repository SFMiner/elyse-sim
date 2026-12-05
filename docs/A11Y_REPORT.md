# Accessibility report (Phase 5, step 5.3)

Measured on the 4.7.2 Web Release export, Chrome, 2026-12-05. Scripts: `tests/test_focus.gd` (headless),
`tests/web/a11y_check.js` (axe-core, the browser's accessibility tree, the live regions). Nothing here was tested with a real
screen reader (NVDA, JAWS, VoiceOver, ChromeVox); that needs a person. Sean decides what, if anything, to build from sections 3 and 4.

## 1. Keyboard (built and checked)

`test_focus.gd`, 27 checks, covers all 15 lessons, every visible tab of each, and the Lab Report open in 2.7 and 3.5
(through the fixture seam, never a code). 806 focusable controls were checked (all `Button`).

- Every one is reached by walking Tab (Godot's focus order) from the tab bar, and every walk ends at "Leave game": no keyboard trap.
  A planted button that sends Tab back to itself, and a planted unnamed button, are both caught.
- Every one has a name (its text); there is no icon-only control.
- Tab on "Leave game" leaves the game once, Tab on the tab bar does not, Escape leaves once (the sims-site rule).
- The focus ring is Godot's default theme: a 2 px light-grey outline (`#CCCCCC`). It is at least 3:1 against every button's own
  background (WCAG 1.4.11 and 2.4.7 are met) but it is thin. SimKit's own theme draws a 4 px yellow ring; Elyse does not use `SkTheme`
  or `SkA11y` at all (see 4).

## 2. What a screen reader gets now (measured)

The browser's accessibility tree for the running game page contains exactly:

| Role | Name |
|---|---|
| main | (none) |
| status, alert | (none: the two live regions, empty until something is announced) |
| heading | Elyse: Inside the Human Body |
| canvas | "Elyse: Inside the Human Body. A simulation. Press Tab to reach its controls. Press Escape to leave it." |
| static text | the canvas fallback, "Your browser cannot show this simulation." |

- **Controls the screen reader can see inside the game: 0.** All 806 buttons live in the canvas. Tab moves the focus ring on screen, but
  the screen reader hears nothing: it does not know a button, a tab or a result exists. Godot 4.7's own accessibility layer
  (AccessKit, `accessibility/general/accessibility_support`, currently Auto) produced no nodes in the web build.
- axe-core (WCAG 2.0, 2.1, 2.2, A and AA) finds **no violations** on the page shell, loading or running.
- The live regions work: `SkHost.announce()` reaches the polite and the urgent region (tested). **The game never calls it**
  (`grep announce scripts/` finds nothing), so they stay empty.
- The canvas fallback text is exposed as plain text to a screen reader and says the browser cannot show the game, which is false
  once the game runs. It comes from the vendored SimKit shell (`addons/simkit/deploy/shell.html`), shared with other games; not changed here.

So today a blind student can leave the game with Escape and nothing else: they can't tell what is on screen.

## 3. Estimate: porting the data-detectives announcer

What data-detectives does: `scripts/ui/announcer.gd` (85 lines) queues messages, joins those within 0.25 s, and sends them to the shell's
live regions; `main.gd` calls it on every focus change, screen change and result.

For Elyse most of the plumbing already exists: the SimKit shell has the same two live regions (`window.skAnnounce`) and
`SkHost.announce()` is the Godot side (working in the lean template, measured above). What is missing is the coalescing and the hooks.

| Piece | Size (estimate) |
|---|---|
| `scripts/ui/announcer.gd`, copied and pointed at `SkHost.announce` | 1 new file, about 85 lines |
| Hooks: tab change, focus change (`gui_focus_changed`, speak the control name and state), lesson change | `case_shell.gd`, about 20 lines |
| Hooks on results: Check feedback, Next step, repair step, commit, "Sort" moves | about 8 panels/views, 2 to 6 lines each |
| A spoken description for each drawn view that has no text of its own (Body modules, the cells, the mitochondrion, the tissue blocks, the gauges) | about 6 views, about 15 lines each |
| Tests: announcement per control class; every spoken string through the wording linter | 1 new test file (about 15 checks) and about 10 lines in `test_wording.gd` |
| Browser check that the live region receives the text | about 30 lines in `a11y_check.js` |

Risk: **lean template, low** (only `JavaScriptBridge.eval` and `Timer`, both already used by `SkHost`). **Over-announcing, medium** (a
sim that redraws often would chatter; the coalescing and a per-source key are the cure). **Wording, medium** (spoken text is new text:
it must be added to the linter so it cannot name a condition early). It is a text layer beside the canvas, not real semantics: a screen
reader user would still have no list of controls to browse, and nothing at all if the live regions are muted.

## 4. Settings the game does not offer yet

Elyse does not use `SkA11y`, so it has no text-size, high-contrast or reduced-motion setting and does not follow `prefers-reduced-motion`.
Step 5.4 reads what moves by itself before deciding what to wire in.

## 5. Touch targets (follow-up from 5.2)

The engine's tab-bar scroll arrows were 18 px wide. They are now 54 base px (44 CSS px at the smallest scale a phone gets), drawn as PNGs
(`assets/ui/tab_arrow_*.png`, made by `tools/make_tab_arrows.py`) and set as the tab container's `increment` and `decrement` icons. In a
view narrower than 700 base px the tabs get 16 px more padding top and bottom, so the arrows and tabs are 54 px tall too. The cost is two
more arrow taps to reach the last tab on a phone. `touch_check.js` taps through to Body (2.4) and Limiting factor (3.5) with them.
