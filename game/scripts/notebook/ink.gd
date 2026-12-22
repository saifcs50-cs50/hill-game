class_name Ink
extends RefCounted
## The colours the art is painted in before the pen pass redraws it (see shaders/pen.gdshader).
## Greys are instructions, not colours: how much of the paper the pen covers. Anything saturated
## comes out as felt-tip. The stages' own paper and pen colours are in Paper.

# Greys for light paper, from bare to solid ink.
const BARE := Color(1.0, 1.0, 1.0)
const FAINT := Color(0.95, 0.95, 0.95) ## a thin outline against bare paper, no hatching
const OUTLINE := Color(0.85, 0.85, 0.85) ## a full outline, no hatching
const HATCH := Color(0.7, 0.7, 0.7)
const DENSE := Color(0.46, 0.46, 0.46)
const CROSS := Color(0.28, 0.28, 0.28) ## cross-hatched
const SOLID := Color(0.05, 0.05, 0.05)

# Felt-tip pens.
const RED := Color("ff5a4a")
const ORANGE := Color("ff9a3c")
const YELLOW := Color("ffd21f")
const YELLOW_LIGHT := Color("ffe36a")
const GREEN := Color("4cc26a")
const CYAN := Color("8fdcff")

## Text written on a felt-tip patch, which stays light on every paper.
const WRITING := Color("17256b")
