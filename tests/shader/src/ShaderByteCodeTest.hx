package;

#if !flash
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Shader;
import openfl.display.ShaderData;
import openfl.display.ShaderJob;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.errors.ArgumentError;
import openfl.filters.ShaderFilter;
import openfl.geom.Matrix;
import openfl.utils.ByteArray;
import openfl.Lib;
import openfl.Vector;
import utest.Assert;
import utest.Test;

/**
	Byte code does nothing, and says nothing, unless a library has registered that reads it. The one here only
	stands in for such a library, and gives its shaders a source that shows what OpenFL tells it.
**/
@:access(openfl.display.Shader)
@:access(openfl.display.ShaderInput)
@:access(openfl.display.ShaderParameter)
class ShaderByteCodeTest extends Test
{
	// The place of each pixel as its color: a program that every version of Flash takes
	private static inline var PROGRAM:String = "a501000000a4010074a101020a000c5f4f7574436f6f726400a1020400000f647374001d0000c10a001000";

	private static inline var VERTEX:String = "attribute vec4 openfl_Position;
		attribute vec2 openfl_TextureCoord;
		uniform mat4 openfl_Matrix;
		uniform vec2 openfl_TextureSize;
		varying vec2 place;
		varying vec2 size;
		void main(void) {
			place = openfl_TextureCoord * openfl_TextureSize;
			size = openfl_TextureSize;
			gl_Position = openfl_Matrix * openfl_Position;
		}";

	private static inline var HEAD:String = "#ifdef GL_ES
		precision highp float;
		#endif
		varying vec2 place;
		varying vec2 size;
		";

	private static var channels:Int;
	private static var given:Array<ByteArray>;
	private static var source:String;

	public function setup():Void
	{
		channels = 4;
		given = [];
		source = HEAD + "void main(void) { gl_FragColor = vec4(1.0); }";
	}

	public function teardown():Void
	{
		Shader.__byteCodeLoader = null;
	}

