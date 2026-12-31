shader_type canvas_item;
// Draws the flame behind the ball, one whole pixel at a time and only in the fire colours. The tail breaks into
// pieces, since nothing fades by turning see-through.

const int MOST_POINTS = 24;
const float RIM = 11.5; // Next to the ball the flame is only orange, so its pale gold rim stays clear
const vec3 COLORS[5] = {
	vec3(255.0, 240.0, 176.0) / 255.0,
	vec3(255.0, 204.0, 92.0) / 255.0,
	vec3(255.0, 120.0, 40.0) / 255.0,
	vec3(200.0, 67.0, 28.0) / 255.0,
	vec3(90.0, 42.0, 32.0) / 255.0
};

uniform vec3 path[24]; // Places of the ball, and their age in seconds. The last one is the ball.
uniform int count = 0;
uniform float burn_time = 0.1;
uniform float radius = 8.0;
uniform int hottest = 0;
uniform float rise = 5.0;
uniform vec2 back = vec2(0.0, 1.0);
uniform float drawing = 0.0; // Grows by one with each drawing of the animation

varying vec2 place;

float hash(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 f = fract(at);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y) * 2.0 - 1.0;
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 pixel = floor(place) + 0.5;
	float heat = 0.0;
	for (int i = 1; i < count; i++) {
		vec3 older = path[i - 1];
		vec3 newer = path[i];
		older.y -= rise * older.z / burn_time;
		newer.y -= rise * newer.z / burn_time;
		vec2 way = newer.xy - older.xy;
		float along = clamp(dot(pixel - older.xy, way) / max(dot(way, way), 0.001), 0.0, 1.0);
		float age = clamp(mix(older.z, newer.z, along) / burn_time, 0.0, 1.0);
		float far = distance(pixel, older.xy + way * along) / (radius * (1.0 - 0.75 * age));
		heat = max(heat, (1.0 - far * far) * (1.0 - 0.8 * age));
	}
	if (heat <= 0.0) {
		discard;
	}
	vec2 flow = pixel - back * drawing * 5.0;
	float flicker = noise(flow * 0.16) * 0.6 + noise(flow * 0.37 + 19.0) * 0.4;
	heat += flicker * 0.45 * (1.0 - heat * 0.6);
	int step_down = heat > 0.72 ? 0 : heat > 0.50 ? 1 : heat > 0.27 ? 2 : heat > 0.12 ? 3 : 4;
	if (heat <= 0.06) {
		discard;
	}
	if (distance(pixel, path[count - 1].xy) < RIM) {
		step_down = max(step_down, 2);
	}
	COLOR = vec4(COLORS[max(step_down, hottest)], 1.0);
}
