shader_type canvas_item;
// Makes the Heated bat glow by swapping its colours: the wire pulses, and after a hit the ice turns to fire.

uniform vec4 glow : source_color = vec4(1.0, 0.471, 0.157, 1.0);
uniform bool struck = false;

const vec3 WIRE = vec3(255.0, 120.0, 40.0) / 255.0;
const vec3 ICE = vec3(220.0, 250.0, 255.0) / 255.0;
const vec3 DEEP_ICE = vec3(63.0, 143.0, 216.0) / 255.0;
const vec3 PALE_GOLD = vec3(255.0, 240.0, 176.0) / 255.0;
const vec3 GOLD = vec3(255.0, 204.0, 92.0) / 255.0;

bool is_color(vec3 color, vec3 wanted) {
	return distance(color, wanted) < 0.02;
}

void fragment() {
	vec3 color = COLOR.rgb;
	if (struck) {
		if (is_color(color, ICE)) {
			COLOR.rgb = PALE_GOLD;
		} else if (is_color(color, DEEP_ICE)) {
			COLOR.rgb = GOLD;
		}
	} else if (is_color(color, WIRE)) {
		COLOR.rgb = glow.rgb;
	}
}
