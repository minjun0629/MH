shader_type canvas_item;
varying vec2 xy;
uniform vec2 bounds = vec2(0.,100.);
void vertex(){
	xy = VERTEX;
}
void fragment(){
	float t = clamp((xy.y-bounds.x)/(bounds.y-bounds.x),0.,1.);
	vec3 top = vec3(.95,.77,.48);
	vec3 gleam= vec3(1.,.95,.81);
	vec3 bottom= vec3(.75,.49,.23);
	vec3 color=mix(top,gleam,smoothstep(0.,.38,t));
	color=mix(color,bottom,smoothstep(.38,.97,t));
	COLOR.rgb=color;
}
