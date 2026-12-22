shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
uniform vec3 color = vec3(.9,.82,.55);
uniform float speed = 1.;
uniform float height = 8.;
uniform float stretch = 1.;
uniform float spread = 1.;
uniform float sway = 1.;
uniform float tint = .9;
uniform bool petals = false;
varying float alpha;
void vertex(){
	float k=INSTANCE_CUSTOM.x;
	float t=TIME*speed;
	float y=fract(INSTANCE_CUSTOM.y+t*(.7+k*.4));
	vec3 p=MODEL_MATRIX[3].xyz;
	p.x+=sin(t*5.+k*66.)*sway;
	p.y+=height*(y-.5);
	p.z+=cos(t*2.+k*46.)*sway;
	alpha=smoothstep(.0,.165,y)*(1.-smoothstep(.76,1.,y))*(.5+.5*k)*tint;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(p,1.));
	VERTEX.xy*=vec2(1.,stretch)*(.44+.72*k)*spread;
	if(petals){
		float angle=k*60.+t*(28.+8.*k);
		VERTEX.x*=.77+.21*sin(angle);
		VERTEX.xy=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*VERTEX.xy;
	}
	VERTEX.x+=(.5-UV.y)*max(0.,stretch-3.)*.0009;
}
void fragment(){
	float r=length(UV-.5)*2.;
	ALBEDO=color;
	ALPHA=alpha*(1.-smoothstep(petals ? .48:.04,.87,r));
}
