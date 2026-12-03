shader_type canvas_item;
uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_nearest;
uniform float progress : hint_range(0.0,1.0)=1.;
uniform vec2 origin=vec2(.5);
void fragment(){
	vec2 offset=SCREEN_UV-origin;
	vec2 radial=offset*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	float radius=length(radial);
	float band=(1.-smoothstep(.0,.038,abs(radius-progress*.88)))*(1.-progress);
	vec2 shift=offset/max(radius,.004)*band*.008;
	COLOR=texture(scene_color,clamp(SCREEN_UV+shift,vec2(0.),vec2(1.)));
}
