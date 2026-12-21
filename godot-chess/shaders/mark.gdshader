shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
uniform vec3 tint = vec3(1.,.8,.4);
uniform float tint_alpha = .24;
uniform int mode = 0;
uniform float drift = 1.;

void fragment(){
	vec2 d=abs(UV-.5);
	float box=max(d.x,d.y);
	float r=length(d);
	float pulse=.5+.5*sin(TIME*3.);
	float edge=1.-smoothstep(.008,.019,abs(box-.463));
	float slash=1.-smoothstep(.278,.289,min(d.x,d.y));
	vec3 color=tint;
	float alpha=tint_alpha;
	if(mode==1) { // open square
		float halo=1.-smoothstep(.076,.174,r);
		float dot=1.-smoothstep(.078,.091,r);
		float ring=1.-smoothstep(.012,.024,abs(r-.15));
		alpha=halo*.44+dot+ring*.9;
		color=mix(vec3(.048,.156,.124),tint,max(dot,ring));
	}else if(mode==2){ // capture
		float band=1.-smoothstep(.015,.029,abs(r-.43));
		alpha+=band*.93+edge*.36*slash;
	}else if(mode==3){ // selection
		alpha+=edge*.57+edge*.45*slash+.08*pulse*drift;
	}else if(mode==4){ // check
		alpha+=.29*edge+.21*drift*pulse;
	}else if(mode==5){ // hover
		alpha+=.72*edge*slash;
	}else{
		alpha+=.52*edge*slash;
	}
	ALBEDO=color;
	ALPHA=clamp(alpha,0.,1.);
}
