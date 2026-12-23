shader_type canvas_item;
render_mode unshaded;

void fragment() {
 vec2 p = (UV - vec2(0.50, 0.38)) * vec2(1.78, 1.0);
 float halo = exp(-dot(p, p) * 4.6);
 vec3 color = mix(vec3(0.043, 0.048, 0.077), vec3(0.225, 0.267, 0.338), halo);
 float floor_light = smoothstep(0.69, 0.97, UV.y) * exp(-p.x * p.x * 3.1);
 color += floor_light * mix(vec3(0.31, 0.211, 0.128), vec3(0.085, 0.136, 0.196), smoothstep(-0.39, 0.36, p.x));
 // Subtle dithering keeps the broad studio gradients smooth at 8-bit output.
 color += (fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.005837)))) - 0.5) / 255.0;
 COLOR = vec4(color, 1.0);
}
