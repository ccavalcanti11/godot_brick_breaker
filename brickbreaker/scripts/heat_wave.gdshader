shader_type canvas_item;
// Hot air: everything behind the front of the wave wobbles by whole pixels, so the picture stays sharp.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float size = 160.0; // Width of the square this is drawn on, in pixels
uniform float radius = 0.0; // Where the front is
uniform float band = 24.0; // How far behind the front the air still wobbles
uniform vec3 front : source_color = vec3(1.0);
uniform vec3 back : source_color = vec3(1.0);

void fragment() {
	vec2 at = floor(UV * size) + 0.5 - size / 2.0;
	float behind = radius - length(at);
	if (behind < 0.0 || behind > band) {
		discard;
	}
	if (behind < 2.0) {
		COLOR = vec4(front, 1.0);
	} else if (behind < 3.0 || (behind > 8.0 && behind < 9.0 && band > 12.0)) {
		COLOR = vec4(back, 1.0);
	} else {
		float strength = 3.0 * (1.0 - behind / band);
		vec2 push = vec2(sin(at.y * 0.7 + radius * 0.3), cos(at.x * 0.45 + radius * 0.3)) * strength;
		COLOR = vec4(texture(screen, SCREEN_UV + round(push) * SCREEN_PIXEL_SIZE).rgb, 1.0);
	}
}
