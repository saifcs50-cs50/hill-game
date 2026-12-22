shader_type canvas_item;
// Redraws everything under it as a pen drawing on paper: outlines where the brightness jumps, hatching
// by brightness, and felt-tip colour where the art is saturated. White art is bare paper. On dark paper
// it is the other way round: black is bare and brighter art gets more chalk.
// Nine texture reads per pixel: five of the screen, four of a small noise texture.

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 view_size = vec2(1280.0, 720.0);
uniform vec3 sheet : source_color = vec3(1.0);
uniform vec3 rule : source_color = vec3(0.8);
uniform vec3 margin : source_color = vec3(0.8);
uniform vec3 ink : source_color = vec3(0.0);
uniform int ruling = 0; // Paper.Ruling: 0 plain, 1 graph, 2 ruled
uniform bool dark_paper = false;
uniform float wobble = 1.0;

const float NOISE_SIZE = 64.0;
const float REDRAWS_PER_SECOND = 5.0;
const float WOBBLE_PX = 5.0;
const float GRAPH_PX = 24.0;
const float LINE_PX = 36.0;
const float MARGIN_X = 30.0;
const float EDGE_REACH = 1.1;
const vec3 LUMA = vec3(0.3, 0.59, 0.11);

vec4 noise_at(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	return texture(noise, (cell + f * f * (3.0 - 2.0 * f) + 0.5) / NOISE_SIZE);
}

float luma_at(vec2 p) {
	return dot(texture(screen, p / view_size).rgb, LUMA);
}

float line_near(float at, float gap, float width) {
	float away = abs(fract(at / gap) - 0.5) * gap;
	return 1.0 - smoothstep(width * 0.5, width * 0.5 + 0.9, away);
}

vec3 ruled_sheet(vec2 p) {
	vec3 col = sheet;
	if (ruling == 1) {
		col = mix(col, rule, max(line_near(p.x, GRAPH_PX, 0.4), line_near(p.y, GRAPH_PX, 0.4)));
	} else if (ruling == 2) {
		col = mix(col, rule, line_near(p.y, LINE_PX, 0.8));
		float side = min(abs(p.x - MARGIN_X), abs(p.x - MARGIN_X - 5.0));
		col = mix(col, margin, 1.0 - smoothstep(0.5, 1.4, side));
	}
	return col;
}

void fragment() {
	vec2 p = SCREEN_UV * view_size;
	float redraw = mod(floor(TIME * REDRAWS_PER_SECOND), 61.0) * wobble;
	vec2 shake = noise_at(p * 0.035 + redraw * vec2(17.0, 29.0)).rg - 0.5;
	vec2 q = p + shake * WOBBLE_PX;
	vec4 grain = noise_at(p * 0.14);
	float drift = (noise_at(p * 0.03).b - 0.5) * 7.0;

	vec3 art = texture(screen, q / view_size).rgb;
	float luma = dot(art, LUMA);
	float tone = dark_paper ? 1.0 - luma : luma;
	float saturation = max(art.r, max(art.g, art.b)) - min(art.r, min(art.g, art.b));
	vec3 paper = ruled_sheet(p);

	float slant = dot(p, vec2(0.697, 0.717)) + drift;
	float marks = line_near(slant, 9.0, 1.1) * step(tone, 0.80);
	marks = max(marks, line_near(slant, 4.5, 1.1) * step(tone, 0.56));
	marks = max(marks, line_near(dot(p, vec2(-0.666, 0.746)) + drift, 6.0, 1.2) * step(tone, 0.36));
	marks *= 0.55 + 0.45 * grain.r;
	marks = max(marks, step(tone, 0.13) * 0.92);
	vec3 col = mix(paper, ink, marks * 0.8);

	float streak = noise_at(vec2(dot(p, vec2(0.245, 0.245)), dot(p, vec2(-0.021, 0.021)))).a;
	vec3 felt = mix(art, vec3(1.0), 0.06) * (0.90 + 0.14 * streak);
	col = mix(col, dark_paper ? felt : felt * paper, smoothstep(0.20, 0.30, saturation));

	vec2 slope = vec2(
		luma_at(q + vec2(EDGE_REACH, 0.0)) - luma_at(q - vec2(EDGE_REACH, 0.0)),
		luma_at(q + vec2(0.0, EDGE_REACH)) - luma_at(q - vec2(0.0, EDGE_REACH)));
	float outline = smoothstep(0.05, 0.13, length(slope));
	col = mix(col, dark_paper ? ink : ink * 0.75, outline * (0.75 + 0.25 * grain.g));
	COLOR = vec4(col, 1.0);
}
