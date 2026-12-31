shader_type canvas_item;
// Fills a sprite with one flat colour, and leaves out rows of pixels so that it breaks up into streaks.

uniform vec4 tint : source_color;
uniform int kept_rows = 4; // Of every 4 rows on the screen

void fragment() {
	if (texture(TEXTURE, UV).a < 0.5 || int(FRAGCOORD.y) % 4 >= kept_rows) {
		discard;
	}
	COLOR = tint;
}
