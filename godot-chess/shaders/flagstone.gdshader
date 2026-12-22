shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
uniform sampler2D granite : repeat_enable, filter_linear_mipmap;
uniform sampler2D reflection : filter_linear, repeat_disable;
uniform vec3 dark = vec3(.135,.225,.278);
uniform vec3 pale = vec3(.32,.423,.466);
uniform vec3 gild = vec3(.835,.584,.281);
uniform vec3 edge_tint = vec3(.193,.594,.65);
uniform float polished = .84;
varying vec3 p;
varying vec3 loc;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	loc=VERTEX;
}
void fragment(){
	vec2 cell=floor(p.xz+vec2(.5));
	float light=mod(cell.x+cell.y+12.,2.);
	vec2 v=abs(loc.xz);
	float dist=max(v.x,v.y);
	float octagon=max(dist,(v.x+v.y)*.544);
	vec3 stone=texture(granite,p.xz*.243+fract(cell*vec2(.471,.653))).rgb;
	float vein=texture(granite,p.zx*.72+stone.b*.04).r;
	float gold=1.-smoothstep(.003,.0105,abs(octagon-.416));
	float corners=smoothstep(.644,.795,v.x+v.y);
	float large=1.-smoothstep(.008,.016,abs(octagon-.459));
	float knot=abs(v.x-.359)+abs(v.y-.359);
	float gem=1.-smoothstep(.024,.034,knot);
	float fall=1.-smoothstep(.403,.495,dist);
	vec3 color=mix(dark,pale,light)*(.72+.45*stone.r+.14*stone.b);
	color += .07*(vein-.47)+.075*(stone.r-.41);
	color = mix(color,gild,clamp(gold*(.15+corners*.85)+large*corners*.82+gem*.88,0.,1.));
	color *= .88+.12*fall;
	vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 eye=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	float face = max(0.,dot(eye,n));
	float upper = smoothstep(.22,.6,n.y);
	color = mix(dark*.54, color, upper);
	float sheen = pow(1.-face,2.);
	vec2 sample_pos=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+(stone.rb-.5)*.004;
	vec4 mirror = texture(reflection,sample_pos);
	color=mix(color,mirror.rgb,upper*mirror.a*(.109+.48*sheen)*polished);
	ALBEDO=color;
	EMISSION=color*(.68+.125*light) + upper * (vec3(.115,.154,.185)*sheen+edge_tint*gem*.18);
	ROUGHNESS=.31+.13*stone.b;
}
void light(){
	DIFFUSE_LIGHT+=LIGHT_COLOR/PI*ATTENUATION*max(dot(NORMAL,LIGHT),0.);
	float spec=pow(max(dot(NORMAL,normalize(VIEW+LIGHT)),.0),68.);
	SPECULAR_LIGHT+=LIGHT_COLOR/PI*ATTENUATION*spec*.24;
}
