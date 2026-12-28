package openfl.filters;

#if !flash
/**
	The last pass of GradientGlowFilter and GradientBevelFilter: takes the colors out of the gradient and
	puts them together with the object.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:dox(hide) @:noCompletion class GradientFilterShader extends BitmapFilterShader
{
	@:glFragmentHeader("uniform sampler2D sourceBitmap;
		uniform sampler2D gradient;
		uniform vec2 uOffset;
		uniform float uStrength;
		uniform float uPlace;
		uniform bool uIsBevel;
		uniform bool uKnockout;

		float getAlpha(vec2 position)
		{
			// nothing outside of the texture, whose edge would be repeated there
			vec2 inside = step(vec2(0.0), position) * step(position, vec2(1.0));

			return texture2D(openfl_Texture, position).a * inside.x * inside.y * 255.0;
		}")
	@:glFragmentSource("#pragma header

		void main(void) {

			vec2 offset = uOffset / openfl_TextureSize;
			float level = getAlpha(openfl_TextureCoordv - offset) * uStrength;

			if (uIsBevel)
			{
				// without a difference between both sides, it is the middle of the gradient
				level = (256.0 + getAlpha(openfl_TextureCoordv + offset) * uStrength - level) / 2.0;
			}

			level = clamp(floor(level + 0.01), 0.0, 255.0);

			vec4 color = texture2D(gradient, vec2((level + 0.5) / 256.0, 0.5));
			vec4 object = texture2D(sourceBitmap, openfl_TextureCoordv);

			if (uPlace == 1.0)
			{
				gl_FragColor = color * object.a;
				if (!uKnockout) gl_FragColor += object * (1.0 - color.a);
			}
			else if (uPlace == 0.0)
			{
				gl_FragColor = color * (1.0 - object.a);
				if (!uKnockout) gl_FragColor += object;
			}
			else
			{
				gl_FragColor = color;
				if (!uKnockout) gl_FragColor += object * (1.0 - color.a);
			}

		}")
	public function new()
	{
		super();

		#if !macro
		uOffset.value = [0, 0];
		uStrength.value = [1];
		uPlace.value = [0];
		uIsBevel.value = [false];
		uKnockout.value = [false];
		#end
	}
}
#end
