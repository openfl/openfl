package;

import openfl.display.Shader;
import openfl.display.ShaderParameter;
import openfl.display.ShaderParameterType;
import openfl.display.ShaderPrecision;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;
#if !flash
import openfl.display.BitmapData;
import openfl.display.GraphicsShader;
import openfl.display.ShaderInput;
#end

class ShaderTest extends Test
{
	#if !flash
	public function test_numberedLines()
	{
		// for the message about a shader that does not compile
		Assert.equals("1: void main() {\n2: \n3: }", @:privateAccess Shader.__numberLines("void main() {\r\n\n}"));
	}
	#end

	#if !flash
	public function test_precisionBehindExtensions()
	{
		function prepend(source:String):String
		{
			return @:privateAccess openfl.display3D.Program3D.__prependGLSource("P\n", source);
		}

		Assert.equals("P\nvoid main() {}", prepend("void main() {}"));
		Assert.equals("P\n#define A\nvoid main() {}", prepend("#define A\nvoid main() {}"));
		Assert.equals("P\n", prepend(""));
		Assert.equals("#version 120\nP\nvoid main() {}", prepend("#version 120\nvoid main() {}"));
		Assert.equals("\n\t#version 100\r\n\n  #  extension A : enable\nP\n\nvoid main() {}",
			prepend("\n\t#version 100\r\n\n  #  extension A : enable\n\nvoid main() {}"));
		Assert.equals("#extension A : enable\n#define B\n#extension C : enable\nP\nvoid main() {}",
			prepend("#extension A : enable\n#define B\n#extension C : enable\nvoid main() {}"));
		Assert.equals("#extension A : enable\nP\n", prepend("#extension A : enable"));

		// in a condition, with others in it
		Assert.equals("#ifdef A\n#if B\n#extension A : enable\n#endif\n#else\n#endif\nP\nvoid main() {}",
			prepend("#ifdef A\n#if B\n#extension A : enable\n#endif\n#else\n#endif\nvoid main() {}"));
		Assert.equals("#extension A : enable\nP\n#ifdef B\nfloat b;\n#endif", prepend("#extension A : enable\n#ifdef B\nfloat b;\n#endif"));
		Assert.equals("P\n#ifdef A\n#extension A : enable\nfloat a;\n#endif", prepend("#ifdef A\n#extension A : enable\nfloat a;\n#endif"));

		// comments may stand anywhere, and what is in them does not count
		Assert.equals("// é #version\n/* a\n b */ #extension A : enable // c\nP\nvoid main() {}",
			prepend("// é #version\n/* a\n b */ #extension A : enable // c\nvoid main() {}"));
		Assert.equals("P\n/* #extension A : enable\n*/void main() {}", prepend("/* #extension A : enable\n*/void main() {}"));
		Assert.equals("P\nvoid main() {}\n#extension A : enable", prepend("void main() {}\n#extension A : enable"));
	}

	public function test_versionAndExtensionInTheSource()
	{
		if (TestDrawing.skip()) return;

		// a source may begin with them, as in a file of GLSL
		var context = openfl.Lib.current.stage.context3D;
		var isDesktop = @:privateAccess context.__context.type == OPENGL;
		var start = "#version " + (isDesktop ? "120" : "100") + "\n#extension all : warn\n";
		var shader = TestShaders.make("bitmap");
		shader.glVertexSource = start + shader.glVertexSource;
		shader.glFragmentSource = start + shader.glFragmentSource;
		shader.data.bitmap.input = new openfl.display.BitmapData(8, 8, false, 0xFF0000);
		var shape = new openfl.display.Shape();
		shape.graphics.beginShaderFill(shader);
		shape.graphics.drawRect(0, 0, 8, 8);
		Assert.equals("FF00FF00", StringTools.hex(TestDrawing.draw(shape, 8, 8).getPixel32(4, 4), 8));

		// and so may those of a program for Stage3D
		var program = context.createProgram(GLSL);
		program.uploadSources(start + "attribute vec4 position; void main(void) { gl_Position = position; }",
			start + "void main(void) { gl_FragColor = vec4(1.0); }");
		var gl = @:privateAccess context.gl;
		var status:Dynamic = gl.getProgramParameter(@:privateAccess program.__glProgram, gl.LINK_STATUS);
		Assert.isTrue(status == 1 || status == true);
		program.dispose();
	}

