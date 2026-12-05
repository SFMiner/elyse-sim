class_name Motion
extends RefCounted
## One place that says whether to skip animation. Reduced motion means end states without the movement in between:
## nothing is taken away (a pulse ring stays as a still ring, a stepped sequence keeps its steps and labels).
## The browser's "prefers-reduced-motion" setting is read through SimKit; there is no in-game setting yet.

## Tests set this to true or false to force a choice; null means follow the browser.
static var override: Variant = null


static func reduced() -> bool:
	if override != null:
		return bool(override)
	return SkHost.prefers_reduced_motion()
