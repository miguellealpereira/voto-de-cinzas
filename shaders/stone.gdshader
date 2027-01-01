shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform vec3 feet = vec3(0.0,-10000.0,0.0);
uniform sampler2D slate : repeat_enable, filter_linear_mipmap;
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
	vec2 strata = texture(field,cross_uv*0.31 + patchiness*0.13).rg;
	float veins = strata.r;
	vec2 grains = texture(field,uv*1.05).rg;
	float grit = grains.r;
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
	vec3 offset = (place-feet)*vec3(1.0,2.6,1.0);
	float radius_sq = dot(offset,offset);
	float contact = 1.0 - 0.62*exp(-9.0*radius_sq) - 0.38*exp(-2.8*radius_sq);
	float visibility = strata.g * mix(1.0,grains.g,0.55) * (1.0-0.32*seam);
	float occlusion = mix(1.0,visibility,nearby) * mix(0.32,1.0,contact);
	// Trail tops carry a zero alpha tag in the opaque vertex buffer.
	if (COLOR.a < .5) {
		vec3 strata_mask = texture(slate,place.xz*.58).rgb;
		float fissure = strata_mask.b*nearby;
		ALBEDO *= 1.0 + nearby*(strata_mask.r-.5)*.94 - .48*fissure;
		ALBEDO *= mix(vec3(1.0),vec3(.66,.91,.43),nearby*strata_mask.g);
		ROUGHNESS = mix(ROUGHNESS,.92,max(fissure,nearby*strata_mask.g));
		occlusion *= 1.0-.35*fissure;
	}
	AO = occlusion;
	ALBEDO *= mix(1.0,occlusion,0.55);
	AO_LIGHT_AFFECT = 0.1;
}
