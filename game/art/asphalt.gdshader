shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
varying vec3 world;
float hash21(vec2 p) {
	vec3 p3 = fract(p.xyx*vec3(.1031,.1030,.0973));
	p3 += dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)), hash21(i+1.0),f.x),f.y);
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 p = world.xz;
	float grit = hash21(floor(p*63.0));
	float rough = noise(p*6.1)*0.6 + noise(p*16.0)*0.4;
	float pockets = noise(p*vec2(.66,1.28))*0.52 + noise(p*.243)*0.36 + rough*.12;
	float wet = smoothstep(.591,.636,pockets);
	float road = noise(p*1.18)*.12+rough*.22+grit*.16+.70;
	float tires = (1.0-smoothstep(.09,.24,abs(abs(abs(p.x)-3.5)-.84+sin(p.y*.32)*.14)));
	road *= 1.0-.16*tires;
	ALBEDO = mix(vec3(.052,.070,.086)*road,vec3(.022,.033,.044),wet);
	ROUGHNESS = mix(.76+rough*.13,.32+rough*.14,wet);
	SPECULAR = mix(.34,.74,wet);
	// A tinted reflection softens the transition into patches of standing water.
	vec3 v = normalize(CAMERA_POSITION_WORLD-world);
	float angle = pow(1.0-max(0.0,v.y),3.0);
	float haze = .52+noise(vec2(v.x*30.0,v.z*2.0 + rough*.09))*.48;
	EMISSION = wet*angle*vec3(.064,.12,.16)*haze;
	if (OUTPUT_IS_SRGB) {
		ALBEDO = pow(ALBEDO, vec3(.55));
		SPECULAR *= .47;
		EMISSION *= 1.45;
	}
}