	private static function register():Void
	{
		Shader.__byteCodeLoader = function(shader:Shader, code:ByteArray):Void
		{
			given.push(code);
			if (code == null || code.length == 0) throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);

			shader.glVertexSource = VERTEX;
			shader.glFragmentSource = source;
			shader.__init();
			shader.__resultChannels = channels;

			for (input in shader.__inputBitmapData)
			{
				input.__sizeName = input.name + "_size";
			}

			if (shader.__inputBitmapData.length > 0) shader.__bitmap = shader.__inputBitmapData[0];

			for (parameter in shader.__paramBool) parameter.__isFilled = true;
			for (parameter in shader.__paramFloat) parameter.__isFilled = true;
			for (parameter in shader.__paramInt) parameter.__isFilled = true;
		};
	}

	private static function getBytes(hex:String):ByteArray
	{
		var bytes = new ByteArray();

		for (i in 0...hex.length >> 1)
		{
			bytes.writeByte(Std.parseInt("0x" + hex.substr(i * 2, 2)));
		}

		bytes.position = 0;
		return bytes;
	}

	private static function equalNumbers(expected:Array<Float>, actual:Vector<Float>, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected.length, actual.length, pos);

		for (i in 0...expected.length)
		{
			Assert.floatEquals(expected[i], actual[i], 0.00001, pos);
		}
	}

	private static function describe(shader:Shader):String
	{
		return [for (name in Reflect.fields(shader.data)) name].join(" ") + "|" + shader.glVertexSource + "|" + shader.glFragmentSource;
	}

	public function test_noLibrary():Void
	{
		Assert.isNull(Shader.__byteCodeLoader);

		var before = describe(new Shader());

		for (bytes in [null, new ByteArray(), getBytes("a5"), getBytes("ff00ff00ff"), getBytes(PROGRAM), getBytes(PROGRAM.substr(0, 60))])
		{
			var shader = new Shader();
			var data = shader.data;
			shader.byteCode = bytes;
			Assert.equals(before, describe(shader));
			Assert.isTrue(data == shader.data);
			Assert.equals(before, describe(new Shader(bytes)));
		}
	}

	public function test_noLibrary_keepsSource():Void
	{
		var shader = TestShaders.make("constant");
		var before = describe(shader);
		shader.data.color.value = [1, 2, 3, 4];
		shader.byteCode = getBytes(PROGRAM);
		Assert.equals(before, describe(shader));
		Assert.equals(3, shader.data.color.value[2]);
	}

	public function test_noLibrary_data():Void
	{
		for (bytes in [null, new ByteArray(), getBytes("a5"), getBytes(PROGRAM)])
		{
			Assert.equals(0, Reflect.fields(new ShaderData(bytes)).length);
		}
	}

	public function test_noLibrary_job():Void
	{
		var bitmapData = new BitmapData(1, 1, true, 0x80402010);
		new ShaderJob(new Shader(getBytes(PROGRAM)), bitmapData).start(true);
		Assert.equals("80402010", StringTools.hex(bitmapData.getPixel32(0, 0), 8));
	}

	public function test_register():Void
	{
		register();

		new Shader();
		new Shader(null);
		Assert.equals(0, given.length);

		var bytes = getBytes(PROGRAM);
		var shader = new Shader(bytes);
		Assert.equals(1, given.length);
		Assert.isTrue(given[0] == bytes);
		Assert.equals(source, shader.glFragmentSource);

		var other = getBytes(PROGRAM);
		source += "\n";
		shader.byteCode = other;
		Assert.equals(2, given.length);
		Assert.isTrue(given[1] == other);
		Assert.equals(source, shader.glFragmentSource);
	}

	public function test_register_errors():Void
	{
		register();

		var shader = new Shader(getBytes(PROGRAM));
		var before = describe(shader);

		for (bytes in [null, new ByteArray()])
		{
			try
			{
				shader.byteCode = bytes;
				Assert.fail("There is no error");
			}
			catch (error:ArgumentError)
			{
				Assert.equals(2004, error.errorID);
			}

			Assert.equals(before, describe(shader));
		}

		try
		{
			new Shader(new ByteArray());
			Assert.fail("There is no error");
		}
		catch (error:ArgumentError)
		{
			Assert.equals(2004, error.errorID);
		}
	}

	public function test_register_data():Void
	{
		register();
		source = HEAD + "uniform float amount; void main(void) { gl_FragColor = vec4(amount); }";
		var data = new ShaderData(getBytes(PROGRAM));
		Assert.equals(1, given.length);
		Assert.notNull(data.amount);

		Assert.equals(0, Reflect.fields(new ShaderData(null)).length);
		Assert.equals(1, given.length);
	}

	public function test_resultChannels():Void
	{
		if (TestDrawing.skip()) return;

		register();
		source = HEAD + "void main(void) { gl_FragColor = vec4(place, 7.0, 8.0); }";

		for (i in 0...5)
		{
			channels = i;
			var shader = new Shader(getBytes(PROGRAM));
			var vector = new Vector<Float>();
			new ShaderJob(shader, vector, 2, 1).start(true);
			equalNumbers([0.5, 0.5, 7, 8].slice(0, i).concat([1.5, 0.5, 7, 8].slice(0, i)), vector);

			var bytes = new ByteArray();
			new ShaderJob(shader, bytes, 2, 1).start(true);
			Assert.equals(i * 8, bytes.length);

			// One number or two are no color
			var bitmapData = new BitmapData(1, 1, true, 0);
			new ShaderJob(shader, bitmapData).start(true);
			Assert.equals(i < 3 ? 0 : 0xFF, bitmapData.getPixel32(0, 0) >>> 24);
		}

		// A new source is not from the byte code
		channels = 1;
		var shader = new Shader(getBytes(PROGRAM));
		shader.glFragmentSource = source + "\n";
		var vector = new Vector<Float>();
		new ShaderJob(shader, vector, 1, 1).start(true);
		equalNumbers([0.5, 0.5, 7, 8], vector);
	}

	public function test_hasNumbers():Void
	{
		if (TestDrawing.skip()) return;

		register();
		source = HEAD + "uniform bool openfl_HasNumbers; void main(void) { gl_FragColor = openfl_HasNumbers ? vec4(5.0) : vec4(0.0, 1.0, 0.0, 1.0); }";
		var shader = new Shader(getBytes(PROGRAM));

		for (i in 0...2)
		{
			var vector = new Vector<Float>();
			new ShaderJob(shader, vector, 1, 1).start(true);
			equalNumbers([5, 5, 5, 5], vector);

			var bitmapData = new BitmapData(1, 1, true, 0);
			new ShaderJob(shader, bitmapData).start(true);
			Assert.equals("FF00FF00", StringTools.hex(bitmapData.getPixel32(0, 0), 8));
		}
	}

	public function test_inputSize():Void
	{
		if (TestDrawing.skip()) return;

		register();
		source = HEAD + "uniform sampler2D first; uniform  vec4 first_size;
			void main(void) { gl_FragColor = vec4(first_size.xy, 1.0 / first_size.zw) + 0.0 * texture2D(first, place); }";
		var shader = new Shader(getBytes(PROGRAM));

		shader.data.first.input = new BitmapData(3, 2, true, 0);
		var vector = new Vector<Float>();
		new ShaderJob(shader, vector, 1, 1).start(true);
		equalNumbers([3, 2, 3, 2], vector);

		// The third is below 0 for numbers
		shader.data.first.input = Vector.ofArray([for (i in 0...20) 0.0]);
		shader.data.first.width = 1;
		shader.data.first.height = 5;
		new ShaderJob(shader, vector, 1, 1).start(true);
		equalNumbers([1, 5, -1, 5], vector);
	}

	public function test_inputChannels():Void
	{
		if (TestDrawing.skip()) return;

		register();
		source = HEAD + "uniform sampler2D first; void main(void) { gl_FragColor = texture2D(first, place / size); }";
		var shader = new Shader(getBytes(PROGRAM));
		shader.data.first.channels = 2;
		shader.data.first.input = Vector.ofArray([1.0, 2, 3, 4, 5, 6, 7, 8]);
		shader.data.first.width = 2;
		shader.data.first.height = 1;
		var vector = new Vector<Float>();
		new ShaderJob(shader, vector, 2, 1).start(true);
		equalNumbers([1, 2, 0, 1, 3, 4, 0, 1], vector);

		// Each pixel has two, so that these are not enough
		shader.data.first.input = Vector.ofArray([1.0, 2, 3]);
		vector = new Vector<Float>();
		new ShaderJob(shader, vector, 2, 1).start(true);
		Assert.equals(0, vector.length);
	}

	public function test_shortValues():Void
	{
		if (TestDrawing.skip()) return;

		register();
		source = HEAD + "uniform vec4 a; uniform ivec3 b; uniform bvec2 c; uniform mat2 d;
			void main(void) { gl_FragColor = vec4(a.x + a.w * 1000.0, float(b.y + b.z * 1000), c.x && !c.y ? 1.0 : 0.0, d[0].y + d[1].y * 1000.0) / 8.0; }";
		var shader = new Shader(getBytes(PROGRAM));
		var data = shader.data;

		for (i in 0...3)
		{
			// The second time there are enough, so that the third can see those of the second
			data.a.value = i == 1 ? [7.0, 7, 7, 7] : [1.0, 2, 3];
			data.b.value = i == 1 ? [7, 7, 7] : [1, 2];
			data.c.value = i == 1 ? [true, true] : [true];
			data.d.value = i == 1 ? [7.0, 7, 7, 7] : [1.0, 3, 5];
			var expected = i == 1 ? [7007.0 / 8, 7007.0 / 8, 0, 7007.0 / 8] : [0.125, 0.25, 0.125, 0.375];

			var vector = new Vector<Float>();
			new ShaderJob(shader, vector, 1, 1).start(true);
			equalNumbers(expected, vector);

			var shape = new Shape();
			shape.graphics.beginShaderFill(shader);
			shape.graphics.drawRect(0, 0, 2, 2);
			var alpha = Math.min(1, expected[3]);
			var color = TestDrawing.draw(shape, 2, 2).getPixel32(0, 0);
			Assert.floatEquals(alpha * 255, color >>> 24, 1);
			Assert.floatEquals(Math.min(1, expected[1] / alpha) * 255, (color >> 8) & 0xFF, 2);
		}
	}

	public function test_filterArea():Void
	{
		if (TestDrawing.skip()) return;

		register();
		source = HEAD + "uniform sampler2D first; uniform vec4 openfl_FilterArea;
			void main(void) { gl_FragColor = vec4(openfl_FilterArea.xyz / 16.0, 1.0) + 0.0 * texture2D(first, place); }";
		var filter = new ShaderFilter(new Shader(getBytes(PROGRAM)));
		filter.leftExtension = 2;
		filter.topExtension = 1;
		filter.rightExtension = 3;
		var bitmap = new Bitmap(new BitmapData(4, 4, false, 0));
		bitmap.x = bitmap.y = 4;
		var container = new Sprite();
		container.addChild(bitmap);

		// The picture starts at 2, 1, and 9 pixels across belong to the result
		bitmap.filters = [filter];
		TestDrawing.equalPixels("ff20108f", TestDrawing.draw(container, 16, 16), 5, 5);

		// The first of two starts further in: the second adds more around it
		bitmap.filters = [filter, new ShaderFilter(new Shader(getBytes(PROGRAM)))];
		TestDrawing.equalPixels("ff00008f", TestDrawing.draw(container, 16, 16), 5, 5);

		// It is for filters only
		bitmap.filters = null;
		var shape = new Shape();
		var shader = filter.shader;
		shape.graphics.beginShaderFill(shader);
		shape.graphics.drawRect(0, 0, 4, 4);
		TestDrawing.equalPixels("ff000000", TestDrawing.draw(shape, 4, 4), 1, 1);
	}

	public function test_fill():Void
	{
		if (TestDrawing.skip()) return;

		register();
		// The first input is the picture of the fill, whatever its name
		source = HEAD + "uniform sampler2D first; uniform float amount;
			void main(void) { gl_FragColor = vec4(texture2D(first, place / size).rg, amount, 1.0); }";
		var shader = new Shader(getBytes(PROGRAM));
		shader.data.first.input = new BitmapData(2, 1, false, 0x8040FF);
		shader.data.amount.value = [1];
		var shape = new Shape();
		shape.graphics.beginShaderFill(shader);
		shape.graphics.drawRect(0, 0, 2, 1);
		TestDrawing.equalPixels("ff8040ff ff8040ff", TestDrawing.draw(shape, 2, 1), 0, 0);

		// Not the 1 of the last fill
		shader.data.amount.value = null;
		shape.graphics.clear();
		shape.graphics.beginShaderFill(shader);
		shape.graphics.drawRect(0, 0, 2, 1);
		TestDrawing.equalPixels("ff804000 ff804000", TestDrawing.draw(shape, 2, 1), 0, 0);

		// A line is filled the same way
		shader.data.amount.value = [1];
		shape.graphics.clear();
		shape.graphics.lineStyle(4);
		shape.graphics.lineShaderStyle(shader);
		shape.graphics.moveTo(0, 2);
		shape.graphics.lineTo(8, 2);
		TestDrawing.equalPixels("ff8040ff ff8040ff", TestDrawing.draw(shape, 8, 4), 4, 1);

		// Without a picture there is no size
		source = HEAD + "void main(void) { gl_FragColor = vec4(size.x > 0.0 ? 1.0 : 0.0, 0.5, 0.0, 1.0); }";
		shape.graphics.clear();
		shape.graphics.beginShaderFill(new Shader(getBytes(PROGRAM)));
		shape.graphics.drawRect(0, 0, 2, 1);
		TestDrawing.equalPixels("ff008000", TestDrawing.draw(shape, 2, 1), 0, 0);
	}

	// The numbers are those of AIR 32: the place / 64 in red and green. Blue says that there is a size.
	public function test_fillMatrix():Void
	{
		if (TestDrawing.skip()) return;

		register();
		source = HEAD + "void main(void) { gl_FragColor = vec4(place / 64.0, size.x > 0.0 ? 1.0 : 0.0, 1.0); }";
		var shader = new Shader(getBytes(PROGRAM));
		var matrix = new Matrix(2, 0, 0, 2, 1, 0);
		var shape = new Shape();
		var graphics = shape.graphics;
		graphics.beginShaderFill(shader, matrix);
		// The matrix is the one of the call
		matrix.identity();
		graphics.drawRect(0, 0, 5, 5);
		graphics.beginShaderFill(shader);
		graphics.drawRect(5, 0, 5, 5);
		graphics.beginShaderFill(shader, new Matrix(0, 1, -1, 0, 5, 1));
		graphics.drawRect(0, 5, 5, 5);
		// Without an inverse it is as if there were none
		graphics.beginShaderFill(shader, new Matrix(1, 1, 1, 1, 2, 1));
		graphics.drawRect(5, 5, 5, 5);
		var bitmapData = TestDrawing.draw(shape, 10, 10);
		TestDrawing.equalPixels("ff0001ff ff0101ff ff0301ff ff0501ff ff0701ff ff000000 ff000000", bitmapData, 0, 0);
		TestDrawing.equalPixels("ff0009ff ff0109ff ff0309ff ff0509ff ff0709ff ff000000 ff000000", bitmapData, 0, 4);
		// The place down is counted from the top of the shape, which is 5 further up
		TestDrawing.equalPixels("ff1212ff ff120eff ff120aff ff1206ff ff1202ff ff000000 ff000000", bitmapData, 0, 5);

		// With a picture, and the same without a matrix after it
		source = HEAD + "uniform sampler2D first;
			void main(void) { gl_FragColor = vec4(texture2D(first, place / size).rg, size.x / 255.0, 1.0); }";
		shader = new Shader(getBytes(PROGRAM));
		var picture = new BitmapData(2, 1, false, 0xFF0000);
		picture.setPixel(1, 0, 0x00FF00);
		shader.data.first.input = picture;
		graphics.clear();
		graphics.beginShaderFill(shader, new Matrix(2, 0, 0, 2, 1, 0));
		graphics.drawRect(0, 0, 5, 1);
		graphics.beginShaderFill(shader);
		graphics.drawRect(0, 1, 5, 1);
		bitmapData = TestDrawing.draw(shape, 5, 2);
		TestDrawing.equalPixels("ffff0002 ffff0002 ffff0002 ff00ff02 ff00ff02", bitmapData, 0, 0);
		TestDrawing.equalPixels("ffff0002 ff00ff02 ff00ff02 ff00ff02 ff00ff02", bitmapData, 0, 1);
	}

	public function test_fillMatrix_quadsAndTriangles():Void
	{
		if (TestDrawing.skip()) return;

		register();
		source = HEAD + "void main(void) { gl_FragColor = vec4(place / 64.0, size.x > 0.0 ? 1.0 : 0.0, 1.0); }";
		var shader = new Shader(getBytes(PROGRAM));
		var matrix = new Matrix(2, 0, 0, 2, 1, 0);
		var expected = "ff0001ff ff0101ff ff0301ff ff0501ff ff0701ff";
		var shape = new Shape();
		var graphics = shape.graphics;
		var corners = Vector.ofArray([0.0, 0, 5, 0, 0, 5, 5, 5]);
		var indices = Vector.ofArray([0, 1, 2, 1, 2, 3]);

		graphics.beginShaderFill(shader, matrix);
		graphics.drawTriangles(corners, indices);
		TestDrawing.equalPixels(expected, TestDrawing.draw(shape, 5, 5), 0, 0);

		graphics.clear();
		graphics.beginShaderFill(shader, matrix);
		graphics.drawQuads(Vector.ofArray([0.0, 0, 5, 5]));
		TestDrawing.equalPixels(expected, TestDrawing.draw(shape, 5, 5), 0, 0);

		// Coordinates that are given take the place of the matrix
		graphics.clear();
		graphics.beginShaderFill(shader, matrix);
		graphics.drawTriangles(corners, indices, Vector.ofArray([0.0, 0, 1, 0, 0, 1, 1, 1]));
		TestDrawing.equalPixels("ff000000 ff000000", TestDrawing.draw(shape, 5, 5), 0, 0);
	}
}
#else
class ShaderByteCodeTest extends utest.Test {}
#end
