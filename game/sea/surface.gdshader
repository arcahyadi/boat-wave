shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, world_vertex_coords;
#include "res://sea/gerstner.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D weather_map : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color;
uniform vec3 teal : source_color;
uniform vec3 horizon : source_color;
uniform vec3 sky_top : source_color;
uniform vec3 sun_tint : source_color;
uniform vec3 sun_vector;
uniform float light_level = 1.0;
uniform float haze = .003;
uniform float storm;
uniform float glow;
uniform float whitecaps = 1.0;
uniform float night;
uniform float warmth;
uniform float flash;
uniform vec4 vessel;
uniform vec4 propulsion;
uniform vec4 surf;
uniform vec4 coast;
uniform vec4 track[12];
uniform float trail_age;
uniform float hull_scale = 1.0;
uniform vec2 lamps;
uniform float weather_detail = 1.0;

vec2 local_offset(vec2 at,vec4 item) {
	vec2 p = at-item.xy;
	vec2 dir = vec2(cos(item.z),sin(item.z));
	return vec2(dot(p,vec2(dir.x,-dir.y)),dot(p,dir.yx));
}

// Distance to the propeller track in metres. Age widens the old broken wake.
float propwash(vec2 p) {
	float result = 0.;
	vec2 from = p-track[0].xy;
	if(dot(from,from)<1849.) {
		vec4 a = track[0];
		for (int i=1; i<12; i++) {
			vec4 b = track[i];
			vec2 segment = b.xy-a.xy;
			float amount = clamp(dot(p-a.xy,segment)/max(.0001,dot(segment,segment)),0.,1.);
			float age = max(0.,float(i-1)+amount+trail_age-1.);
			float width = .73*max(1.,a.w)+age*.21;
			float x = length(p-a.xy-segment*amount)/width;
			float density = (1.-smoothstep(.12,1.18,x))*(1.-smoothstep(.1,10.,age));
			result = max(result,density*mix(a.z,b.z,amount));
			a = b;
		}
	}
	return result;
}
varying vec3 pos;
varying vec3 macro;
varying float squeeze;
varying float eye_dist;
varying vec2 past;
varying float prop;
void vertex(){
	vec3 nm;
	float comp;
	vec2 history;
	pos = ocean_with_history(VERTEX.xz,nm,comp,history);
	VERTEX = pos;
	macro = nm;
	squeeze = comp;
	past = history;
	prop = propwash(pos.xz);
	eye_dist = distance(CAMERA_POSITION_WORLD,pos);
}