	public function test_sourceFile()
	{
		var shader = new FileShader();
		// the parameters of both files, and none from a comment
		Assert.notNull(shader.tint);
		Assert.notNull(shader.shift);
		Assert.isFalse(Reflect.hasField(shader.data, "unused"));
		Assert.isTrue(shader.glFragmentSource.indexOf("vec4(tint, 1.0)") > -1);
		Assert.isTrue(shader.glVertexSource.indexOf("gl_Position.xy += shift") > -1);
		// #pragma header and #pragma body as in a source in the class
		Assert.equals(-1, shader.glFragmentSource.indexOf("#pragma"));
		Assert.isTrue(shader.glFragmentSource.indexOf("openfl_TextureCoordv") > -1);
	}

	public function test_sourceFile_parent()
	{
		// the source of the class goes before the file of its parent, whose other file is still used
		var shader = new InlineOverFileShader();
		Assert.equals(-1, shader.glFragmentSource.indexOf("tint"));
		Assert.isTrue(shader.glFragmentSource.indexOf("vec4(1.0)") > -1);
		Assert.isTrue(shader.glVertexSource.indexOf("gl_Position.xy += shift") > -1);

		// and the file of the class before the source of its parent
		var other = new FileOverInlineShader();
		Assert.notNull(other.tint);
		Assert.equals(-1, other.glFragmentSource.indexOf("vec4(1.0)"));
	}
	#end

	public function test_new_()
	{
		var shader = new Shader();

		Assert.equals(ShaderPrecision.FULL, shader.precisionHint);
	}

