package;

import openfl.display.Shader;
import openfl.display.ShaderParameter;
import openfl.display.ShaderParameterType;
import openfl.display.ShaderPrecision;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;
#if !flash
import openfl.display.GraphicsShader;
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

	@Ignored
	public function test_byteCode()
	{
		// TODO: Confirm functionality

		var shader = new Shader();
		#if !flash
		shader.byteCode = new ByteArray();
		#end
	}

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
