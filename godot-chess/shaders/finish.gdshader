shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

uniform sampler2D atelier : repeat_enable, filter_linear_mipmap;
uniform sampler2D surfaces : repeat_enable, filter_linear_mipmap;
uniform vec3 pigment = vec3(0.92,0.855,0.76);
uniform float metal = 0.0;
uniform float gloss = 0.25;
uniform int finish = 0; // porcelain, walnut, leather, trim, architectural stone
uniform float warmth = 0.0;
uniform float selected = 0.0;

varying vec3 pos;
varying vec3 local;
varying vec3 obj_normal;
void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	local = VERTEX;
	obj_normal = NORMAL;
}

void fragment(){
	vec3 N = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 V = normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	float facing = max(dot(V,N),0.0);
	float rim = pow(1.0-facing,3.0);
	vec3 R = reflect(-V,N);
	vec2 uv = vec2(atan(R.z,R.x+0.00001)*0.15915494+0.5,0.5-R.y*.498);
	vec3 base = pigment;
	vec3 grain;
	float ao = 1.0;
	float g = gloss;
	if(finish == 1){
		vec2 wood_uv = (abs(obj_normal.x) > .65 ? local.zy : local.xy);
		if(abs(obj_normal.y) > .65) wood_uv=local.xz;
		grain = texture(surfaces,wood_uv*vec2(.24,.67)).rgb;
		base *= .51+grain.g*.95;
		g += .15*grain.g;
	} else if(finish == 2){
		vec3 tex = texture(surfaces,pos.xz*.32).rgb;
		grain = texture(surfaces,pos.xz*1.3).rgb;
		base *= .50+.62*tex.b+.32*grain.b+.14*tex.r;
		float rad=length(pos.xz);
		ao *= .37+.63*smoothstep(4.54,5.29,max(abs(pos.x),abs(pos.z)));
		float arch=sin((pos.x+.37*pos.z)*1.42);
		base *= .69+.31*smoothstep(-.5,.25,arch);
		base += vec3(.24,.10,.022)*exp(-.62*distance(pos.xz,vec2(-6.35,-2.75)));
	} else if(finish == 4){
		grain=texture(surfaces,vec2(local.x+local.z,local.y)*.27).rgb;
		base *= .52+grain.r*.86;
	} else {
		grain = texture(surfaces,vec2(local.x+local.z,local.y-local.z*.3)*.52).rgb;
		base *= .918+grain.r*.116+grain.b*.044;
		if(finish==5){
			vec3 stone = texture(surfaces, (local.xz + local.y * vec2(.53,.27)) * 1.83).rgb;
			float vein = 1. - smoothstep(.004, .022, abs(stone.r + grain.g*.32 - .68));
			base = mix(base * (.74 + stone.r*.43),vec3(.82,.64,.36),vein * .6);
		}
		if(finish==7) {
			float leaf=texture(surfaces, local.zy*4.2 + local.x*.29).g;
			base*=.94+.16*leaf;
			g+=.075*leaf;
		}
		if(finish==8){
			g+=.08*grain.g;
			base *= .85 + .24 * grain.b;
		}
		if(finish==0 || finish>=5){
			ao*=.61+.39*smoothstep(.0,.56,local.y);
			ao*=.78+.22*smoothstep(-.99,.02,N.y);
		}
	}
	vec3 reflection = textureLod(atelier,uv,clamp(1.65+g*4.6+(grain.b-.5)*.8,.5,5.9)).rgb;
	vec3 cool = mix(vec3(.51,.75,1.0),vec3(.99,.8,.56),warmth);
	vec3 sky = mix(vec3(.78,.88,1.),vec3(1.,.92,.8),warmth);
	vec3 warm = vec3(1.0,.63,.29);
	float fill = smoothstep(-.92,.91,N.y);
	float window = max(dot(N,normalize(vec3(.65,.46,-.88))),0.);
	float fire = max(dot(N,normalize(vec3(-.82,.07,.6))),0.);
	vec3 indirect = (.24+.201*fill)*sky + .16*cool*window + .137*warm*fire;
	vec3 shine = reflection * (.112 + rim*.54) * (1.-g*.8);
	vec3 glint = pow(max(0.,dot(R,normalize(vec3(-.46,.66,-.58)))),24.) * vec3(.33,.31,.24);
	vec3 rimlight = (cool*window+warm*fire)*(.16*rim+.055*(1.-facing));
	vec3 metal_color = base*(.085+.17*fill + 1.00*reflection+.10*rim+glint*.63);
	float ebony=1.-smoothstep(.085,.36,base.r);
	vec3 bounce=vec3(.96,.64,.35)*.064*max(0.,-N.y);
	vec3 ceramic=indirect*base+shine*(.56+1.09*ebony)+glint*(1.0-g)*.45+rimlight*(.77+ebony)+bounce;
	if(finish==0){
		ceramic+=ebony*vec3(.23,.34,.49)*window*pow(1.-facing,1.6);
		ceramic+=ebony*reflection*reflection*.07;
	}
	EMISSION = ao*mix(ceramic,metal_color,metal);
	if(finish==5){
		EMISSION += reflection*reflection*(.42+rim*.5);
	}
	if(finish==6){
		// Sample the environment along three refracted rays. The varying
		// thickness keeps the silhouette legible on a crowded board.
		vec3 T = refract(-V,N,.70);
		vec2 q = vec2(atan(T.z,T.x+.00001)*.159155+.5,.5-T.y*.498);
		float bend = (grain.r-.5)*.071;
		vec3 across=vec3(textureLod(atelier,q+bend+.009,1.8).r,
			textureLod(atelier,q+bend,1.8).g, textureLod(atelier,q+bend-.009,1.8).b);
		float ribs = pow(abs(sin((local.y*.62+local.x+local.z*.15)*21.+N.y*7.)),19.);
		EMISSION = ao * (base*(.26+across*.83)+reflection*(.34+rim*.46)+rim*base*.86+
			base*ribs*.26+glint*1.14);
		base*=.55;
	}
	if(finish==8) EMISSION+=ao*(reflection*reflection*.094 + rim*.088*cool);
	if(finish==9) EMISSION=base*(1.08+rim*.33)+reflection*.26;
	EMISSION += selected*vec3(.94,.55,.16)*(.045+.36*rim);
	ALBEDO = base*ao;
	ROUGHNESS = g;
}
void light(){
	float diff=clamp(dot(NORMAL,LIGHT),0.,1.);
	vec3 lighting = (LIGHT_COLOR/PI)*ATTENUATION;
	DIFFUSE_LIGHT += lighting*diff*mix(1.,.24,metal);
	float spec = pow(max(0.,dot(NORMAL,normalize(VIEW+LIGHT))),mix(186.,15.,ROUGHNESS));
	SPECULAR_LIGHT += lighting*spec*(1.-ROUGHNESS)*(.14+metal*.29);
}
