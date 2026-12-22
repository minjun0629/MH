shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float speed = 1.;
void vertex(){
	float a=TIME*speed*3.6+MODEL_MATRIX[3].x;
	float u=UV.x;
	VERTEX.y-=(.3+.13*sin(a+u*6.))*u;
	VERTEX.z+=sin(a+u*8.)*.17*u;
	VERTEX.x-=abs(UV.y-.5)*u*.54;
}
void fragment(){
	float l=abs(UV.y-.5);
	vec3 color=mix(vec3(.51,.056,.087),vec3(.95,.61,.16),smoothstep(.446,.48,l));
	ALBEDO=color*(.87+.13*sin(TIME*3.6*speed+UV.x*10.+MODEL_MATRIX[3].x));
}
