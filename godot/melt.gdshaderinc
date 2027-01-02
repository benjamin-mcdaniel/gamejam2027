// Anything between the camera and the mage melts into fine grain instead of blocking the view.
global uniform vec3 hero_at;
bool melted(vec3 place, mat4 view, vec2 pixel) {
	vec3 to = (view * vec4(hero_at, 1.0)).xyz; float far = dot(to, to), t = clamp(dot(place, to) / max(far, 0.01), 0.0, 1.0);
	float open_ = min(smoothstep(0.45, 1.35, length(place - to * t)) + smoothstep(0.80, 0.97, t), smoothstep(0.5, 2.0, length(place)));
	return open_ < 0.99 && fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715)))) > open_;
}