	#if flash
	@Ignored
	#end
	public function test_setShaderAfterAnotherRenderer()
	{
		#if !flash
		var stage = openfl.Lib.current.stage;
		var context = stage != null ? stage.context3D : null;
		if (context == null)
		{
			Assert.isNull(context);
			return;
		}

		// two renderers of one context, as when BitmapData.draw() is called while the stage is rendered
		var renderer = @:privateAccess new openfl.display.OpenGLRenderer(context);
		var other = @:privateAccess new openfl.display.OpenGLRenderer(context);
		var shader = new GraphicsShader();
		renderer.setShader(shader);
		Assert.isTrue(@:privateAccess context.__contextState.program == shader.program);

		other.setShader(TestShaders.make("constant"));
		Assert.isFalse(@:privateAccess context.__contextState.program == shader.program);

		renderer.setShader(shader);
		Assert.isTrue(@:privateAccess context.__contextState.program == shader.program);
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_filterWithoutSources()
	{
		#if !flash
		// A shader without a vertex shader cannot draw, and does not crash the renderer either
		var shader = new Shader();
		@:privateAccess shader.__clearUseArray();

		if (TestDrawing.skip()) return;

		shader = new Shader();
		shader.glFragmentSource = "void main(void) { gl_FragColor = vec4(1.0, 0.0, 1.0, 1.0); }";
		var sprite = new openfl.display.Sprite();
		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(0, 0, 10, 10);
		sprite.filters = [new openfl.filters.ShaderFilter(shader)];
		var container = new openfl.display.Sprite();
		container.addChild(sprite);
		Assert.notNull(TestDrawing.draw(container, 10, 10));
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_data_ignoresNamesOfGLSL()
	{
		#if !flash
		var shader = new Shader();
		shader.glVertexSource = "attribute vec4 gl_Vertex;
			attribute vec4 openfl_Position;
			uniform mat4 gl_ModelViewMatrix;
			uniform mat4 openfl_Matrix;

			void main(void) {
				gl_Position = openfl_Matrix * openfl_Position;
			}";
		shader.glFragmentSource = "uniform float amount;
			void main(void) { gl_FragColor = vec4(amount); }";
		Assert.isFalse(Reflect.hasField(shader.data, "gl_Vertex"));
		Assert.isFalse(Reflect.hasField(shader.data, "gl_ModelViewMatrix"));
		Assert.isTrue(Reflect.hasField(shader.data, "openfl_Position"));
		Assert.isTrue(Reflect.hasField(shader.data, "amount"));
		#end
	}

	#if !flash
	private static inline var NEW_SOURCE_MAIN = "void main(void) { gl_FragColor = vec4(0.0); }";

	private static function getNames(shader:Shader):Array<String>
	{
		var names:Array<String> = [];
		@:privateAccess
		{
			for (input in shader.__inputBitmapData) names.push(input.name);
			for (parameter in shader.__paramBool) names.push(parameter.name);
			for (parameter in shader.__paramFloat) names.push(parameter.name);
			for (parameter in shader.__paramInt) names.push(parameter.name);
		}
		names.sort(Reflect.compare);
		return names;
	}

	public function test_newSource_keepsParameters()
	{
		// AIR 32 makes a new ShaderData without any values when byteCode is set again. Here the object has always
		// stayed the same, so what a program holds of it goes on with the new source.
		var first = "uniform float amount;
			uniform bool flag;
			uniform ivec2 size;
			uniform vec4 tint;
			uniform float gone;
			uniform sampler2D image;
			"
			+ NEW_SOURCE_MAIN;
		var shader = new Shader();
		shader.glVertexSource = "attribute vec4 openfl_Position;
			attribute vec2 openfl_TextureCoord;
			uniform mat4 openfl_Matrix;
			uniform float amount;
			void main(void) { gl_Position = openfl_Matrix * openfl_Position; }";
		shader.glFragmentSource = first;

		var data = shader.data;
		var amount:ShaderParameter<Float> = data.amount;
		var flag:ShaderParameter<Bool> = data.flag;
		var size:ShaderParameter<Int> = data.size;
		var tint:ShaderParameter<Float> = data.tint;
		var gone:ShaderParameter<Float> = data.gone;
		var image:ShaderInput<BitmapData> = data.image;
		var bitmapData = new BitmapData(1, 1);
		amount.value = [0.5];
		flag.value = [true];
		size.value = [1, 2];
		tint.value = [1, 2, 3, 4];
		gone.value = [6];
		image.input = bitmapData;
		image.filter = LINEAR;

		shader.glFragmentSource = "uniform sampler2D other;
			uniform sampler2D image;
			uniform vec3 tint;
			uniform ivec2 size;
			uniform float added;
			uniform bool flag;
			uniform float amount;
			"
			+ NEW_SOURCE_MAIN;

		Assert.isTrue(shader.data == data);
		Assert.isTrue(data.amount == amount);
		Assert.isTrue(data.flag == flag);
		Assert.isTrue(data.size == size);
		Assert.isTrue(data.image == image);
		Assert.same([0.5], amount.value);
		Assert.same([true], flag.value);
		Assert.same([1, 2], size.value);
		Assert.isTrue(image.input == bitmapData);
		Assert.equals(openfl.display3D.Context3DTextureFilter.LINEAR, image.filter);
		Assert.notNull(data.added);
		Assert.notNull(data.other);
		Assert.equals("added amount flag image openfl_Matrix openfl_Position openfl_TextureCoord other size tint", getNames(shader).join(" "));
		// inputs go in the order of the source
		Assert.isTrue(@:privateAccess shader.__inputBitmapData[1] == image);

		// another type makes a new one
		var newTint:ShaderParameter<Float> = data.tint;
		Assert.isFalse(newTint == tint);
		Assert.equals(ShaderParameterType.FLOAT3, newTint.type);
		Assert.isNull(newTint.value);

		// what is gone from the source can still be set, as before, and is there when the source has it again
		Assert.isTrue(data.gone == gone);
		gone.value = [7];
		shader.glFragmentSource = first;
		Assert.isTrue(shader.data.gone == gone);
		Assert.same([7.0], gone.value);
		Assert.isTrue(data.image == image);
		Assert.isFalse(data.tint == newTint);
		Assert.equals(ShaderParameterType.FLOAT4, data.tint.type);
		Assert.equals("amount flag gone image openfl_Matrix openfl_Position openfl_TextureCoord size tint", getNames(shader).join(" "));
	}

	public function test_newSource_otherKinds()
	{
		// a name may go from an input to a parameter and back, or to one of another kind
		var shader = new Shader();
		shader.glVertexSource = "attribute float moved;
			" + NEW_SOURCE_MAIN;
		var previous:Array<Dynamic> = [];
		var last:Dynamic = null;
		for (type in ["sampler2D", "float", "bool", "int", "sampler2D", "Unknown", "sampler2D"])
		{
			shader.glFragmentSource = "uniform " + type + " value;
				" + NEW_SOURCE_MAIN;
			var value:Dynamic = shader.data.value;
			Assert.notNull(value, type);
			Assert.equals(-1, previous.indexOf(value), type);
			Assert.equals("moved value", getNames(shader).join(" "), type);

			// the one before is not used any more, wherever something still has it
			if (last != null && !(last is ShaderInput)) Assert.equals(-1, last.index, type);
			previous.push(value);
			last = value;
		}

		// an attribute that becomes a uniform keeps its value
		var moved:ShaderParameter<Float> = shader.data.moved;
		moved.value = [3];
		Assert.isFalse(@:privateAccess moved.__isUniform);
		shader.glVertexSource = "uniform float moved;
			" + NEW_SOURCE_MAIN;
		Assert.isTrue(shader.data.moved == moved);
		Assert.same([3.0], moved.value);
		Assert.isTrue(@:privateAccess moved.__isUniform);
	}

	public function test_sameNameInBothSources()
	{
		var shader = new Shader();
		shader.glVertexSource = "uniform sampler2D image;
			uniform float amount;
			" + NEW_SOURCE_MAIN;
		shader.glFragmentSource = "uniform sampler2D image;
			uniform float amount;
			" + NEW_SOURCE_MAIN;
		Assert.equals("amount image", (shader.data != null ? getNames(shader) : []).join(" "));
		Assert.isTrue(@:privateAccess shader.__inputBitmapData[0] == shader.data.image);
		Assert.isTrue(@:privateAccess shader.__paramFloat[0] == shader.data.amount);
	}

	public function test_newSource_dropsNamesOfOpenFL()
	{
		// The renderer sets these when the shader has them
		var shader = new GraphicsShader();
		var first = shader.glFragmentSource;
		var position = @:privateAccess shader.__position;
		var bitmap = @:privateAccess shader.__bitmap;
		Assert.notNull(position);
		Assert.notNull(bitmap);
		var vertexSource = shader.glVertexSource;
		shader.glVertexSource = "attribute vec4 openfl_Position;
			uniform sampler2D openfl_Texture;
			void main(void) { gl_Position = openfl_Position; }";
		shader.glFragmentSource = NEW_SOURCE_MAIN;
		Assert.notNull(shader.data);
		@:privateAccess
		{
			Assert.isTrue(shader.__position == position);
			Assert.notNull(shader.__texture);
			Assert.isNull(shader.__alpha);
			Assert.isNull(shader.__bitmap);
			Assert.isNull(shader.__colorMultiplier);
			Assert.isNull(shader.__colorOffset);
			Assert.isNull(shader.__hasColorTransform);
			Assert.isNull(shader.__matrix);
			Assert.isNull(shader.__textureCoord);
			Assert.isNull(shader.__textureSize);
		}

		shader.glVertexSource = vertexSource;
		shader.glFragmentSource = first;
		Assert.notNull(shader.data);
		@:privateAccess
		{
			Assert.isTrue(shader.__position == position);
			Assert.isTrue(shader.__bitmap == bitmap);
			Assert.isNull(shader.__texture);
			Assert.notNull(shader.__alpha);
			Assert.notNull(shader.__colorMultiplier);
			Assert.notNull(shader.__colorOffset);
			Assert.notNull(shader.__hasColorTransform);
			Assert.notNull(shader.__matrix);
			Assert.notNull(shader.__textureCoord);
			Assert.notNull(shader.__textureSize);
		}
	}

	public function test_newSource_ofShaderClass()
	{
		// The class has a field for each name of its own source, and the new source may have others
		var shader = new CommentedShader();
		var time = shader.u_time;
		var image = shader.image;
		time.value = [2];
		image.input = new BitmapData(1, 1);
		shader.glFragmentSource = "uniform sampler2D image;
			uniform float added;
			uniform sampler2D addedImage;
			uniform float u_time;
			" + NEW_SOURCE_MAIN;
		Assert.notNull(shader.data.added);
		Assert.notNull(shader.data.addedImage);
		Assert.isTrue(shader.data.u_time == time);
		Assert.isTrue(shader.u_time == time);
		Assert.isTrue(shader.data.image == image);
		Assert.isTrue(shader.image == image);
		Assert.same([2.0], time.value);
		Assert.notNull(image.input);

		// or the same with another type, which the field cannot have
		shader.glFragmentSource = "uniform bool u_time;
			uniform float image;
			" + NEW_SOURCE_MAIN;
		Assert.equals(ShaderParameterType.BOOL, shader.data.u_time.type);
		Assert.equals(ShaderParameterType.FLOAT, shader.data.image.type);
		Assert.notNull(shader.u_time);
		Assert.notNull(shader.image);

		shader.glFragmentSource = "uniform sampler2D image;
			uniform vec2 u_time;
			" + NEW_SOURCE_MAIN;
		Assert.equals(ShaderParameterType.FLOAT2, shader.data.u_time.type);
		Assert.isTrue(shader.u_time == shader.data.u_time);
		Assert.isTrue(shader.image == shader.data.image);
	}

	public function test_newSource_draws()
	{
		if (TestDrawing.skip()) return;

		function draw(shader:Shader):String
		{
			var shape = new openfl.display.Shape();
			shape.graphics.beginShaderFill(shader);
			shape.graphics.drawRect(0, 0, 8, 8);
			return StringTools.hex(TestDrawing.draw(shape, 8, 8).getPixel32(4, 4), 8);
		}

		var shader = TestShaders.make("constant");
		var first = shader.glFragmentSource;
		shader.data.color.value = [0, 1, 0, 1];
		Assert.equals("FF00FF00", draw(shader));

		// one more parameter, which is not set, and one more input
		shader.glFragmentSource = "uniform sampler2D image;
			uniform vec4 added;
			uniform vec4 color;
			varying vec2 openfl_TextureCoordv;
			void main(void) { gl_FragColor = color + added + texture2D(image, openfl_TextureCoordv); }";
		shader.data.image.input = new BitmapData(8, 8, false, 0xFF0000);
		Assert.equals("FFFFFF00", draw(shader));

		shader.data.added.value = [0, 0, 1, 0];
		Assert.equals("FFFFFFFF", draw(shader));

		// the input keeps its bitmap
		shader.glFragmentSource = "uniform sampler2D image;
			varying vec2 openfl_TextureCoordv;
			void main(void) { gl_FragColor = texture2D(image, openfl_TextureCoordv); }";
		Assert.equals("FFFF0000", draw(shader));

		shader.glFragmentSource = first;
		Assert.equals("FF00FF00", draw(shader));
		shader.data.color.value = [0, 0, 1, 1];
		Assert.equals("FF0000FF", draw(shader));
	}

	public function test_newSource_drawsFilledBefore()
	{
		if (TestDrawing.skip()) return;

		// A fill that was made with the source before does not set what is gone, in whose place there may be another
		var shader = TestShaders.make("constant");
		shader.glFragmentSource = "uniform vec4 b;
			uniform vec4 a;
			void main(void) { gl_FragColor = a + b; }";
		shader.data.a.value = [0, 1, 0, 1];
		shader.data.b.value = [1, 0, 0, 1];
		var shape = new openfl.display.Shape();
		shape.graphics.beginShaderFill(shader);
		shape.graphics.drawRect(0, 0, 8, 8);
		Assert.equals("FFFFFF00", StringTools.hex(TestDrawing.draw(shape, 8, 8).getPixel32(4, 4), 8));

		shader.glFragmentSource = "uniform vec4 b;
			uniform vec4 c;
			void main(void) { gl_FragColor = c + b; }";
		Assert.equals("FFFF0000", StringTools.hex(TestDrawing.draw(shape, 8, 8).getPixel32(4, 4), 8));
	}

	public function test_newSource_withoutReadingData()
	{
		if (TestDrawing.skip()) return;

		// The program of the new source reads each input from its own texture
		var shader = TestShaders.make("front");
		shader.data.back.input = new BitmapData(8, 8, false, 0xFF0000);
		shader.data.front.input = new BitmapData(8, 8, false, 0x00FF00);
		var shape = new openfl.display.Shape();
		shape.graphics.beginShaderFill(shader);
		shape.graphics.drawRect(0, 0, 8, 8);
		Assert.equals("FF00FF00", StringTools.hex(TestDrawing.draw(shape, 8, 8).getPixel32(4, 4), 8));

		shader.glFragmentSource = TestShaders.make("mix").glFragmentSource;
		TestDrawing.equalPixels("ff808000", TestDrawing.draw(shape, 8, 8), 4, 4);
	}

	// What AIR 32 draws: the matrix means the same as for lineShaderStyle()
	public function test_beginShaderFill_matrix()
	{
		if (TestDrawing.skip()) return;

		var slanted = new openfl.geom.Matrix(1.5, 0.5, -0.75, 1.25, 2, -1);
		var coord2 = TestShaders.make("coord2");
		coord2.data.back.input = new BitmapData(3, 7, false, 0);
		coord2.data.front.input = new BitmapData(4, 4, false, 0);

		for (shader in [TestShaders.make("coord"), coord2])
		{
			var shape = new openfl.display.Shape();
			shape.graphics.beginShaderFill(shader, slanted);
			shape.graphics.drawRect(0, 0, 5, 5);
			var bitmapData = TestDrawing.draw(shape, 5, 5);
			TestDrawing.equalPixels("ff000500 ff000400 ff030300 ff050200 ff070100", bitmapData, 0, 0);
			TestDrawing.equalPixels("ff041000 ff060f00 ff080e00 ff0a0d00 ff0c0c00", bitmapData, 0, 4);
		}

		var picture = new BitmapData(2, 2, false, 0x0000FF);
		picture.setPixel(0, 0, 0xFF0000);
		picture.setPixel(1, 0, 0x00FF00);
		var shader = TestShaders.make("src");
		shader.data.src.input = picture;
		var shape = new openfl.display.Shape();
		shape.graphics.beginShaderFill(shader, new openfl.geom.Matrix(2, 0, 0, 2, 1, 0));
		shape.graphics.drawRect(1, 0, 4, 4);
		var bitmapData = TestDrawing.draw(shape, 5, 4);
		TestDrawing.equalPixels("0 ffff0000 ffff0000 ff00ff00 ff00ff00", bitmapData, 0, 0);
		TestDrawing.equalPixels("0 ff0000ff ff0000ff", bitmapData, 0, 2);
	}

	public function test_newSource_ofBitmap()
	{
		if (TestDrawing.skip()) return;

		var shader = new GraphicsShader();
		var bitmap = new openfl.display.Bitmap(new BitmapData(8, 8, false, 0x00FF00));
		bitmap.shader = shader;
		var container = new openfl.display.Sprite();
		container.addChild(bitmap);
		Assert.equals("FF00FF00", StringTools.hex(TestDrawing.draw(container, 8, 8).getPixel32(4, 4), 8));

		for (color in ["0.0, 0.0, 1.0", "1.0, 0.0, 0.0"])
		{
			shader.glFragmentSource = "varying vec2 openfl_TextureCoordv;
				uniform sampler2D bitmap;
				void main(void) { gl_FragColor = vec4(" + color + ", 1.0) + texture2D(bitmap, openfl_TextureCoordv); }";
			Assert.equals(color == "0.0, 0.0, 1.0" ? "FF00FFFF" : "FFFFFF00",
				StringTools.hex(TestDrawing.draw(container, 8, 8).getPixel32(4, 4), 8));
		}
	}

	public function test_newSource_onStage()
	{
		if (TestDrawing.skip()) return;

		var shader = new GraphicsShader();
		var bitmap = new openfl.display.Bitmap(new BitmapData(8, 8, false, 0x00FF00));
		bitmap.shader = shader;
		Assert.equals("FF00FF00", StringTools.hex(TestDrawing.drawOnStage(bitmap, 8, 8).getPixel32(4, 4), 8));
		shader.glFragmentSource = "varying vec2 openfl_TextureCoordv;
			uniform sampler2D bitmap;
			void main(void) { gl_FragColor = vec4(1.0, 0.0, 0.0, 1.0) + texture2D(bitmap, openfl_TextureCoordv); }";
		Assert.equals("FFFFFF00", StringTools.hex(TestDrawing.drawOnStage(bitmap, 8, 8).getPixel32(4, 4), 8));
	}
	#end

	@Ignored
	public function test_data()
	{
		// TODO: Confirm functionality

		// var shader = new Shader ();
		// var exists = shader.data;

		// #if flash
		// Assert.isNull (exists);
		// #else
		// Assert.notNull (exists);
		// #end
	}

	#if flash
	@Ignored
	#end
	public function test_data_ignoresGLSLComments()
	{
		#if !flash
		var shader = new Shader();
		shader.glVertexSource = "// attribute vec2 lineCommentAttribute;
			/* attribute vec2 blockCommentAttribute; */
			attribute vec4 openfl_Position;
			uniform mat4 openfl_Matrix;

			void main(void) {
				gl_Position = openfl_Matrix * openfl_Position;
			}";
		shader.glFragmentSource = "/**
			 * Here we use the u_time uniform to change the letter
			 */
			// uniform vec4 lineCommentUniform;
			uniform float u_time;

			void main(void) {
				gl_FragColor = vec4(u_time);
			}";

		var data = shader.data;

		Assert.isFalse(Reflect.hasField(data, "change"));
		Assert.isFalse(Reflect.hasField(data, "lineCommentUniform"));
		Assert.isFalse(Reflect.hasField(data, "lineCommentAttribute"));
		Assert.isFalse(Reflect.hasField(data, "blockCommentAttribute"));

		Assert.notNull(Reflect.field(data, "openfl_Position"));
		Assert.notNull(Reflect.field(data, "openfl_Matrix"));

		var time:ShaderParameter<Float> = Reflect.field(data, "u_time");
		Assert.notNull(time);
		Assert.equals(ShaderParameterType.FLOAT, time.type);
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_glSourceMetadata_ignoresGLSLComments()
	{
		#if !flash
		var shader = new CommentedShader();
		var fields = Type.getInstanceFields(CommentedShader);

		Assert.equals(-1, fields.indexOf("change"));
		Assert.equals(-1, fields.indexOf("lineCommentAttribute"));
		Assert.equals(-1, fields.indexOf("blockCommentAttribute"));
		Assert.isFalse(Reflect.hasField(shader.data, "change"));

		Assert.notNull(shader.image);
		Assert.notNull(shader.u_time);
		Assert.equals(ShaderParameterType.FLOAT, shader.u_time.type);
		#end
	}

	public function test_precisionHint()
	{
		var shader = new Shader();

		Assert.equals(ShaderPrecision.FULL, shader.precisionHint);

		shader.precisionHint = ShaderPrecision.FAST;

		Assert.equals(ShaderPrecision.FAST, shader.precisionHint);
	}
}

#if !flash
private class CommentedShader extends GraphicsShader
{
	@:glVertexSource("#pragma header

		// attribute vec2 lineCommentAttribute;
		/* attribute vec2 blockCommentAttribute; */

		void main(void) {

			#pragma body

		}")
	@:glFragmentSource("#pragma header

		/**
		 * Here we use the u_time uniform to change the letter
		 */
		// uniform vec4 image;
		uniform sampler2D image;
		uniform float u_time;

		void main(void) {

			#pragma body

			gl_FragColor *= texture2D(image, openfl_TextureCoordv) * u_time;

		}")
	public function new()
	{
		super();
	}
}

private class FileShader extends GraphicsShader
{
	// a path from the class path, as in @:bitmap
	@:glVertexSourceFile("shaders/shift.vert")
	@:glFragmentSourceFile("shaders/tint.frag")
	public function new()
	{
		super();
	}
}

private class InlineOverFileShader extends FileShader
{
	@:glFragmentSource("#pragma header

		void main(void) {
			gl_FragColor = vec4(1.0);
		}")
	public function new()
	{
		super();
	}
}

private class FileOverInlineShader extends InlineOverFileShader
{
	@:glFragmentSourceFile("shaders/tint.frag")
	public function new()
	{
		super();
	}
}
#end
