// Each vector holds a wave vector (rad/m), amplitude and horizontal excursion.
uniform vec4 waves[6];
uniform float phase[6];
uniform vec4 lag_rotation[6];
uniform vec4 rogue;
uniform float sea_time;
uniform vec2 chart_offset;

float ridge(float d) {
	return rogue.w * (6.0*exp(-d*d/85.0) - 2.0*exp(-(d+23.0)*(d+23.0)/96.0));
}

vec3 ocean_with_history(vec2 p, out vec3 n, out float compression, out vec2 past) {
	past = vec2(0.);
	vec3 v = vec3(p.x,0,p.y);
	vec3 tx = vec3(1.,0.,0.);
	vec3 tz = vec3(0.,0.,1.);
	for(int i=0;i<6;i++) {
		vec4 w = waves[i];
		float a = dot(w.xy,p) + phase[i];
		vec2 dir = w.xy * inversesqrt(max(0.00001,dot(w.xy,w.xy)));
		float s = sin(a);
		float c = cos(a);
		vec4 lag = lag_rotation[i];
		past += vec2(dot(vec2(s,c),lag.xy),dot(vec2(s,c),lag.zw));
		v.xz += dir*w.w*c;
		v.y += w.z*s;
		vec3 grad = vec3(-dir.x*w.w*s, w.z*c, -dir.y*w.w*s);
		tx += grad*w.x;
		tz += grad*w.y;
	}
	float d = dot(v.xz,rogue.xy) - rogue.z;
	float height = ridge(d);
	if(rogue.w > 0.) {
		past += vec2(ridge(d+4.73),ridge(d+12.32))*.05;
	}
	v.y += height;
	vec2 extra = rogue.xy*(ridge(d+.1)-ridge(d-.1))*5.0;
	tx.y += dot(extra,tx.xz);
	tz.y += dot(extra,tz.xz);
	vec3 norm = cross(tz,tx);
	n = normalize(norm);
	compression = 1.0 - norm.y + height*.05;
	return v;
}

vec3 ocean_at(vec2 p, out vec3 n, out float compression) {
	vec2 unused;
	return ocean_with_history(p,n,compression,unused);
}
