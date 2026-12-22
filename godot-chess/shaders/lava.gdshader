shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D rock : repeat_enable, filter_linear_mipmap;
uniform float speed = 1.;
varying vec3 p;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 uv=p.xz*.086;
	float t=TIME*.008*speed;
	vec2 f=texture(rock,uv*.55+vec2(t,-t*.25)).rg;
	float n=texture(rock,uv+f*.265+vec2(-t,.13*t)).r;
	float v=texture(rock,uv*2.8+n*.117-vec2(-t,.22*t)).r;
	float flow=abs(n+.245*v-.61);
	float seam=1.-smoothstep(.006,.034,flow);
	float molten=1.-smoothstep(.0,.124,flow);
	vec3 crust=mix(vec3(.055,.011,.02),vec3(.26,.024,.004),v);
	vec3 magma=mix(vec3(.78,.074,.007),vec3(1.2,.64,.039),seam);
	ALBEDO=mix(crust,magma,molten*molten);
}
