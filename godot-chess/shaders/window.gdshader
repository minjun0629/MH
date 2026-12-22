shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform float warmth = 0.;
uniform int climate = 0;
uniform float pace = 1.;
varying vec3 pos;

void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// A continuous skyline behind the rotunda. Pane mullions and columns are geometry.
float hash(vec2 p){
	return fract(sin(dot(p,vec2(128.73,613.53)))*4869.487);
}
void fragment(){
	vec3 ray=normalize(pos-CAMERA_POSITION_WORLD);
	vec2 sky=vec2(atan(ray.z,ray.x+.00001)/TAU,ray.y);
	vec2 horizon=vec2(sky.x*6.,sky.y);
	float mist=texture(fields,horizon*.77).r;
	float air=clamp(1.-abs(sky.y+.12)*1.31,0.,1.);
	vec3 base=mix(vec3(.045,.109,.193),vec3(.233,.46,.61),air*air);
	base=mix(base,mix(vec3(.16,.128,.247),vec3(.992,.599,.304),air*air),warmth);
	base*=.815+.41*mist;
	float lights=0.;
	for(int i=0; i<3; i++){
		float layer=float(i);
		vec2 p=vec2(horizon.x*32.+layer*144.,(sky.y+.48)*32.);
		float height=hash(vec2(floor(p.x),layer+3.))*4.+11.-2.*layer;
		if(p.y<height){
			base=mix(vec3(.054,.116,.167),vec3(.018,.031,.048),layer*.43);
			float lit=step(.788,hash(floor(p*vec2(2.,1.1))));
			lights=lit*(1.-smoothstep(.075,.27,length(fract(p*vec2(2.,1.1))-.5)));
		}
	}
	vec3 glow=vec3(1.,.614,.27)*lights;
	float star=step(.994,hash(floor(horizon*131.)))*(1.-smoothstep(.04,.21,length(fract(horizon*131.)-.5)));
	vec3 result=base+glow+star*smoothstep(.06,.27,sky.y)*.45;
	if(climate==2) {
		vec2 panes = vec2(sky.x*56., pos.y*.64);
		float time=TIME*pace;
		float drops=0.;
		for(int i=0;i<2;i++){
			vec2 flow=panes*vec2(8.,.7)+vec2(float(i)*44.,0.);
			float seed=hash(vec2(floor(flow.x),7.));
			flow.y+=seed*117.+time*(.16+.48*seed);
			vec2 loc=fract(flow)-vec2(.5,.22);
			float thread=(1.-smoothstep(.006,.033,abs(loc.x)))*(1.-smoothstep(0.,.69,loc.y))*step(0.,loc.y);
			drops+=step(.44,seed)*(.34*thread+(1.-smoothstep(.03,.18,length(loc*vec2(.94,6.)))));
		}
		result=mix(result*vec3(.46,.76,.92),vec3(.15,.24,.31),mist*.69)+drops*vec3(.18,.24,.33);
	} else if(climate!=0) {
		vec3 tint=climate==4 ? vec3(.99,.68,.53) : (climate==1 ? vec3(.98,.68,.325):vec3(.41,.73,.90));
		vec3 night=climate==4 ? vec3(.24,.14,.31) : vec3(.021,.09,.16);
		result=mix(night,tint,pow(air,2.))*(.88+.23*mist);
		for(int j=0;j<4;j++){
			float band=float(j);
			float x=sky.x*TAU+band;
			float ridge=sin(x*8.)*.065+cos(x*11.)*.035+sin(x*37.)*.014+sin(x*77.)*.007;
			if(ray.y<ridge-.068*band+.035)result=mix(night,tint,(4.-band)*.135);
		}
	}
	ALBEDO=result;
}
