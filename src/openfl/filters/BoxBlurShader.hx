package openfl.filters;

#if !flash
/**
	The blur of the filters, as Flash has it: each pass gives every pixel the average of
	those in a box around it that is as wide as `blurX`, or as high as `blurY`. The
	pixels at both ends count for the part of them that is inside the box.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:dox(hide) @:noCompletion class BoxBlurShader extends BitmapFilterShader
{
	@:glFragmentHeader("uniform vec2 uDirection;
		uniform vec4 uBox;

		vec4 getBlurred()
		{
			vec2 pixel = uDirection / openfl_TextureSize;
			vec4 sum = texture2D(openfl_Texture, openfl_TextureCoordv);

			// halfway between two pixels, one read gives both of them
			for (int i = 0; i < 64; i++)
			{
				if (float(i) >= uBox.x) break;
				vec2 offset = pixel * (float(i) * 2.0 + 1.5);
				sum += (texture2D(openfl_Texture, openfl_TextureCoordv - offset) + texture2D(openfl_Texture, openfl_TextureCoordv + offset)) * 2.0;
			}

			// what is left at both ends
			vec2 end = pixel * uBox.y;
			sum += (texture2D(openfl_Texture, openfl_TextureCoordv - end) + texture2D(openfl_Texture, openfl_TextureCoordv + end)) * uBox.z;

			// Flash rounds down, which can be seen where a strength makes more of what is left of a glow
			return floor(sum * uBox.w * 255.0 + 0.05) / 255.0;
		}")
	@:glFragmentSource("#pragma header

		void main(void) {

			gl_FragColor = getBlurred();

		}")
	public function new()
	{
		super();

		#if !macro
		uDirection.value = [1, 0];
		uBox.value = [0, 1, 0, 1];
		#end
	}

	/**
		How many passes there are in one direction for a blur of this size.
	**/
	public static function getNumPasses(blur:Float, quality:Int):Int
	{
		return blur > 1 && quality > 0 ? quality : 0;
	}

	/**
		How many pixels there have to be around what is blurred for a blur of this size.
	**/
	public static function getReach(blur:Float, quality:Int):Int
	{
		var passes = getNumPasses(blur, quality);
		if (passes == 0) return 0;

		// Each pass reaches half a box further. In software, Lime gives wrong pixels where something is closer than
		// that to the left or the top, so there is half a box more.
		var half = Math.ceil(blur / 2);
		var reach = half * (passes + 1);

		// The far end of many passes is empty: they come close to a bell curve, which has ended after three times its
		// deviation. Lime never makes more than three.
		var end = Math.ceil(3 * Math.sqrt(passes * (blur * blur - 1) / 12));
		if (end < half * 4) end = half * 4;

		return (reach < end ? reach : end) + 1;
	}

	/**
		Sets the direction and the size of the next pass.
	**/
	public function setBlur(horizontal:Bool, blur:Float):Void
	{
		#if !macro
		uDirection.value[0] = horizontal ? 1 : 0;
		uDirection.value[1] = horizontal ? 0 : 1;

		if (blur < 1) blur = 1;
		if (blur > 255) blur = 255;

		// the pixels on each side that are all inside of the box, and the part of the next one that is
		var side = (blur - 1) / 2;
		var count = Math.floor(side);
		var part = side - count;

		// with an odd number of pixels, the last one is read together with that part
		var isOdd = (count & 1) == 1;

		uBox.value[0] = count >> 1;
		uBox.value[1] = isOdd ? count + part / (1 + part) : count + 1;
		uBox.value[2] = isOdd ? 1 + part : part;
		uBox.value[3] = 1 / blur;
		#end
	}
}
#end
