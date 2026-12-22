shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float speed = 1.;
varying vec3 petals;
void vertex(){
	vec3 tint=INSTANCE_CUSTOM.xyz;
	float angle=tint.b*12.+.18*sin(TIME*speed+MODEL_MATRIX[3].x*.74);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.xy=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*VERTEX.xy*(.64+tint.g*.78);
	petals=mix(vec3(.29,.09,.18),vec3(1.,.75,.77),clamp(tint.x*.92+tint.b*.18,0.,1.));
}
void fragment(){
	vec2 p=UV*2.-1.;
	float radius=length(p);
	float lobe=.754+.18*cos(atan(p.y,p.x+.0001)*5.);
	if(radius>lobe)discard;
	ALBEDO=petals*(.73+radius*.31);
}
