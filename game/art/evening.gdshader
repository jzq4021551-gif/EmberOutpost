shader_type sky;
uniform float night = 0.0;

float hash21(vec2 p) {
	vec3 p3 = fract(p.xyx * vec3(0.1031, 0.103, 0.0973));
	p3 += dot(p3,p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i + vec2(1.0,0.0)),f.x),
		mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0)),f.x),f.y);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 sun = normalize(vec3(0.163,0.361,-1.0));
	{
		vec2 p = d.xz / (max(0.0,d.y) + 0.085) * vec2(1.48,2.7);
		float n = smooth_noise(p)*0.56 + smooth_noise(p*2.2)*0.29 + smooth_noise(p*5.9)*0.15;
		float facing = max(dot(d,sun),0.0);
		vec3 low = mix(vec3(0.14,0.29,0.41),vec3(1.3,0.49,0.19),pow(facing,13.0));
		vec3 base = mix(low,vec3(0.021,0.071,0.14),smoothstep(0.02,0.66,d.y));
		vec3 clouds = vec3(0.048,0.104,0.135) + pow(facing,18.0)*vec3(0.29,0.12,0.087);
		base = mix(base,clouds,smoothstep(0.29,0.79,n)*0.84);
		base += vec3(1.6,0.72,0.28)*pow(facing,88.0)*(1.1-n);
		COLOR = base;
		COLOR += vec3(3.0,1.8,0.83) * (1.0-smoothstep(0.031,0.034,length(d-sun)));
		vec3 dusk = mix(vec3(0.036,0.09,0.18),vec3(0.005,0.013,0.043),smoothstep(0.0,0.55,d.y));
		COLOR = mix(COLOR,dusk*(0.56+n*0.8),night);
	}
}
