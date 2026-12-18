shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform float offset;
varying vec3 tint;
float hash21(vec2 p) {
	vec3 a = fract(p.xyx*vec3(.1031,.1030,.0973));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)), hash21(i+1.0),f.x),f.y);
}

void vertex() {
	mat4 facing = INV_VIEW_MATRIX;
	facing[3] = MODEL_MATRIX[3];
	MODELVIEW_MATRIX = VIEW_MATRIX*facing;
	tint = vec3(.45,.09,.043);
}
void fragment() {
	float up = 1.0-UV.y;
	float phase = TIME*.66 + offset;
	float thickness = .035+.24*up;
	float smoke = n(vec2(UV.x*9.0,UV.y*5.0+phase))*.72 + n(vec2(UV.x*16.,UV.y*12.+phase*2.0))*.28;
	float x = UV.x-.5 - .18*up*up - (smoke-.5)*thickness*1.92;
	float body = 1.0-smoothstep(.0,thickness,abs(x));
	ALBEDO = mix(vec3(1.55,.082,.019),tint,smoothstep(.0,.31,up));
	ALPHA = clamp(body*smoke*1.43*(1.0-up)*(1.0-up),0.0,.85);
}
