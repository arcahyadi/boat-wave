shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://sea/gerstner.gdshaderinc"

// Anchor each tuft to a wave sample, wrapping only the distant, invisible edge.
// The same compression that lights a whitecap decides whether it sheds spray.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 origin_offset;
uniform vec3 tint;
uniform float wind;
varying float strength;
varying vec2 seed;

void vertex() {
	vec2 eye = CAMERA_POSITION_WORLD.xz;
	vec2 sample_at = eye + mod(VERTEX.xz*2.5-origin_offset-eye+55.,110.)-55.;
	vec3 normal;
	float compression;
	vec3 crest = ocean_at(sample_at, normal, compression);
	float life = fract(sea_time*(.62+COLOR.g*.43)+COLOR.r);
	float dist = length(eye-sample_at);
	float radius = (.79+1.47*COLOR.b)*(.56+life*.72);
	crest.xz += vec2(1.8,1.15)*life*wind;
	crest.y += (life*.47+COLOR.g*.093)*wind;
	vec3 q = (VIEW_MATRIX*vec4(crest,1.)).xyz;
	q.xy += (UV-.5)*vec2(2.0,.68)*radius;
	strength = smoothstep(.126,.365,compression)*smoothstep(.02,.19,life)*(1.-smoothstep(.29,1.,life));
	strength *= wind*(1.-smoothstep(31.,53.,dist))*smoothstep(2.5,7.,dist);
	seed = COLOR.gb*5.;
	POSITION = strength>.002 ? PROJECTION_MATRIX*vec4(q,1.) : vec4(2.,2.,2.,1.);
}

void fragment() {
	vec2 p = UV-.5;
	float cloud = texture(grain,UV*vec2(.52,.40)+seed).b;
	float flecks = texture(grain,UV*vec2(1.,.54)+seed.yx).a;
	float rim = 1.-smoothstep(.02,.48,length(p)+.39*(cloud-.5));
	ALBEDO = tint;
	ALPHA = clamp(rim*strength*(.05+.37*cloud+.17*flecks),0.,.57);
}
