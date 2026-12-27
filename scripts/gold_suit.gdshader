shader_type canvas_item;
// Keeps the light and shade of the picture and swaps its teal for gold.

varying vec4 shade;

void vertex() {
	shade = COLOR;
}

void fragment() {
	vec4 picture = texture(TEXTURE, UV);
	float light = dot(picture.rgb, vec3(0.25, 0.5, 0.25));
	vec3 gold = mix(vec3(0.16, 0.05, 0.02), vec3(1.0, 0.68, 0.14), smoothstep(0.02, 0.55, light));
	COLOR = vec4(mix(gold, vec3(1.0, 0.97, 0.78), smoothstep(0.5, 0.95, light)), picture.a) * shade;
}
