class_name Layers
extends RefCounted
## Physics layers, matching the names in project settings.

const WORLD := 1
const PLAYERS := 2
const ZOMBIES := 4
## Present while a window has boards. Stops zombies, not bullets.
const WINDOW_BOARDS := 8
## Always present. Keeps players indoors; zombies climb through.
const WINDOW_FRAME := 16
## Targets for the "use" key only.
const INTERACT := 32

## What cameras draw, a separate set from the physics layers above. Everything else is on 1.
## Your own arms and gun, which mirrors must not show floating in the air.
const OWN_VIEW := 2
## Your own body, which only mirrors show.
const REFLECTION := 4
