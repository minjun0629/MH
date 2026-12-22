shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
uniform vec3 hue = vec3(1.,.68,.2);
uniform float speed = 1.;
uniform float focus = 1.;
uniform int mode = 0;
void fragment(){
	float t = TIME*speed;
	vec2 p=UV-vec2(.5);
	float a=atan(p.y,p.x+.000001);
	float r=length(p)*2.;
	float glow=0.;
	if(mode==0){
		float band=1.-smoothstep(.018,.038,abs(r-.625));
		float outer=1.-smoothstep(.005,.021,abs(r-.752));
		float wave=.67+.33*cos(3.*a-t*.83);
		float engraved= (1.-smoothstep(.01,.024,abs(r-.702))) * smoothstep(-.41,.52,cos(3.*a+t*.66));
		float center=exp(-r*r*10.);
		glow=.24*exp(-abs(r-.64)*9.)+.3*band+.62*outer*wave+.34*engraved+.53*center;
	}else if(mode==1){
		float stripe=pow(max(.0,sin(UV.x*TAU*14.+t*.4)),8.);
		float shimmer=pow(max(.0,sin(t*2.7+UV.y*3.64+sin(UV.x*TAU*5.))),4.);
		glow=(.21+.13*stripe+.059*shimmer)*pow(UV.y,2.7);
	}else{
		glow=exp(-abs(r-.72)*18.)*(.3+.8*smoothstep(.38,.97,cos(a*12.-t*2.)));
	}
	ALBEDO=hue;
	ALPHA=max(.0,glow)*focus;
}
