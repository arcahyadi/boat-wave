shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float elapsed;
uniform float rain;
uniform float wiper;
uniform float light_level;
uniform float visibility = 1.;

void fragment(){
	vec2 grid = UV*vec2(34.,20.);
	vec2 cell = floor(grid);
	vec2 jitter = fract(sin(vec2(dot(cell,vec2(27.1,115.7)),dot(cell,vec2(173.2,47.3))))*3918.36);
	float phase = fract(elapsed*(.24+jitter.y*.24) + jitter.x*13.61);
	vec2 offset = fract(grid)-.5+(jitter-.5)*.69;
	offset.y += .12-.28*phase*phase;
	float live = smoothstep(.08,.42,phase)*(1.-smoothstep(.80,.99,phase));
	float size = (.064 + .098*jitter.x)*live;
	float lens = (1.-smoothstep(size-.035,size,length(offset*vec2(1.,.7))))*step(.26,jitter.y);
	float glare = smoothstep(-.02,.095,offset.y)*lens;
	vec2 windshield = (vec2(UV.x,1.-UV.y)-vec2(.817,.0))*vec2(1.52,.81);
	float sweep = atan(-windshield.x,windshield.y);
	float clear = smoothstep(-.34,-.18,sweep)*(1.-smoothstep(1.32,1.44,sweep));
	clear *= 1.-smoothstep(.58,.65,length(windshield));
	float beads = lens * rain * (1.-.95*clear*wiper);
	float reflection = .15*pow(1.-abs(dot(NORMAL,VIEW)),2.);
	ALBEDO = mix(vec3(.08,.24,.34),vec3(.76,.91,.98),glare)*light_level;
	ALPHA = (.068 + reflection+beads*.64)*visibility;
}
