shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float speed = 1.;
varying float heat;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float t=TIME*speed*4.3+p.x*3.7+p.z*7.1;
	float h=clamp(VERTEX.y,0.,1.);
	float wind=sin(h*7.3-t*1.6)+sin(h*5.1-t*2.8)*.44;
	VERTEX.y*=.89+.13*sin(t*1.86)+.078*sin(t*2.87);
	VERTEX.x+=.127*h*h*wind;
	VERTEX.z+=.086*h*h*cos(h*3.7+t*1.4);
	heat=clamp(1.-h+.074*wind,0.,1.);
}
void fragment(){
	float center=.4+.6*pow(abs(dot(normalize(NORMAL),normalize(VIEW))),2.);
	vec3 upper=mix(vec3(1.,.18,.024),vec3(1.,.66,.061),smoothstep(0.,.6,heat));
	ALBEDO=mix(upper,vec3(1.,.98,.7),smoothstep(.25,.75,heat*center));
}
