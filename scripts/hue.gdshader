shader_type canvas_item;
// Turns the colours of a picture round the colour wheel.

uniform float turn = 0.0;
uniform float strength = 1.0;
uniform float gain = 1.0;
varying vec4 shade;

void vertex() {
	shade = COLOR;
}

void fragment() {
	vec4 picture = texture(TEXTURE, UV);
	float angle = turn * TAU;
	vec3 axis = vec3(0.57735);
	vec3 turned = picture.rgb * cos(angle) + cross(axis, picture.rgb) * sin(angle) + axis * dot(axis, picture.rgb) * (1.0 - cos(angle));
	float grey = dot(turned, vec3(0.333));
	COLOR = vec4(clamp(mix(vec3(grey), turned, strength) * gain, 0.0, 1.0), picture.a) * shade;
}
