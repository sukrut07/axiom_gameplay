shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 focus = vec2(0.5);
uniform float strength : hint_range(0.0,1.0) = 0.0;
uniform float motion = 0.0;
void fragment() {
	vec2 ray = SCREEN_UV - focus;
	float angle = atan(ray.y, ray.x);
	float spokes = pow(max(0.0, cos(angle * 31.0 + sin(angle * 13.0))), 18.0);
	float crack = pow(max(0.0, cos(angle * 7.0 + sin(length(ray)*25.0)*0.18)), 100.0);
	vec2 uv = focus + ray * (1.0 - strength * motion * 0.07);
	uv += ray * crack * strength * motion * 0.012;
	vec3 rgb = texture(scene, uv).rgb;
	float grey = dot(rgb, vec3(0.30,0.59,0.11));
	rgb = mix(rgb, vec3(grey)*vec3(0.86,0.96,1.08), strength*0.58);
	rgb += vec3(0.35,0.65,0.70)*strength*motion*(spokes*smoothstep(0.18,0.65,length(ray)) + crack*0.35);
	COLOR = vec4(rgb,1.0);
}
