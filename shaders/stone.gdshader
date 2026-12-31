shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform float strength = 1.0;
varying vec3 place;

void vertex(){
	place = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment(){
	// A second skew projection breaks repetition on both vertical walls and roads.
	vec2 uv = place.xz + place.y*vec2(0.48,0.79);
	vec2 cross_uv = mat2(vec2(0.8,0.6),vec2(-0.6,0.8))*place.xz + place.y*vec2(-0.81,0.3);
	float patchiness = texture(field,uv*0.043).r;
	float veins = texture(field,cross_uv*0.31 + patchiness*0.13).r;
	float grit = texture(field,uv*1.05).r;
	float seam = 1.0-smoothstep(0.0,0.036+fwidth(veins),abs(veins-0.38));
	float nearby = 1.0-smoothstep(6.0,32.0,length(VERTEX));
	float wear = (patchiness-0.5)*0.85+(veins-0.5)*0.57+nearby*((grit-0.5)*0.66-0.19*seam);
	// Pull the grit gradient back through the world projection, even on meshes without tangents.
	vec4 detail = texture(relief,uv*1.05);
	vec3 bump = detail.xyz*2.0-1.0;
	vec2 slope = bump.xy/max(bump.z,0.4);
	vec3 delta = mat3(VIEW_MATRIX)*vec3(slope.x,dot(slope,vec2(0.48,0.79)),slope.y);
	vec3 n = normalize(NORMAL);
	NORMAL = normalize(n + (delta-n*dot(n,delta))*nearby*strength*0.65);
	ALBEDO = COLOR.rgb * clamp(1.0+strength*wear,0.48,1.46);
	// Recesses stay matte while smoother exposed grains catch the sky.
	float grain = detail.a + (patchiness-0.5)*0.48 + (0.5-veins)*0.32;
	float rough = mix(clamp(grain,0.29,0.94),0.96,seam*0.85);
	ROUGHNESS = mix(0.81,rough,nearby);
	SPECULAR = 0.32;
}
