shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform float warmth = 0.;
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
	ALBEDO=base+glow+star*smoothstep(.06,.27,sky.y)*.45;
}
