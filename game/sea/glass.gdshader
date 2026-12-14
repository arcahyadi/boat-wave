shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float elapsed;
uniform float rain;
uniform float wiper;
uniform float sweep_phase;
uniform float blade_angle;
uniform float lift;
uniform float light_level;
uniform float visibility = 1.;

vec2 droplets(vec2 grid, float t) {
	vec2 cell = floor(grid);
	vec2 rnd = fract(sin(vec2(dot(cell,vec2(27.1,115.7)),dot(cell,vec2(173.2,47.3))))*3918.36);
	float age = fract(t*(.37+.44*rnd.y)+rnd.x*11.);
	float live = smoothstep(.0,.16,age)*(1.-smoothstep(.74,.99,age));
	vec2 p = fract(grid)-.5+(rnd-.5)*.52;
	p.y += .08-.28*age*age;
	p.y *= .79;
	float size = .035+.16*rnd.x*live;
	float edge = clamp(fwidth(p.x)*.52,.012,.14);
	float drop = (1.-smoothstep(size-edge,size+edge,length(p)))*step(.20,rnd.y)*live;
	float glint = smoothstep(.018,.11,p.y-.41*p.x);
	return vec2(drop,glint*drop);
}

void fragment(){
	vec2 p = (vec2(UV.x,1.-UV.y)-.5)*vec2(1.484,.82)-vec2(.48,-.368);
	float angle = atan(-p.x,p.y);
	float span = length(p);
	float area = smoothstep(.15,.17,span)*(1.-smoothstep(.65,.68,span));
	area *= smoothstep(.005,.04,angle)*(1.-smoothstep(1.46,1.50,angle));
	// Last actual crossing of each point by the oscillating blade, in radians.
	float theta = acos(clamp((angle-.75)/.73,-1.,1.));
	float since = min(mod(sweep_phase-theta,TAU),mod(sweep_phase+theta,TAU));
	float clean = area*wiper*step(theta,sweep_phase)*(1.-smoothstep(.08,5.9,since));
	vec2 beads = droplets(UV*vec2(19.,11.),elapsed)+.58*droplets(UV*vec2(47.,26.),elapsed*1.27);
	vec2 streak_uv = UV*vec2(3.7,.37)-vec2(.0,elapsed*.15);
	float film = smoothstep(.45,.97,texture(grain,streak_uv).b);
	float drops = rain*lift*(1.-clean*.97);
	float rim = .21*pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	float line = area*wiper*(1.-smoothstep(.0,.025,abs(blade_angle-angle)));
	vec3 sky = vec3(.46,.71,.84)*light_level;
	vec3 tint = mix(vec3(.023,.068,.103),sky,rim*2.+.19);
	ALBEDO = mix(tint,vec3(.84,.94,1.)*(.28+.72*light_level),clamp(beads.y+.5*line,0.,1.));
	ALPHA = clamp((.033 + rim + drops*(beads.x*.77+film*.14)+rain*line*.34)*visibility,0.,.93);
}
