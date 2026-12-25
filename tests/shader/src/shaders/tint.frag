#pragma header

uniform vec3 tint;
/* uniform float unused; */

void main(void) {
	#pragma body
	gl_FragColor = vec4(tint, 1.0) * gl_FragColor.a;
}
