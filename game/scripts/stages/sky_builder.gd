class_name SkyBuilder
extends RefCounted
## Builds the pieces of a stage's sky: gradient, sun glow, haze, stars, clouds, aurora, snow,
## birds, Earth and foreground silhouettes. Everything is built once; nothing here runs per frame.

const DESIGN_HEIGHT := 720.0 ## the project's base viewport height
const STAR_WIDTH := 2800.0 ## stars and aurora are built this wide, anchored to the left
const SUN_PIXELS := 256
const AURORA_COLUMNS := 48
const AURORA_ROWS := 6
const AURORA_COLORS: Array[Color] = [Color("46ffb0"), Color("3fe0ff"), Color("9a7bff")]





## A felt-tip sun: one flat disc.
static func sun_rect(spec: StageSpec, anchor: Vector2) -> TextureRect:
	var disc := GradientTexture2D.new()
	disc.gradient = Shapes.gradient([0.0, 0.97, 1.0], [Ink.ORANGE, Ink.ORANGE, Color(Ink.ORANGE, 0.0)])
	disc.width = SUN_PIXELS
	disc.height = SUN_PIXELS
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	var rect := centered_rect(anchor, spec.sun_size)
	rect.texture = disc
	return rect


static func centered_rect(anchor: Vector2, size: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.anchor_left = anchor.x
	rect.anchor_right = anchor.x
	rect.anchor_top = anchor.y
	rect.anchor_bottom = anchor.y
	rect.offset_left = -size * 0.5
	rect.offset_right = size * 0.5
	rect.offset_top = -size * 0.5
	rect.offset_bottom = size * 0.5
	return rect



## Stars in three groups so each group can twinkle on its own. Returns the three meshes.
static func star_meshes(spec: StageSpec) -> Array[StageMesh]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4 + spec.terrain_seed
	var groups: Array[StageMesh] = [StageMesh.new(), StageMesh.new(), StageMesh.new()]
	var zone := spec.star_zone * DESIGN_HEIGHT
	for i in spec.star_count:
		var p := Vector2(rng.randf() * STAR_WIDTH, pow(rng.randf(), 1.25) * zone)
		var fade := 1.0 - p.y / zone * 0.85
		var radius := rng.randf_range(0.8, 1.9) * (1.0 + 0.8 * float(rng.randf() < 0.06))
		var color := DecorKit.with_alpha(spec.star_color, 0.8 * fade)
		var m := groups[i % 3]
		m.ellipse(p, radius, radius, color, color, 5)
		if radius > 1.9:
			m.ellipse(p, radius * 3.2, radius * 3.2, DecorKit.with_alpha(spec.star_color, 0.16 * fade), DecorKit.with_alpha(spec.star_color, 0.0), 8)
	return groups





## Three aurora curtains in highlighter colours. Returns one mesh per curtain, each with its own base y.
static func aurora_meshes() -> Array[StageMesh]:
	var out: Array[StageMesh] = []
	for k in 3:
		out.append(_aurora_curtain(k))
	return out


static func _aurora_curtain(k: int) -> StageMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + k
	var rows: Array[PackedVector2Array] = []
	var colors: Array[PackedColorArray] = []
	for r in AURORA_ROWS + 1:
		rows.append(PackedVector2Array())
		colors.append(PackedColorArray())
	var phase := rng.randf() * TAU
	var strength := PackedFloat32Array()
	for i in AURORA_COLUMNS + 1:
		strength.append(0.55 + 0.45 * sin(i * 0.9 + phase) * sin(i * 0.37 + k))
	for i in AURORA_COLUMNS + 1:
		var u := float(i) / AURORA_COLUMNS
		var x := -200.0 + u * STAR_WIDTH
		var bottom := sin(u * 7.0 + phase) * 40.0 + sin(u * 17.0 + k) * 12.0
		var height := (150.0 + 90.0 * sin(u * 5.0 + phase * 2.0)) * (0.8 + 0.2 * k)
		var base_color := _aurora_color(u * 2.0 + k * 0.4)
		for r in AURORA_ROWS + 1:
			var f := float(r) / AURORA_ROWS
			var alpha := 0.0
			if f < 0.18:
				alpha = f / 0.18
			else:
				alpha = pow(1.0 - (f - 0.18) / 0.82, 1.6)
			rows[r].append(Vector2(x, bottom - f * height))
			colors[r].append(DecorKit.with_alpha(base_color, alpha * 0.95 * clampf(strength[i], 0.1, 1.0)))
	var m := StageMesh.new()
	m.grid(rows, colors)
	return m


static func _aurora_color(t: float) -> Color:
	var f := fposmod(t, 3.0)
	var i := int(f)
	return AURORA_COLORS[i].lerp(AURORA_COLORS[(i + 1) % 3], smoothstep(0.0, 1.0, f - i))


## Falling snow as a particle emitter in screen space.
static func snow_particles(amount: int, speed: float, size: float, alpha: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(1500.0, 10.0)
	p.position = Vector2(640.0, -20.0)
	p.direction = Vector2(-0.3, 1.0)
	p.spread = 18.0
	p.initial_velocity_min = speed * 0.7
	p.initial_velocity_max = speed * 1.3
	p.gravity = Vector2.ZERO
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.3
	p.color = Color(Ink.DENSE, alpha)
	p.texture = Shapes.glow_texture(8, Color.WHITE)
	return p

