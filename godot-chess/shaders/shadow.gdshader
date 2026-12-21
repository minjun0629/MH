shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled;
uniform float radius = .35;
uniform float density = 1.0;
void fragment(){
	vec2 p = (UV-.5)*2.;
	float a=length(p);
	float contact=1.-smoothstep(radius*.87,radius*1.28,a);
	float occlusion=exp(-5.8*a*a);
	vec2 fall=vec2(p.x-.19,p.y-.13);
	float cast=exp(-6.*dot(fall,fall));
	float amount=clamp(.49*contact+.35*occlusion+.22*cast,0.,.92);
	ALBEDO=vec3(1.)-vec3(.96,.96,.9)*amount*density;
	ALPHA=1.;
}
