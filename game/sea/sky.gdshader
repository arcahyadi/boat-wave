shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, shadows_disabled;
varying vec3 sight;
void vertex(){
	POSITION = vec4(VERTEX.xy,0.,1.);
	vec4 ray = INV_PROJECTION_MATRIX * vec4(VERTEX.xy,1.,1.);
	sight = mat3(INV_VIEW_MATRIX)*ray.xyz;
}
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 horizon : source_color = vec3(.96,.73,.54);
uniform vec3 sky_top : source_color = vec3(.27,.53,.62);
uniform vec3 sun_tint : source_color = vec3(1.,.82,.54);
uniform vec3 sun_vector = vec3(.4,.23,-.89);
uniform float cloud_time;
uniform float cloud_cover = .44;
uniform float storm;
uniform float night;
uniform float moon_phase;

void fragment() {
	vec3 dir = normalize(sight);
	float h = max(0.,dir.y);
	float facing = max(0.,dot(dir,sun_vector));
	float day = 1.-night;
	float warmth = pow(facing,7.)*.69 + pow(facing,60.)*.46;
	vec3 base = mix(horizon,sky_top,1.-exp(-h*3.9));
	base += sun_tint * (warmth*.52 + pow(facing,340.)*.64)*(1.-storm)*mix(1.,.28,night);
	float dist = length(dir-sun_vector);
	float disc = 1.-smoothstep(.032,.034,dist);
	float eclipse = smoothstep(.031,.033,length(dir-sun_vector-vec3(.068*sin(moon_phase),.0,.0)));
	base = mix(base, sun_tint*2.1,disc*mix(1.,eclipse,night)*(1.-storm));
	vec2 p = dir.xz / (h + .09);
	if(night>.015) {
		vec2 uv_star = dir.xz/(1.+h)*177.;
		vec2 cell = floor(uv_star);
		vec2 rand_uv = fract(cell*vec2(.1031,.1030));
		rand_uv += dot(rand_uv,rand_uv.yx+19.19);
		vec2 jitter = fract(rand_uv*rand_uv.yx+rand_uv);
		float seed = fract(jitter.x*47.+jitter.y*2.11);
		float d = length(fract(uv_star)-.17-.66*jitter);
		float star = (1.-smoothstep(.005,.088+seed*.052,d))*smoothstep(.89,.99,seed);
		vec3 hue = mix(vec3(.47,.64,1.),vec3(1.,.88,.66),jitter.x);
		base += hue*night*smoothstep(.04,.25,h)*star*(.62+.25*sin(2.*cloud_time+seed*846.));
	}
	vec2 scroll = vec2(.003,.001)*cloud_time;
	vec2 uv = p*.108 + scroll;
	float c = texture(grain,uv).b;
	c += texture(grain,uv*2.3-scroll*.7).b*.32;
	c += texture(grain,uv*6.7).b*.11;
	float threshold = 1.12-cloud_cover*.72;
	float cloud = smoothstep(threshold,threshold+.075,c);
	float rim = 1.-smoothstep(threshold+.045,threshold+.22,c);
	vec3 shade = mix(sky_top*.87,horizon*.84,.39+rim*.4);
	vec3 shine = mix(shade, sun_tint, .58*rim+.18)*(1.-storm*.24);
	vec3 clouds = mix(shade,shine,smoothstep(.03,.20,h)+.28*warmth);
	vec3 color = mix(base,clouds,cloud*smoothstep(0.,.14,h)*.94);
	ALBEDO = mix(horizon,color,smoothstep(-.005,.048,dir.y));
}
