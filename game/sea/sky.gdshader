shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, shadows_disabled;
varying vec3 sight;
void vertex(){
	POSITION = vec4(VERTEX.xy,0.,1.);
	vec4 ray = INV_PROJECTION_MATRIX * vec4(VERTEX.xy,1.,1.);
	sight = mat3(INV_VIEW_MATRIX)*ray.xyz;
}

uniform sampler2D weather_map : repeat_enable, filter_linear_mipmap;
uniform vec3 horizon : source_color;
uniform vec3 sky_top : source_color;
uniform vec3 sun_tint : source_color;
uniform vec3 sun_vector;
uniform float cloud_time;
uniform float cloud_cover;
uniform float storm;
uniform float night;
uniform float moon_phase;
uniform float warmth;
uniform float flash;
uniform vec2 discharge;
uniform float detail;

// One distant column per thunder event, fixed on the horizon as the boat rolls.
// Three scales of lateral deviation keep its branches coherent during the fade.
float kink(float t, float seed) {
	float cell = floor(t);
	vec2 k = fract(sin(vec2(cell,cell+1.)*91.73+seed)*1937.4);
	return mix(k.x,k.y,fract(t))-.5;
}
vec3 lightning(vec3 ray,float thickness) {
	float forward = dot(ray.xz,discharge);
	if (forward<.78 || ray.y<.0 || ray.y>.48) {
		return vec3(.0);
	}
	float u = dot(ray.xz,vec2(-discharge.y,discharge.x));
	float v = ray.y;
	float seed = discharge.x*52.;
	float column = u-v*.24+kink(v*25.,seed)*.049+kink(v*123.,seed+5.)*.011+kink(v*381.,seed)*.003;
	float d = abs(column);
	float branch = abs(column+(v-.128)*.62+kink(v*75.,seed+3.)*.018);
	float width = max(.00068,.71*fwidth(u));
	float core = 1.-smoothstep(0.,width*1.35,d);
	core += (1.-smoothstep(0.,width,branch))*.65*smoothstep(.046,.12,v)*step(v,.128);
	float veil = smoothstep(.0,.026,v)*(1.-smoothstep(.15,.33,v+thickness*.054));
	float bounce = exp(-6.*length(vec2(u,v-.18)))*(1.-smoothstep(.33,.48,v));
	return vec3(.61,.77,1.)*flash*(veil*(core*3.4+.44*exp(-135.*d))+.58*bounce);
}

float stars(vec3 ray) {
	vec2 p = ray.xz/(1.+ray.y)*161.;
	vec2 v = fract(floor(p)*vec2(.1031,.1030));
	v += dot(v,v.yx+19.19);
	vec2 j = fract(v*v.yx+v);
	float seed = fract(j.x*47.+j.y*2.11);
	float d = length(fract(p)-.17-.66*j);
	return (1.-smoothstep(.005,.078+seed*.048,d))*smoothstep(.87,.999,seed);
}

void fragment() {
	vec3 dir = normalize(sight);
	float h = max(0.,dir.y);
	float facing = clamp(dot(dir,sun_vector),0.,1.);
	float angle = length(dir-sun_vector);
	float air = 1.-exp(-h*5.6);
	float direct = (1.-storm*.91)*(1.-night*.79);
	vec3 mist = horizon * (.85+.15*facing);
	vec3 mid = mix(mist,sky_top,air);
	// A warm lower arc falls away from the sun. Keep the horizon visible at night.
	mid += vec3(1.,.29,.10)*warmth*direct*.19*exp(-abs(h-.11)*8.);
	mid += sun_tint*direct*(.16*pow(facing,6.)+.28*pow(facing,36.));
	if(night>.015) {
		mid += vec3(.77,.85,1.)*stars(dir)*night*(1.-storm)*smoothstep(.028,.28,h);
	}
	vec3 disc_axis = normalize(cross(sun_vector,vec3(0.,1.,0.)));
	float lunar = smoothstep(.020,.022,length(dir-sun_vector-disc_axis*.043*sin(moon_phase)));
	float disc = 1.-smoothstep(.016,.018,angle);
	float halo = .00058/(.00052+angle*angle);
	mid += sun_tint * direct * (halo*2.0 + .28*exp(-angle*10.));
	mid += mix(vec3(1.,.85,.62)*3.0,vec3(.83,.93,1.)*lunar,night)*disc*(1.-storm);
	// Intersections with a curved cloud sheet. The finite horizon keeps the
	// undersides deep and prevents the noise from pinching into a single line.
	float range = 2./(h+sqrt(h*h+.014));
	vec2 plane = dir.xz*range;
	vec2 drift = vec2(3.,1.) * (cloud_time/2048.);
	vec2 uv = plane*.077 - drift;
	vec2 light = sun_vector.xz;
	float thin = texture(weather_map,plane.yx*vec2(.12,.017)-drift.yx).b;
	mid = mix(mid, mix(mist,sun_tint,.22*direct),smoothstep(.46,.94,thin)*.22*air);
	float body = texture(weather_map,uv).b;
	float puff = texture(weather_map,uv*3.-drift).b;
	float edges = texture(weather_map,uv*7.+drift.yx).b;
	float field = .70*body + .22*puff + .08*edges;
	float threshold = .77-cloud_cover*.47;
	float cover = smoothstep(threshold-.068,threshold+.082,field);
	if (detail>.5) {
		// Sample overlapping cloud levels along the view, filling out the lit edges.
		float upper = texture(weather_map,uv+plane*.007).b;
		float lower = texture(weather_map,uv-plane*.006).b;
		cover = max(cover,.88*smoothstep(threshold-.06,threshold+.115,.67*upper+.33*field));
		field = mix(field,lower,.28);
	}
	// Estimate optical depth towards the light at two different distances.
	float high = texture(weather_map,uv+light*.018).b;
	float far_light = texture(weather_map,uv+light*.053).b;
	float ridges = (body-high)*1.8 + (body-far_light)*.64;
	if (detail>.5) {
		float light_puff = texture(weather_map,uv*3.-drift+light*.028).b;
		ridges += (puff-light_puff)*.67+(edges-.5)*.19;
	}
	float thick = smoothstep(threshold-.02,threshold+.36,field);
	float scatter = clamp(.65-thick*.54+ridges*.54,0.,1.);
	float rim = (1.-smoothstep(.01,.115,field-threshold))*(.075+.7*pow(facing,6.));
	vec3 base = mix(sky_top*.55,mist*.72,.47) * (1.-storm*.64);
	vec3 fill = mix(sun_tint, vec3(.87,.94,1.),.49*(1.-warmth)) * (.96-.91*night);
	fill = mix(fill, mix(mist,sky_top,.39)*1.18,storm);
	vec3 cloud = mix(base,fill,scatter*(.83-.27*storm));
	cloud += sun_tint*direct*rim*(1.-.68*storm);
	cloud += vec3(.32,.46,.75)*flash*(1.-thick*.76);
	float bank = smoothstep(.003,.152,h+storm*.024);
	vec3 color = mix(mid,cloud,cover*bank);
	color = mix(mist,color,smoothstep(-.004,.024,h));
	if (flash>.01) {
		color += lightning(dir,thick);
	}
	ALBEDO = max(color,vec3(.0));
}
