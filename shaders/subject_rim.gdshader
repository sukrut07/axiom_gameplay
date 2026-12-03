shader_type canvas_item;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec4 body = texture(TEXTURE, UV);
	float rim = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			rim = max(rim, texture(TEXTURE, UV + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE).a);
		}
	}
	COLOR = vec4(mix(vec3(0.68, 0.90, 0.84), body.rgb, body.a), max(body.a, rim * 0.88)) * tint;
}
