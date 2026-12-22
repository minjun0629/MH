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
		float band=1.-smoothstep(.008,.026,abs(r-.652));
		float arcs=1.-smoothstep(.007,.019,abs(r-.753));
		float scale=cos(a*4.+t*1.45);
		float dart=1.-smoothstep(.008,.026,abs(r-.824+pow(abs(sin(a*2.)),.65)*.15));
		float core=1.-smoothstep(.0,.065,abs(abs(p.x)+abs(p.y)-.144));
		float star=.88*smoothstep(.817,.982,cos(a*8.-t*.37))*smoothstep(.67,.74,r)*(1.-smoothstep(.78,.89,r));
		glow=.49*exp(-abs(r-.662)*8.)+band*.85+arcs*smoothstep(-.5,.03,scale)+star+dart*smoothstep(.939,.98,cos(a*4.))*1.1+core*.95+.165*(1.-r);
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
