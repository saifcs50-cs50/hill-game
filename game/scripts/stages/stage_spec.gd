class_name StageSpec
extends RefCounted
## Pure data describing one stage: terrain-shape numbers, paper, ground, sky and parallax
## layers, and which decoration set to use. Built by StageLibrary; read by Terrain and Backdrop.
## Friction and gravity come from Catalog.STAGES (the shared contract), not from here.

# Identity and physics (copied from Catalog.STAGES)
var id := ""
var terrain_seed := 0
var bump_seed := 77 ## seed of the fine surface bumps
var friction := 1.0
var gravity := 820.0

# Terrain shape: "hills", "dunes", "icy" or "craters" (see TerrainShape)
var shape := "hills"
var flat_start := 700.0 ## everything before this x is perfectly flat
var flat_end := 2000.0 ## the terrain reaches full strength by this x
var ramp_floor := 0.45 ## strength at flat_end, grows towards 1.0 with distance
var ramp_dist := 14000.0 ## distance scale of the difficulty ramp
var noise_frequency := 0.0011
var shape_params := {}

# Paper and ground. Colours are Ink greys: how much pen the ground gets, not what it looks like.
var paper := Paper.graph()
var decor := "meadow" ## "meadow", "desert", "arctic" or "moon"
var ground_depths := PackedFloat32Array() ## rows of the ground fill, in px below the surface
var ground_colors: Array[Color] = [] ## one colour per row
var lit_color := Color.WHITE ## surface colour on slopes facing the light
var shade_color := Color.BLACK ## surface colour on slopes facing away
var light_dir := Vector2(0.55, -0.83) ## 2D direction towards the light (y up is negative)
var rim_color := Ink.SOLID ## the surface line
var rim_width := 4.5
var strata_color := Color.WHITE
var strata_count := 4
var pebble_colors: Array[Color] = []

# Sky
var sky_color := Ink.BARE
var sun_anchor := Vector2(0.72, 0.42)
var sun_size := 0.0 ## 0 = no sun
var star_count := 0
var star_zone := 0.42 ## stars fill this fraction of the screen height from the top
var star_color := Ink.SOLID
var aurora := false
var earth := false
var snow := false

## Parallax ridges, back to front: factor, base, amp, freq, kind, props, top and bottom colour.
var layers: Array[Dictionary] = []
