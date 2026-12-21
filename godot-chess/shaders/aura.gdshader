shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 amber = vec3(1.,.48,.1);
uniform float strength = .78;
uniform float speed = 1.;
uniform float seed = 1.;
varying float wave;
void vertex(){
	wave=.87+.055*sin(TIME*speed*3.9+seed)+.07*cos(TIME*speed*6.7+seed);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.xy*=wave;
}
void fragment(){
	float r=length(UV-.5)*2.;
	float glow=exp(-4.*r)+.15*exp(-7.*r*r)+exp(-17.*r)*.78;
	ALBEDO=amber;
	ALPHA=strength*wave*glow*(1.-smoothstep(.62,1.,r));
}