void fragment(){
	// The chart and clock wrap by whole tiles, including during a long crossing.
	vec2 uv = pos.xz+chart_offset;
	vec2 clock_uv = vec2(17.,49.)*(sea_time/4096.);
	vec4 swell = texture(weather_map,uv*.015625-clock_uv);
	vec4 cross_sea = texture(weather_map,uv.yx*vec2(.03125,-.046875)+clock_uv.yx);
	vec4 chop = texture(grain,uv*vec2(.125,.25)-clock_uv*3.+swell.b*.14);
	float nearby = (1.-smoothstep(14.,135.,eye_dist))*weather_detail;
	vec2 slopes = (swell.rg-.5)*.28 + (cross_sea.gr-.5)*vec2(.18,-.13);
	slopes += (chop.rg-.5)*.18*nearby;
	vec4 flakes = vec4(.5);
	if (weather_detail>.5) {
		flakes = texture(weather_map,uv*.125-clock_uv*2.+(swell.rg-.5)*.042);
		slopes += (flakes.rg-.5)*.115*nearby;
	}
	float choppy = .83 + .79*storm;
	vec3 n = normalize(macro + vec3(slopes.x,0.,slopes.y)*choppy);
	vec3 view = normalize(CAMERA_POSITION_WORLD-pos);
	vec3 refl = reflect(-view,n);
	float incidence = clamp(dot(n,view),0.,1.);
	float sun = clamp(dot(n,sun_vector),0.,1.);
	float facing = clamp(dot(refl,sun_vector),0.,1.);
	float elevation = smoothstep(-1.3,2.+2.3*storm,pos.y);
	float peak = smoothstep(.07,.30,squeeze);
	float sky = smoothstep(-.05,.60,refl.y);
	float broken = .64*swell.b+.36*cross_sea.b;
	// A submerged, darker face and translucent crests, with directional backlight.
	float water_light = (.43+.57*sun)*(.55+.45*elevation)*(.65+.48*broken+.16*chop.b);
	float transmission = (.25+.34*elevation+.37*peak)*(.36+.53*sun+.28*broken);
	vec3 water = mix(deep,teal,transmission*transmission)*water_light*light_level;
	float edge_glow = (peak*.59+.23*elevation)*max(0.,dot(-view,sun_vector)+.38);
	water += teal*edge_glow*(.13+.44*broken)*light_level;
	water += teal*peak*(.08+.19*storm)*(.32+.68*light_level);
	vec3 reflection = mix(horizon,sky_top,sky);
	reflection *= (.50+.58*broken)*mix(.07,1.,smoothstep(-.08,.093,refl.y));
	float fresnel = .029+.73*pow(1.-incidence,5.0);
	water = mix(water,reflection,clamp(fresnel,0.,.94));
	float spec = pow(facing,32.)*.095 + pow(facing,330.)*.48 + pow(facing,2450.)*3.35;
	water += sun_tint*spec*(1.-storm*.90)*(1.1-night*.65)*(.8+.4*nearby);
	water += sun_tint*warmth*pow(facing,8.)*(1.-night)*(1.-storm)*.045;

	vec2 rel = (pos.xz-vessel.xy) / hull_scale;
	vec2 f = vessel.zw;
	float aft = -dot(rel,f);
	float side = abs(dot(rel,vec2(f.y,-f.x)));
	float r = length(vec2(side/1.13,(aft+.1)/3.0));
	float submerged = mix(propulsion.y,propulsion.z,smoothstep(-1.85,1.85,aft));
	float shadow = (1.-smoothstep(.65,1.54,r))*submerged;
	water *= 1.-shadow*.76;
	float speed = propulsion.x;
	float span = max(aft,-2.5);
	float shoulders = 1.08+span*.225+(broken-.5)*(.29+.08*span);
	float trim = abs(side-shoulders);
	float bow = (1.-smoothstep(.03,.39+.085*span,trim))*smoothstep(-2.85,-.46,aft);
	bow *= 1.-smoothstep(.35,3.+speed*15.,aft);
	float contact = 1.-smoothstep(.015,.20,abs(r-1.+.09*(broken-.5)));
	float wake = max(speed*bow*submerged,prop*.88)+contact*submerged*(.18+speed*.41);
	if(surf.w>.001) {
		vec2 q = local_offset(pos.xz,surf);
		float dist = length(q/vec2(2.14,6.72));
		water *= 1.-.54*surf.w*(1.-smoothstep(.72,1.46,dist));
		float peel = abs(dist-1.+.18*(broken-.5)+.044*sin(sea_time*3.1));
		wake += (1.-smoothstep(.01,.33,peel))*.56*surf.w;
	}
	if(coast.w>.001) {
		vec2 q = local_offset(pos.xz,coast);
		float shoal = length(q/vec2(18.,15.))+.13*(broken-.5);
		float wash = 1.-smoothstep(.0,.13,abs(shoal-1.05+.051*sin(sea_time*1.7)+.022*pos.y));
		water = mix(water,teal*light_level*1.57,coast.w*.47*(1.-smoothstep(.88,1.65,shoal)));
		wake += wash*coast.w*.66;
	}
	// Compression at the crest and two older phases leave a fragmented trail.
	float crest = smoothstep(.108,.34,squeeze+.175*(broken-.5)+.06*(swell.a-.5));
	crest *= .42+.58*cross_sea.b+.24*swell.a;
	vec2 remnant = smoothstep(vec2(.145),vec2(.34),past);
	float foam_mass = max(crest,max(remnant.x*.64,remnant.y*.39))*whitecaps;
	float source = max(foam_mass,wake);
	float lacy = .27*cross_sea.a+.26*swell.a+.21*flakes.a+.26*(1.-chop.a);
	float streak = .26*(broken-.5)+.16*(chop.b-.5);
	if (weather_detail>.85) {
		vec2 wind = vec2(uv.x-uv.y*.25,uv.y+uv.x*.25);
		vec4 scud = texture(weather_map,wind*vec2(.125,.03125)+swell.rg*.095-clock_uv*2.);
		streak += (scud.b-.5)*.29*storm;
		lacy = mix(lacy,scud.a,storm*.24);
	}
	float foam = smoothstep(.33,.93,source + streak + (lacy-.5)*1.85)*smoothstep(.01,.15,source);
	float bubbles = smoothstep(.23,.68,source+streak+(lacy-.50)*.87);
	water += teal*source*(.13+.17*light_level);
	vec3 froth = mix(vec3(.42,.72,.81),vec3(1.,.97,.88),sun*(1.-.77*night));
	froth *= (light_level*.78+.13+.06*flash+.15*peak*storm)*(.33+.54*lacy+.43*cross_sea.b+.17*chop.b);
	water = mix(water,froth,clamp(.83*foam+.19*bubbles,0.,.96));
	water += glow*vec3(.04,.88,.95)*(foam+shadow*.2+prop*.28);
	float range = max(.01,lamps.y);
	float cone = lamps.x*smoothstep(.2,2.3,-aft)*(1.-smoothstep(1.8,range,-aft));
	cone *= 1.-smoothstep(.0,max(.01,.6-.44*aft),side);
	float cabin = lamps.x*(1.-smoothstep(1.,4.8,length(vec2(side,aft-1.))));
	float glitter = (1.-smoothstep(.03,1.43,side)) * smoothstep(2.1,3.1,aft)*(1.-smoothstep(2.5,8.,aft));
	cabin += lamps.x*glitter*pow(chop.b,3.)*12.;
	water += vec3(1.,.47,.106)*(.049*cabin + cone*(.012 + pow(chop.b,3.)*.16 + foam*.11));
	float mist = 1.-exp(-haze*eye_dist);
	ALBEDO = mix(water,horizon,clamp(mist,0.,1.));
}
