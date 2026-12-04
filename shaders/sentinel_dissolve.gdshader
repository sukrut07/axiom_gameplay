shader_type canvas_item;

uniform float progress : hint_range(0,1) = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV) * tint;
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE / 2.0);
	float threshold = fract(sin(dot(cell, vec2(17.3, 73.1))) * 437.5);
	float edge = smoothstep(threshold - 0.12, threshold, progress);
	pixel.rgb = mix(pixel.rgb, vec3(0.72, 0.97, 0.91), edge);
	pixel.a *= step(progress, threshold);
	COLOR = pixel;
}
