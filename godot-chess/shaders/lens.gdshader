shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D picture : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_buffer : hint_depth_texture, filter_nearest, repeat_disable;
uniform float distance_to_plane = 6.;
uniform float aperture = 0.;
uniform float cinematic = 0.;
uniform float vignette = .35;
uniform int samples = 36;
uniform float aerial = 0.;
uniform vec3 mist = vec3(.23,.36,.52);
uniform vec3 underlight = vec3(.10,.16,.29);
float z_at(vec2 at, mat4 inv) {
	float depth = textureLod(depth_buffer,at,0.).r;
	vec4 point = inv * vec4(vec3(at,depth)*2.-1.,1.);
	return -point.z/point.w;
}
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment(){
	vec2 uv=SCREEN_UV;
	float d=z_at(uv,INV_PROJECTION_MATRIX);
	float blur=abs(d-distance_to_plane)/max(.001,d);
	float field=smoothstep(.045,.62,blur)*aperture;
	float far_field=smoothstep(distance_to_plane+5.,distance_to_plane+12.,d);
	float level=max(field,far_field*.69);
	vec3 col=textureLod(picture,uv,0.).rgb;
	// Compatibility does not generate screen mips in the 3D pass. Spiral
	// aperture taps lop off nearer silhouettes before averaging radiance.
	if(level>.006 && samples>0) {
		vec2 radius=level*vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.)*.018;
		float angle=6.283185*fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
		vec2 dir=vec2(cos(angle),sin(angle));
		mat2 spiral=mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369));
		vec3 sum=col*col;
		float weight=1.;
		for(int i=0;i<samples;i++){
			dir=spiral*dir;
			float f=sqrt((float(i)+.5)/float(samples));
			vec2 at=uv+dir*radius*f;
			vec3 tap=textureLod(picture,at,0.).rgb;
			float nd=z_at(at,INV_PROJECTION_MATRIX);
			float gate=smoothstep(-.27,-.05,(nd-d)/d);
			float w=gate*(.77+.82*max(tap.r,tap.b));
			weight+=w;
			sum+=tap*tap*w;
		}
		col=sqrt(sum/weight);
	}
	if(aerial>.01){
		float depth=textureLod(depth_buffer,uv,0.).r;
		vec4 view_pt=INV_PROJECTION_MATRIX*vec4(vec3(uv,depth)*2.-1.,1.);
		vec3 world=(INV_VIEW_MATRIX*vec4(view_pt.xyz/view_pt.w,1.)).xyz;
		float span=length(world.xz);
		float fog=.12*smoothstep(5.2,9.,span)+.68*smoothstep(9.,39.,span);
		float veil=smoothstep(1.2,11.,-world.y)*.42;
		vec3 tint=mix(underlight,mist,smoothstep(-10.,5.,world.y));
		col=mix(col,tint,min(.87,fog+veil)*aerial*(1.-smoothstep(68.,94.,span)));
	}
	col+=smoothstep(.72,1.,col)*vec3(.026,.022,.018);
	col=mix(col,col*col*(3.-2.*col),.16);
	vec2 delta=uv-vec2(.5);
	float width=dot(delta,delta);
	col*=1.-vignette*smoothstep(.068,.53,width);
	col+=vec3(.004,.009,.018)*(1.-smoothstep(.04,.54,col.b));
	col=mix(col,col*vec3(1.016,1.,.96),cinematic);
	ALBEDO=col;
	ALPHA=1.;
}
