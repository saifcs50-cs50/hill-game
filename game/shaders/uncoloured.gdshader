shader_type canvas_item;
// For a CanvasGroup: `colour` 0 leaves only the brightness, so the pen pass draws it but does not colour it in.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float colour = 1.0;

void fragment() {
	vec4 art = textureLod(screen, SCREEN_UV, 0.0);
	if (art.a > 0.0001) {
		art.rgb /= art.a;
	}
	float luma = dot(art.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(vec3(mix(luma, 1.0, 0.3)), art.rgb, colour), art.a);
}
