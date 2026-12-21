shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

uniform sampler2D surfaces : repeat_enable, filter_linear_mipmap;
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform float reflectivity = 1.;
uniform float warmth = 0.;
uniform float alt_board = 0.;
uniform vec3 ash = vec3(.765,.697,.56);
uniform vec3 jade = vec3(.118,.247,.257);
uniform vec3 highlight = vec3(0);
uniform float emphasis = 0.;
varying vec3 pos;

void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 V = normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	vec3 N = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec2 cell = floor(pos.xz+vec2(4));
	float pale = 1.0-mod(cell.x+cell.y,2.0);
	vec2 coords=pos.xz*.303+fract(cell.yx*vec2(.653,.845));
	vec3 stone=texture(surfaces,coords).rgb;
	float band=stone.r;
	vec3 color=mix(jade,ash,pale);
	vec3 veins=mix(vec3(.33,.375,.39),vec3(-.28,-.26,-.24),pale);
	color+=veins*(band-.5)+.047*(stone.b-.5);
	color=mix(color,mix(vec3(.31,.143,.069),vec3(.85,.655,.39),pale)*(.59+.8*stone.g),alt_board);
	vec2 t=abs(fract(pos.xz)-.5);
	float edge=max(t.x,t.y);
	float groove=smoothstep(.488,.50,edge);
	color*=1.-groove*.19;
	vec3 floor_color=mix(vec3(.69,.82,.98),vec3(1.,.88,.72),warmth);
	float pool=1.0-smoothstep(1.6,6.8,length(pos.xz));
	vec3 illumination=(.36+.20*pool)*floor_color+vec3(.12,.102,.073);
	float facing=clamp(dot(V,N),0.,1.);
	vec3 R=reflect(-V,N);
	float sheen=pow(max(0.,dot(R,normalize(vec3(.33,.50,-.84)))),10.);
	vec3 glint=floor_color*sheen*(.13+stone.b*.055);
	vec2 px = vec2(.0018,.0034)*(1.4+stone.b*.65);
	vec4 refl = texture(mirror,SCREEN_UV)*.25
	    +texture(mirror,SCREEN_UV+px)*.1875 +texture(mirror,SCREEN_UV-px)*.1875
	    +texture(mirror,SCREEN_UV+vec2(px.x,-px.y))*.1875 +texture(mirror,SCREEN_UV+vec2(-px.x,px.y))*.1875;
	float amount=clamp((.102+.245*pow(1.-facing,1.8)-.047*pale)*reflectivity,0.,1.);
	color=mix(color,highlight,emphasis);
	ALBEDO=color*(1.-refl.a*amount);
	EMISSION=(color*illumination+glint)*(1.-refl.a*amount)+refl.rgb*amount;
	EMISSION+=highlight*emphasis*.38;
}
void light(){
	DIFFUSE_LIGHT += clamp(dot(NORMAL,LIGHT),0.,1.)*(LIGHT_COLOR/PI)*ATTENUATION;
}
