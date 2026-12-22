shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 zenith = vec3(.04,.1,.26);
uniform vec3 dawn = vec3(.83,.69,.57);
uniform vec3 deep = vec3(.016,.065,.115);
uniform vec3 haze = vec3(.147,.341,.49);
uniform vec3 sun_tint = vec3(1.,.8,.59);
uniform float speed = 1.;
uniform int season = 0;
varying vec3 pos;
void vertex() {
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float hash(vec2 p){
	return fract(sin(dot(p,vec2(119.334,481.76)))*4657.359);
}
float clouds(vec2 uv){
	vec2 dir = vec2(.00095,.00061)*TIME*speed;
	float low = texture(grain,uv+dir).r;
	float high = texture(grain,uv*2.36-dir*.81+low*.027).r;
	float tiny = texture(grain,uv*5.32+dir*.8+high*.023).b;
	return smoothstep(.274,.715,low*.50+high*.36+tiny*.23);
}
void fragment(){
	vec3 d = normalize(pos-CAMERA_POSITION_WORLD);
	vec3 sun = normalize(vec3(-.44,.112,-.9));
	float a = max(0.,dot(d,sun));
	vec2 uv = d.xz/(.23+abs(d.y))*.335;
	float c = clouds(uv);
	float wisps = clouds(uv*.49 + vec2(.42,.21));
	float f = smoothstep(-.012,.54,d.y);
	vec3 top = mix(dawn,zenith, pow(f,.54));
	vec3 sky = mix(deep,haze,c*.43+wisps*.44);
	float horizon = smoothstep(-.515,.027,d.y);
	sky = mix(sky, top, horizon);
	sky += (wisps-.53)*(.19+.16*c)*smoothstep(.01,.52,d.y);
	sky += (c-.4)*horizon*.118;
	sky+=sun_tint*(.29*pow(a,17.)+.6*pow(a,275.)+.58*smoothstep(.9966,.99698,a));
	vec2 star_uv=d.xy*132./(.85+abs(d.z));
	sky+=smoothstep(.994,.9998,hash(floor(star_uv)))*(1.-smoothstep(.035,.16,length(fract(star_uv)-.5)))*smoothstep(.02,.23,d.y);
	if(season==1) {
		float polar=d.y-.42-.14*sin(11.*d.x+sin(d.z*12.+TIME*.042*speed)*.58);
		sky+=exp(-14.*abs(polar))*.24*vec3(.12,1.,.77)*smoothstep(.0,.38,c);
	} else if(season==2){
		float veins=1.-smoothstep(.002,.024,abs(c+.34*wisps-.74));
		sky+=vec3(.89,.18,.02)*veins*.44*(1.-horizon);
	}
	ALBEDO = max(sky, vec3(.004));
}
