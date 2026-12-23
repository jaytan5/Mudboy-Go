shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D surface_map : filter_linear_mipmap;
varying float model_height;

void vertex() {
 model_height = VERTEX.y;
}

// All lights are in camera space so the highlights travel over the turning model.
float soft_light(vec3 n, vec3 direction, float wrap) {
 return max(0.0, (dot(n, normalize(direction)) + wrap) / (1.0 + wrap));
}

float glint(vec3 n, vec3 view_dir, vec3 direction, float power) {
 return pow(max(dot(n, normalize(view_dir + normalize(direction))), 0.0), power);
}

void fragment() {
 vec3 texel = texture(albedo_map, UV).rgb;
 vec3 base = OUTPUT_IS_SRGB ? pow(texel, vec3(2.2)) : texel;
 // Blender bake: occlusion, skin, and a shared eye / brass response.
 vec3 surface = texture(surface_map, UV).rgb;
 float skin = surface.g;
 float glass = smoothstep(0.68, 0.94, surface.b);
 float brass = smoothstep(0.16, 0.51, surface.b) * (1.0 - glass);
 // Keep the correction under the bangs inside the baked forehead mask.
 float forehead = smoothstep(0.901, 0.918, model_height) * smoothstep(0.36, 0.88, skin);
 base = mix(base, max(base, vec3(0.86, 0.433, 0.33)), forehead);
 vec2 xy = texture(normal_map, UV).rg * 2.0 - 1.0;
 vec3 n = normalize(NORMAL + (TANGENT * xy.x + BINORMAL * xy.y) * mix(0.51, 0.12, max(skin, glass)));
 vec3 view_dir = normalize(VIEW);
 vec3 key = vec3(-0.51, 0.96, 0.89);
 vec3 bounce = vec3(0.82, 0.23, 0.67);
 vec3 warm_rim = vec3(-0.79, 0.5, -0.72);
 vec3 blue_rim = vec3(0.84, 0.32, -0.79);

 float ao = mix(0.145, 1.0, pow(surface.r, 1.15));
 float wrap = mix(0.085, 0.28, skin);
 vec3 light = vec3(0.145, 0.157, 0.216);
 light += vec3(1.43, 1.188, 1.052) * soft_light(n, key, wrap);
 light += vec3(0.24, 0.293, 0.395) * soft_light(n, bounce, 0.1);
 light += vec3(0.196, 0.114, 0.079) * max(-n.y, 0.0);
 light += vec3(0.16, 0.044, 0.024) * skin * (1.0 - soft_light(n, key, 0.0));
 float edge = 1.0 - max(dot(n, view_dir), 0.0);
 vec3 rim = vec3(1.37, 0.764, 0.33) * soft_light(n, warm_rim, 0.08);
 rim += vec3(0.469, 0.753, 1.23) * soft_light(n, blue_rim, 0.04);

 vec3 color = base * light * ao;
 color += rim * (base + 0.42 * edge) * sqrt(ao);
 float shine = glint(n, view_dir, key, 24.0);
 color += vec3(1.0, 0.88, 0.76) * shine * 0.045 * ao;
 color += glass * vec3(0.46, 0.54, 0.71) * glint(n, view_dir, vec3(-0.4, 1.0, -0.15), 22.0);
 color += brass * (vec3(1.0, 0.78, 0.39) * (0.76 * glint(n, view_dir, key, 65.0) + 0.38 * glint(n, view_dir, bounce, 48.0)) + 0.24 * rim) * ao;
 color += glass * (vec3(0.34, 0.39, 0.48) * glint(n, view_dir, key, 80.0) + vec3(1.65) * glint(n, view_dir, vec3(0.2, 0.33, 1.0), 520.0));
 // Soft shoulder to retain highlights in the fleece and on the cheeks.
 color = color / (0.985 + 0.34 * color);
 ALBEDO = OUTPUT_IS_SRGB ? pow(color, vec3(1.0 / 2.2)) : color;
}
