shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, world_vertex_coords;
#include "res://sea/gerstner.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(.035,.18,.23);
uniform vec3 teal : source_color = vec3(.06,.51,.50);
uniform vec3 horizon : source_color = vec3(.96,.73,.54);
uniform vec3 sky_top : source_color = vec3(.27,.53,.62);
uniform vec3 sun_tint : source_color = vec3(1.,.82,.54);
uniform vec3 sun_vector = vec3(.4,.23,-.89);
uniform float light_level = 1.0;
uniform float haze = .003;
uniform float storm;
uniform float glow;
uniform float whitecaps = 1.0;
uniform vec4 vessel;
uniform vec4 propulsion;
uniform float hull_scale = 1.0;
uniform float weather_detail = 1.0;

varying vec3 pos;
varying vec3 macro;
varying float squeeze;
varying float eye_dist;
void vertex(){
	vec3 nm;
	float comp;
	pos = ocean_at(VERTEX.xz,nm,comp);
	VERTEX = pos;
	macro = nm;
	squeeze = comp;
	eye_dist = distance(CAMERA_POSITION_WORLD,pos);
}
void fragment(){
	vec2 uv = pos.xz + chart_offset;
	vec2 drift = sea_time*vec2(.055,.105);
	vec4 swell = texture(grain, uv*0.03125 + drift*.047);
	vec4 chop = texture(grain, uv*vec2(.125,.25) - drift*.36 + swell.b*.08);
	vec4 flecks = texture(grain, uv.yx*vec2(.25,.5) + drift*.55);
	float closeup = 1.0 - smoothstep(12.,135.,eye_dist);
	vec2 ripple = (swell.rg-.5)*.22 + ((chop.rg-.5)*.26 + (flecks.gr-.5)*.12)*closeup*weather_detail;
	vec3 n = normalize(macro + vec3(ripple.x, 0.,ripple.y)*(1.+storm*.48));
	vec3 view = normalize(CAMERA_POSITION_WORLD - pos);
	float incidence = clamp(dot(n,view),0.,1.);
	vec3 refl = reflect(-view,n);
	float fresnel = .044 + .75 * pow(1.-incidence,3.4);
	float glint = max(dot(refl,sun_vector),0.);
	float band = clamp(.46 + pos.y*.105 + dot(n,sun_vector)*.32 + squeeze*.5 + (swell.b-.5)*.18,0.,1.);
	vec3 water = mix(deep,teal,band*band) * light_level;
	vec3 reflection = mix(horizon,sky_top,smoothstep(-.04,.62,refl.y));
	water = mix(water,reflection,fresnel);
	float streak = pow(glint,60.)*.23 + smoothstep(.976,.997,glint)*.56 + pow(glint,750.)*2.4;
	water += sun_tint * streak * (.64+.52*closeup) * (1.-storm*.87);
	vec2 rel = pos.xz - vessel.xy;
	vec2 f = vessel.zw;
	float aft = -dot(rel,f) / hull_scale;
	float side = abs(dot(rel,vec2(f.y,-f.x))) / hull_scale;
	float shadow = 1.-smoothstep(.52,1.13,length(vec2(side/1.95, (aft+.1)/4.15)));
	water *= 1.-shadow*.62;
	float speed = propulsion.x;
	float span = max(aft,-2.5);
	float shoulder = 1.02+span*.18 + (swell.b-.5)*(.38+.07*span);
	float trim = abs(side-shoulder);
	float trail = (1.-smoothstep(0.,.6+span*.1,trim))*smoothstep(-3.,-.32,aft)*(1.-smoothstep(1.,5.+speed*17.,aft));
	float churn = (1.-smoothstep(.02,1.25+.075*span,side))*smoothstep(1.8,3.1,aft)*(1.-smoothstep(3.,5.+speed*14.,aft));
	float wake = speed*(trail+churn*.84);
	float cell = mix(chop.a,flecks.a,.38);
	float breaker = (squeeze-.14)*2.7*whitecaps + storm*.09;
	float amount = max(breaker,wake) + (swell.b-.5)*.41 + (chop.b-.5)*.37;
	float lace = smoothstep(.02,.21,amount-cell*.62);
	float foam = clamp(lace*.86+smoothstep(.4,.74,amount)*.4,0.,1.);
	vec3 milk = mix(vec3(.57,.78,.78),vec3(1.,.97,.84),clamp(dot(n,sun_vector),0.,1.))*light_level;
	water = mix(water,milk,foam);
	water += glow*vec3(.04,.88,.95)*(foam+shadow*.2);
	float mist = 1.-exp(-haze*eye_dist);
	ALBEDO = mix(water,horizon,clamp(mist,0.,1.));
}
