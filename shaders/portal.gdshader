shader_type canvas_item;
uniform vec4 tint : source_color = vec4(.45,.98,.78,1.);
uniform float power : hint_range(0.0,1.0)=1.;
void fragment(){
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	float a=atan(p.y,p.x);
	float ripple=0.035*sin(a*5.+TIME*2.)+0.018*cos(a*9.-TIME);
	float ring=abs(r-.74-ripple);
	float rim=.018/max(.009,ring);
	float arms=.5+.5*sin(a*3.-r*19.+TIME*3.);
	float inside=(1.-smoothstep(.0,.74,r))*(.12+.44*pow(arms,3.));
	float alpha=clamp(rim*.7+inside,.0,1.)*(1.-smoothstep(.86,1.,r));
	COLOR=vec4(mix(tint.rgb,vec3(1.),clamp(rim-.6,.0,.85))*(.45+.55*power),alpha*(.45+.55*power));
}
