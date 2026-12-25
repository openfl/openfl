#pragma header

uniform vec2 shift;

void main(void) {
	#pragma body
	gl_Position.xy += shift;
}
