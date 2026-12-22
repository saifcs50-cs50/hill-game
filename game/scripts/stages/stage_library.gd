class_name StageLibrary
extends RefCounted
## The four launch stages as StageSpec data. Friction and gravity are read from
## Catalog.STAGES so the shared contract stays the single source of truth.

static var _cache := {}


## Returns the spec for a stage id; unknown ids fall back to the meadow.
static func get_spec(stage_id: String) -> StageSpec:
	if not Catalog.STAGES.has(stage_id):
		push_warning("Unknown stage '%s', using meadow" % stage_id)
		stage_id = "meadow"
	if not _cache.has(stage_id):
		var spec: StageSpec
		match stage_id:
			"desert":
				spec = _desert()
			"arctic":
				spec = _arctic()
			"moon":
				spec = _moon()
			_:
				spec = _meadow()
		spec.id = stage_id
		spec.friction = float(Catalog.STAGES[stage_id]["friction"])
		spec.gravity = float(Catalog.STAGES[stage_id]["gravity"])
		_cache[stage_id] = spec
	return _cache[stage_id]


static func _ridge(factor: float, base: float, amp: float, freq: float, kind: String, props: String, top: Color, bottom: Color) -> Dictionary:
	return {"factor": factor, "base": base, "amp": amp, "freq": freq, "kind": kind,
		"props": props, "top": top, "bottom": bottom}


static func _meadow() -> StageSpec:
	var s := StageSpec.new()
	s.terrain_seed = 20261002
	s.shape = "hills"
	s.noise_frequency = 0.0011
	s.decor = "meadow"
	s.paper = Paper.graph()
	s.ground_depths = PackedFloat32Array([0.0, 22.0, 110.0, 520.0, 1700.0])
	s.ground_colors = [Ink.HATCH, Ink.HATCH, Color(0.87, 0.87, 0.87), Ink.BARE, Ink.BARE]
	s.lit_color = Ink.HATCH
	s.shade_color = Color(0.5, 0.5, 0.5)
	s.light_dir = Vector2(0.6, -0.8).normalized()
	s.rim_color = Ink.SOLID
	s.strata_color = Ink.OUTLINE
	s.strata_count = 5
	s.pebble_colors = [Ink.FAINT, Color(0.6, 0.6, 0.6), Ink.FAINT, Color(0.6, 0.6, 0.6)]
	s.layers = [
		_ridge(0.03, 0.63, 150.0, 0.0021, "jagged", "", Ink.OUTLINE, Ink.OUTLINE),
		_ridge(0.08, 0.66, 95.0, 0.0026, "smooth", "windmill", Color(0.99, 0.99, 0.99), Color(0.99, 0.99, 0.99)),
		_ridge(0.16, 0.7, 75.0, 0.003, "smooth", "pines", Ink.OUTLINE, Ink.OUTLINE),
		_ridge(0.3, 0.75, 60.0, 0.0036, "smooth", "pines", Ink.HATCH, Color(0.76, 0.76, 0.76)),
	]
	return s


static func _desert() -> StageSpec:
	var s := StageSpec.new()
	s.terrain_seed = 5150771
	s.bump_seed = 31
	s.shape = "dunes"
	s.noise_frequency = 0.0004
	s.ramp_floor = 0.5
	s.ramp_dist = 12000.0
	s.shape_params = {"wavelength": 3100.0, "crest": 300.0, "roll": 70.0}
	s.decor = "desert"
	s.paper = Paper.legal_pad()
	s.ground_depths = PackedFloat32Array([0.0, 24.0, 120.0, 560.0, 1700.0])
	s.ground_colors = [Ink.OUTLINE, Ink.OUTLINE, Ink.OUTLINE, Ink.BARE, Ink.BARE]
	s.lit_color = Ink.FAINT
	s.shade_color = Ink.HATCH
	s.light_dir = Vector2(0.7, -0.7).normalized()
	s.rim_color = Ink.SOLID
	s.rim_width = 3.5
	s.strata_color = Ink.SOLID
	s.strata_count = 6
	s.pebble_colors = [Ink.FAINT, Ink.HATCH, Ink.DENSE, Ink.FAINT]
	s.sun_size = 190.0
	s.layers = [
		_ridge(0.03, 0.6, 95.0, 0.0017, "mesa", "", Ink.OUTLINE, Ink.OUTLINE),
		_ridge(0.08, 0.66, 70.0, 0.002, "dune", "", Ink.BARE, Ink.BARE),
		_ridge(0.16, 0.71, 56.0, 0.0024, "dune", "cacti", Ink.OUTLINE, Ink.OUTLINE),
		_ridge(0.3, 0.77, 46.0, 0.003, "dune", "cacti", Ink.HATCH, Ink.OUTLINE),
	]
	return s


static func _arctic() -> StageSpec:
	var s := StageSpec.new()
	s.terrain_seed = 90210
	s.bump_seed = 53
	s.shape = "icy"
	s.noise_frequency = 0.0013
	s.ramp_floor = 0.5
	s.shape_params = {"flat_scale": 0.03, "mask_frequency": 0.00052}
	s.decor = "arctic"
	s.paper = Paper.plain()
	s.ground_depths = PackedFloat32Array([0.0, 26.0, 70.0, 130.0, 560.0, 1700.0])
	s.ground_colors = [Ink.BARE, Ink.BARE, Ink.OUTLINE, Ink.HATCH, Ink.HATCH, Ink.BARE]
	s.lit_color = Ink.BARE
	s.shade_color = Ink.OUTLINE
	s.light_dir = Vector2(-0.45, -0.89).normalized()
	s.rim_color = Ink.SOLID
	s.rim_width = 4.0
	s.strata_color = Ink.HATCH
	s.strata_count = 5
	s.pebble_colors = [Ink.BARE, Ink.FAINT, Ink.OUTLINE, Ink.BARE]
	s.aurora = true
	s.snow = true
	s.star_count = 90
	s.star_zone = 0.5
	s.star_color = Ink.DENSE
	s.layers = [
		_ridge(0.03, 0.62, 140.0, 0.0019, "jagged", "", Ink.OUTLINE, Ink.BARE),
		_ridge(0.08, 0.67, 90.0, 0.0025, "smooth", "snow_pines", Ink.FAINT, Ink.BARE),
		_ridge(0.16, 0.71, 70.0, 0.003, "smooth", "snow_pines", Ink.OUTLINE, Ink.BARE),
		_ridge(0.3, 0.76, 56.0, 0.0036, "smooth", "snow_pines", Ink.HATCH, Ink.BARE),
	]
	return s


## Black paper: here a brighter colour means more chalk, and black is left bare.
static func _moon() -> StageSpec:
	var s := StageSpec.new()
	s.terrain_seed = 1969072
	s.bump_seed = 97
	s.shape = "craters"
	s.noise_frequency = 0.0008
	s.ramp_floor = 0.5
	s.shape_params = {"cell": 3400.0, "crater_chance": 0.6, "ramp_chance": 0.9}
	s.decor = "moon"
	s.paper = Paper.black()
	s.ground_depths = PackedFloat32Array([0.0, 20.0, 110.0, 540.0, 1700.0])
	s.ground_colors = [Color(0.5, 0.5, 0.5), Color(0.44, 0.44, 0.44), Color(0.3, 0.3, 0.3), Color.BLACK, Color.BLACK]
	s.lit_color = Color(0.7, 0.7, 0.7)
	s.shade_color = Color(0.26, 0.26, 0.26)
	s.light_dir = Vector2(0.75, -0.66).normalized()
	s.rim_color = Color.WHITE
	s.rim_width = 3.5
	s.strata_color = Color(0.6, 0.6, 0.6)
	s.strata_count = 4
	s.pebble_colors = [Color(0.5, 0.5, 0.5), Color(0.24, 0.24, 0.24), Color(0.12, 0.12, 0.12), Color(0.6, 0.6, 0.6)]
	s.earth = true
	s.sky_color = Color.BLACK
	s.star_count = 260
	s.star_zone = 0.8
	s.star_color = Color.WHITE
	s.layers = [
		_ridge(0.03, 0.62, 120.0, 0.0018, "crag", "", Color(0.12, 0.12, 0.12), Color.BLACK),
		_ridge(0.08, 0.67, 85.0, 0.0023, "crag", "", Color.BLACK, Color.BLACK),
		_ridge(0.16, 0.72, 66.0, 0.003, "crag", "", Color(0.14, 0.14, 0.14), Color.BLACK),
		_ridge(0.3, 0.77, 50.0, 0.0038, "crag", "", Color(0.26, 0.26, 0.26), Color(0.12, 0.12, 0.12)),
	]
	return s
